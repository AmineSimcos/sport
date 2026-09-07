import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/member.dart';
import '../controllers/members_controller.dart';

/// Formulaire de creation / modification d'une fiche adherent.
class MemberForm extends StatefulWidget {
  const MemberForm({super.key, required this.controller, this.existing, this.code});

  final MembersController controller;
  final Member? existing;

  /// Code pre-calcule pour une nouvelle fiche.
  final String? code;

  /// Ouvre le formulaire ; resout le prochain code adherent au besoin.
  static Future<void> open(
    MembersController controller, {
    Member? existing,
  }) async {
    final String code = existing?.code ?? await controller.nextCode();
    await Ui.form<void>(
      MemberForm(controller: controller, existing: existing, code: code),
      width: 660,
    );
  }

  @override
  State<MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<MemberForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _emergency;
  late final TextEditingController _notes;

  String _gender = 'H';
  String? _discipline;
  DateTime? _birthDate;
  bool _saving = false;

  Member? get _existing => widget.existing;

  @override
  void initState() {
    super.initState();
    final Member? m = _existing;
    _first = TextEditingController(text: m?.firstName ?? '');
    _last = TextEditingController(text: m?.lastName ?? '');
    _phone = TextEditingController(text: m?.phone ?? '');
    _email = TextEditingController(text: m?.email ?? '');
    _address = TextEditingController(text: m?.address ?? '');
    _emergency = TextEditingController(text: m?.emergencyContact ?? '');
    _notes = TextEditingController(text: m?.notes ?? '');
    _gender = m?.gender ?? 'H';
    _discipline = m?.discipline;
    _birthDate = m?.birthDate;
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _first,
      _last,
      _phone,
      _email,
      _address,
      _emergency,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 90),
      lastDate: now,
      helpText: 'Date de naissance',
    );
    if (d != null) setState(() => _birthDate = d);
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final Member base = _existing ??
        Member(
          code: widget.code ?? await widget.controller.nextCode(),
          firstName: '',
          lastName: '',
        );

    final Member m = base.copyWith(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      address: _address.text.trim(),
      emergencyContact: _emergency.text.trim(),
      notes: _notes.text.trim(),
      gender: _gender,
      discipline: _discipline,
      birthDate: _birthDate,
    );

    if (_existing == null) {
      await widget.controller.create(m);
    } else {
      await widget.controller.updateMember(m);
    }
    if (mounted) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DialogHeader(
              title: _existing == null ? 'Nouvel adherent' : 'Modifier la fiche',
              subtitle: 'Code : ${widget.code ?? _existing?.code ?? ''}',
              icon: Icons.person_add_rounded,
            ),
            const SizedBox(height: 22),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    FieldRow(
                      children: <Widget>[
                        Field(
                          label: 'PRENOM',
                          child: TextFormField(
                            controller: _first,
                            validator: V.name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Youssef',
                            ),
                          ),
                        ),
                        Field(
                          label: 'NOM',
                          child: TextFormField(
                            controller: _last,
                            validator: V.name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Benali',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FieldRow(
                      children: <Widget>[
                        Field(
                          label: 'TELEPHONE',
                          child: TextFormField(
                            controller: _phone,
                            validator: V.phone,
                            decoration: const InputDecoration(
                              hintText: '06 12 34 56 78',
                              prefixIcon: Icon(Icons.phone_rounded, size: 17),
                            ),
                          ),
                        ),
                        Field(
                          label: 'EMAIL',
                          child: TextFormField(
                            controller: _email,
                            validator: V.email,
                            decoration: const InputDecoration(
                              hintText: 'facultatif',
                              prefixIcon: Icon(Icons.mail_outline_rounded, size: 17),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FieldRow(
                      children: <Widget>[
                        Field(
                          label: 'SEXE',
                          child: DropdownButtonFormField<String>(
                            initialValue: _gender,
                            items: const <DropdownMenuItem<String>>[
                              DropdownMenuItem<String>(
                                value: 'H',
                                child: Text('Homme'),
                              ),
                              DropdownMenuItem<String>(
                                value: 'F',
                                child: Text('Femme'),
                              ),
                            ],
                            onChanged: (String? v) =>
                                setState(() => _gender = v ?? 'H'),
                          ),
                        ),
                        Field(
                          label: 'DATE DE NAISSANCE',
                          child: InkWell(
                            onTap: _pickBirthDate,
                            borderRadius: BorderRadius.circular(14),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                prefixIcon: Icon(
                                  Icons.cake_outlined,
                                  size: 17,
                                ),
                              ),
                              child: Text(
                                _birthDate == null
                                    ? 'Selectionner'
                                    : Fmt.date(_birthDate),
                              ),
                            ),
                          ),
                        ),
                        Field(
                          label: 'DISCIPLINE',
                          child: DropdownButtonFormField<String>(
                            initialValue: _discipline,
                            isExpanded: true,
                            hint: const Text('Choisir'),
                            items: AppConstants.disciplines
                                .map(
                                  (String d) => DropdownMenuItem<String>(
                                    value: d,
                                    child: Text(
                                      d,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? v) =>
                                setState(() => _discipline = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Field(
                      label: 'ADRESSE',
                      child: TextFormField(
                        controller: _address,
                        decoration: const InputDecoration(
                          hintText: 'facultatif',
                          prefixIcon: Icon(Icons.place_outlined, size: 17),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Field(
                      label: 'CONTACT D\'URGENCE',
                      hint: 'Nom et telephone d\'un proche a prevenir.',
                      child: TextFormField(
                        controller: _emergency,
                        decoration: const InputDecoration(
                          hintText: 'facultatif',
                          prefixIcon: Icon(Icons.emergency_outlined, size: 17),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Field(
                      label: 'NOTES',
                      hint: 'Antecedents, objectifs, remarques du coach...',
                      child: TextFormField(
                        controller: _notes,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'facultatif',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => Get.back<void>(),
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded, size: 17),
                  label: Text(
                    _existing == null ? 'Creer la fiche' : 'Enregistrer',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
