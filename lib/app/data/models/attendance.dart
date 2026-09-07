import '../../core/values/app_constants.dart';

/// Un pointage d'entree en salle.
class Attendance {
  Attendance({
    this.id,
    required this.memberId,
    this.subscriptionId,
    DateTime? checkInAt,
    this.method = CheckInMethod.manual,
    this.confidence,
    this.note,
    this.memberName,
    this.memberCode,
  }) : checkInAt = checkInAt ?? DateTime.now();

  final int? id;
  final int memberId;
  final int? subscriptionId;
  final DateTime checkInAt;
  final CheckInMethod method;

  /// Score de similarite du visage (0..1) lorsque le pointage vient du Face ID.
  final double? confidence;
  final String? note;

  /// Champs denormalises remplis par les jointures d'affichage.
  final String? memberName;
  final String? memberCode;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'member_id': memberId,
        'subscription_id': subscriptionId,
        'check_in_at': checkInAt.toIso8601String(),
        'method': method.name,
        'confidence': confidence,
        'note': note,
      };

  factory Attendance.fromMap(Map<String, Object?> m) => Attendance(
        id: m['id'] as int?,
        memberId: m['member_id'] as int? ?? 0,
        subscriptionId: m['subscription_id'] as int?,
        checkInAt: DateTime.tryParse(m['check_in_at'] as String? ?? '') ??
            DateTime.now(),
        method: CheckInMethod.fromName(m['method'] as String?),
        confidence: (m['confidence'] as num?)?.toDouble(),
        note: m['note'] as String?,
        memberName: m['member_name'] as String?,
        memberCode: m['member_code'] as String?,
      );
}
