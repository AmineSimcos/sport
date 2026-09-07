import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../../core/utils/extensions.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/member.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/subscription.dart';
import '../../../data/providers/database_provider.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../data/services/face_service.dart';
import '../../../data/services/print_service.dart';

/// Filtre applique a la liste des adherents.
enum MemberFilter { all, active, expiring, expired, noSubscription, withFace }

extension MemberFilterX on MemberFilter {
  String get label => switch (this) {
        MemberFilter.all => 'Tous',
        MemberFilter.active => 'Actifs',
        MemberFilter.expiring => 'A renouveler',
        MemberFilter.expired => 'Expires',
        MemberFilter.noSubscription => 'Sans formule',
        MemberFilter.withFace => 'Face ID',
      };
}

/// Gestion du fichier des adherents.
class MembersController extends GetxController {
  MembersController(this._repo, this._subs, this._attendance, this._face);

  final MemberRepository _repo;
  final SubscriptionRepository _subs;
  final AttendanceRepository _attendance;
  final FaceService _face;
  final PrintService _print = PrintService();

  final RxBool loading = false.obs;
  final RxList<MemberView> all = <MemberView>[].obs;
  final RxString query = ''.obs;
  final Rx<MemberFilter> filter = MemberFilter.all.obs;

  /// Fiche ouverte dans le panneau de detail.
  final Rxn<MemberView> selected = Rxn<MemberView>();
  final RxList<Subscription> selectedSubs = <Subscription>[].obs;
  final RxList<Attendance> selectedVisits = <Attendance>[].obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    try {
      all.value = await _repo.views();
      final int? keep = selected.value?.member.id;
      if (keep != null) await select(keep);
    } finally {
      loading.value = false;
    }
  }

  /// Liste filtree et triee affichee dans le tableau.
  List<MemberView> get visible {
    final String q = query.value.trim().searchable;
    return all.where((MemberView v) {
      if (q.isNotEmpty && !v.member.searchIndex.contains(q)) return false;
      return switch (filter.value) {
        MemberFilter.all => true,
        MemberFilter.active => v.status == MemberStatus.active ||
            v.status == MemberStatus.expiringSoon,
        MemberFilter.expiring => v.status == MemberStatus.expiringSoon,
        MemberFilter.expired => v.status == MemberStatus.expired,
        MemberFilter.noSubscription => v.status == MemberStatus.none,
        MemberFilter.withFace => v.member.hasFace,
      };
    }).toList()
      ..sort((MemberView a, MemberView b) =>
          a.member.lastName.toLowerCase().compareTo(b.member.lastName.toLowerCase()));
  }

  Map<MemberFilter, int> get counts => <MemberFilter, int>{
        MemberFilter.all: all.length,
        MemberFilter.active: all
            .where((MemberView v) =>
                v.status == MemberStatus.active ||
                v.status == MemberStatus.expiringSoon)
            .length,
        MemberFilter.expiring: all
            .where((MemberView v) => v.status == MemberStatus.expiringSoon)
            .length,
        MemberFilter.expired:
            all.where((MemberView v) => v.status == MemberStatus.expired).length,
        MemberFilter.noSubscription:
            all.where((MemberView v) => v.status == MemberStatus.none).length,
        MemberFilter.withFace:
            all.where((MemberView v) => v.member.hasFace).length,
      };

  void setFilter(MemberFilter f) => filter.value = f;
  void setQuery(String q) => query.value = q;

  Future<void> select(int memberId) async {
    selected.value = await _repo.view(memberId);
    selectedSubs.value = await _subs.forMember(memberId);
    selectedVisits.value =
        await _attendance.history(memberId: memberId, limit: 60);
  }

  void closeDetail() {
    selected.value = null;
    selectedSubs.clear();
    selectedVisits.clear();
  }

  Future<String> nextCode() => _repo.nextCode();

  Future<int?> create(Member m) async {
    try {
      final int id = await _repo.insert(m);
      await load();
      Ui.success('${m.fullName} a ete ajoute au fichier adherents.');
      return id;
    } catch (e) {
      Ui.error('Creation impossible : $e');
      return null;
    }
  }

  Future<void> updateMember(Member m) async {
    try {
      await _repo.update(m);
      await load();
      Ui.success('Fiche mise a jour.');
    } catch (e) {
      Ui.error('Enregistrement impossible : $e');
    }
  }

  Future<void> toggleActive(MemberView v) async {
    await _repo.setActive(v.member.id!, !v.member.isActive);
    await load();
  }

  Future<void> delete(MemberView v) async {
    final bool ok = await Ui.confirm(
      title: 'Supprimer ${v.member.fullName} ?',
      message:
          'Cette action efface la fiche, ses abonnements, ses pointages et ses '
          'reglements. Elle est definitive.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _repo.delete(v.member.id!);
    if (selected.value?.member.id == v.member.id) closeDetail();
    await load();
    Ui.success('Fiche supprimee.');
  }

  // ── Photo et Face ID ──────────────────────────────────────────────────

  /// Importe une photo depuis le disque, la redimensionne et l'enregistre
  /// dans le dossier de donnees de l'application.
  Future<String?> pickPhoto(Member member) async {
    final FilePickerResult? res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      dialogTitle: 'Photo de ${member.fullName}',
    );
    final String? path = res?.files.single.path;
    if (path == null) return null;
    return _storePhoto(member, await File(path).readAsBytes());
  }

  /// Enregistre une capture (webcam) comme photo de profil.
  Future<String?> savePhotoBytes(Member member, Uint8List bytes) =>
      _storePhoto(member, bytes);

  Future<String?> _storePhoto(Member member, Uint8List bytes) async {
    try {
      final img.Image? decoded = img.decodeImage(bytes);
      if (decoded == null) {
        Ui.error('Format d\'image non reconnu.');
        return null;
      }
      final img.Image resized = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? 480 : null,
        height: decoded.height > decoded.width ? 480 : null,
      );
      final String file = p.join(
        DatabaseProvider.to.photosPath,
        '${member.code}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await File(file).writeAsBytes(img.encodeJpg(resized, quality: 88));
      await _repo.update(member.copyWith(photoPath: file));
      await load();
      return file;
    } catch (e) {
      Ui.error('Photo non enregistree : $e');
      return null;
    }
  }

  /// Enrole (ou remplace) le gabarit facial d'un adherent.
  Future<bool> enrollFace(Member member, Uint8List bytes) async {
    final bool ok = await _face.enroll(member.id!, bytes);
    if (ok) {
      await load();
      Ui.success('Visage enregistre pour ${member.fullName}.');
    } else {
      Ui.error(
        'Aucun visage exploitable sur cette image. Reessayez avec un cadrage '
        'centre et un bon eclairage.',
      );
    }
    return ok;
  }

  Future<void> removeFace(Member member) async {
    final bool ok = await Ui.confirm(
      title: 'Retirer le Face ID',
      message:
          'Le gabarit facial de ${member.fullName} sera efface. L\'adherent '
          'devra utiliser sa carte QR en attendant un nouvel enrolement.',
      confirmLabel: 'Retirer',
      danger: true,
    );
    if (!ok) return;
    await _face.removeTemplate(member.id!);
    await load();
  }

  // ── Carte adherent ────────────────────────────────────────────────────

  Future<void> printCard(MemberView v) async {
    try {
      final Uint8List pdf =
          await _print.memberCard(v.member, sub: v.subscription);
      await _print.preview(pdf, name: 'carte_${v.member.code}');
    } catch (e) {
      Ui.error('Impression impossible : $e');
    }
  }
}
