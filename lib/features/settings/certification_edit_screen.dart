import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_action.dart';
import '../../app/providers.dart';
import '../../domain/certification/certification.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';
import '../common/save_failed_dialog.dart';

/// Add or edit a diving certification / brevet (v1.3).
class CertificationEditScreen extends ConsumerStatefulWidget {
  const CertificationEditScreen({super.key, this.certificationId});

  static const newPath = '/settings/certification/new';
  static String pathFor(String id) => '/settings/certification/$id';

  final String? certificationId;

  @override
  ConsumerState<CertificationEditScreen> createState() =>
      _CertificationEditScreenState();
}

class _CertificationEditScreenState
    extends ConsumerState<CertificationEditScreen> {
  static const _commonOrgs = ['PADI', 'SSI', 'CMAS', 'NAUI', 'GUE', 'SDI/TDI'];

  final _org = TextEditingController();
  final _name = TextEditingController();
  final _number = TextEditingController();
  final _notes = TextEditingController();
  final _orgFocus = FocusNode();
  final _nameFocus = FocusNode();

  DateTime? _issuedOn;
  Certification? _original;
  bool _loaded = false;
  bool _submitted = false;
  bool _saving = false;
  ({String org, String name, String number, DateTime? issuedOn, String notes})?
  _initial;

  bool get _isEdit => widget.certificationId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _org.dispose();
    _name.dispose();
    _number.dispose();
    _notes.dispose();
    _orgFocus.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isEdit) {
      final all = await ref.read(certificationListProvider.future);
      _original = all.where((c) => c.id == widget.certificationId).firstOrNull;
      if (_original case final c?) {
        _org.text = c.organization;
        _name.text = c.name;
        _number.text = c.number ?? '';
        _issuedOn = c.issuedOn;
        _notes.text = c.notes ?? '';
      }
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _initial = _current;
    });
  }

  ({String org, String name, String number, DateTime? issuedOn, String notes})
  get _current => (
    org: _org.text,
    name: _name.text,
    number: _number.text,
    issuedOn: _issuedOn,
    notes: _notes.text,
  );

  bool get _dirty => _loaded && !_saving && _current != _initial;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _issuedOn ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _issuedOn = DateTime.utc(picked.year, picked.month, picked.day),
    );
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_org.text.trim().isEmpty) {
      _orgFocus.requestFocus();
      return;
    }
    if (_name.text.trim().isEmpty) {
      _nameFocus.requestFocus();
      return;
    }
    final diver = await ref.read(activeDiverProvider.future);
    if (diver == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(certificationRepositoryProvider)
          .save(
            diver.id!,
            Certification(
              id: _original?.id,
              organization: _org.text,
              name: _name.text,
              number: _number.text,
              issuedOn: _issuedOn,
              notes: _notes.text,
            ),
          );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showSaveFailed(context, ref, error);
      return;
    }
    if (!mounted) return;
    ref.invalidate(certificationListProvider);
    context.pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final original = _original;
    if (original == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          l10n.certificationDeleteQuestion(
            '${original.organization} ${original.name}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(certificationRepositoryProvider).delete(original.id!);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showSaveFailed(context, ref, error);
      return;
    }
    if (!mounted) return;
    ref.invalidate(certificationListProvider);
    context.pop();
  }

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _dirty) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isEdit ? l10n.certificationEditTitle : l10n.certificationNewTitle,
          ),
          actions: [
            if (_isEdit && _original != null)
              IconButton(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.delete,
              ),
          ],
        ),
        body: !_loaded
            ? const SizedBox.shrink()
            : BodyWithBottomAction(
                content: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    TextField(
                      controller: _org,
                      focusNode: _orgFocus,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: l10n.certificationOrgField,
                        errorText: _submitted && _org.text.trim().isEmpty
                            ? l10n.certificationOrgMissing
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final org in _commonOrgs)
                          ChoiceChip(
                            label: Text(org),
                            selected:
                                _org.text.trim().toUpperCase() ==
                                org.toUpperCase(),
                            onSelected: (_) => setState(() => _org.text = org),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _name,
                      focusNode: _nameFocus,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.certificationNameField,
                        errorText: _submitted && _name.text.trim().isEmpty
                            ? l10n.certificationNameMissing
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _number,
                      decoration: InputDecoration(
                        labelText: l10n.certificationNumberField,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.certificationDateField,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _issuedOn == null
                                  ? '–'
                                  : l10n.dateFormat.format(_issuedOn!),
                            ),
                          ),
                          TextButton(
                            onPressed: _saving ? null : _pickDate,
                            child: Text(l10n.certificationDatePick),
                          ),
                          if (_issuedOn != null)
                            IconButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _issuedOn = null),
                              icon: const Icon(Icons.close),
                              tooltip: l10n.certificationDateClear,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.certificationNotesField,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
                action: SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ),
      ),
    );
  }
}
