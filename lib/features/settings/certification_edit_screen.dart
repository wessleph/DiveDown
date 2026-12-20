import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_action.dart';
import '../../app/providers.dart';
import '../../domain/certification/certification.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';
import '../common/dive_date_picker.dart';
import '../common/save_failed_dialog.dart';
import 'certification_card_viewer.dart';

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
  Uint8List? _cardImage;
  String? _cardError;
  bool _pickingCard = false;
  Certification? _original;
  bool _loaded = false;
  bool _submitted = false;
  bool _saving = false;
  ({
    String org,
    String name,
    String number,
    DateTime? issuedOn,
    String notes,
    Uint8List? cardImage,
  })?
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
        _cardImage = c.cardImage;
      }
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _initial = _current;
    });
  }

  ({
    String org,
    String name,
    String number,
    DateTime? issuedOn,
    String notes,
    Uint8List? cardImage,
  })
  get _current => (
    org: _org.text,
    name: _name.text,
    number: _number.text,
    issuedOn: _issuedOn,
    notes: _notes.text,
    cardImage: _cardImage,
  );

  bool get _dirty {
    if (!_loaded || _saving) return false;
    final initial = _initial;
    if (initial == null) return false;
    return _org.text != initial.org ||
        _name.text != initial.name ||
        _number.text != initial.number ||
        _issuedOn != initial.issuedOn ||
        _notes.text != initial.notes ||
        !listEquals(_cardImage, initial.cardImage);
  }

  Future<void> _pickCardImage() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _pickingCard = true;
      _cardError = null;
    });
    final result = await ref.read(certificationCardPhotoLoaderProvider)();
    if (!mounted) return;
    setState(() {
      _pickingCard = false;
      switch (result) {
        case null:
          break;
        case CardPhoto(:final pngBytes):
          _cardImage = pngBytes;
          _cardError = null;
        case CardPhotoFailed(reason: CardPhotoFailure.tooLarge):
          _cardError = l10n.certificationCardTooLarge;
        case CardPhotoFailed(reason: CardPhotoFailure.unreadable):
          _cardError = l10n.certificationCardUnreadable;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDiveDatePicker(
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
              cardImage: _cardImage,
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
                    const SizedBox(height: 16),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.certificationCardField,
                        errorText: _cardError,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_cardImage case final bytes?) ...[
                            GestureDetector(
                              onTap: () => CertificationCardViewer.show(
                                context,
                                Certification(
                                  id: _original?.id,
                                  organization: _org.text.trim().isEmpty
                                      ? '–'
                                      : _org.text.trim(),
                                  name: _name.text.trim(),
                                  number: _number.text.trim().isEmpty
                                      ? null
                                      : _number.text.trim(),
                                  issuedOn: _issuedOn,
                                  notes: _notes.text.trim().isEmpty
                                      ? null
                                      : _notes.text.trim(),
                                  cardImage: bytes,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                  ),
                                  child: Image.memory(
                                    bytes,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _saving || _pickingCard
                                      ? null
                                      : _pickCardImage,
                                  icon: const Icon(Icons.photo_outlined),
                                  label: Text(l10n.certificationCardChange),
                                ),
                                TextButton.icon(
                                  onPressed: _saving || _pickingCard
                                      ? null
                                      : () => setState(() {
                                          _cardImage = null;
                                          _cardError = null;
                                        }),
                                  icon: const Icon(Icons.delete_outline),
                                  label: Text(l10n.certificationCardRemove),
                                ),
                              ],
                            ),
                          ] else ...[
                            Text(
                              l10n.certificationCardHint,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                onPressed: _saving || _pickingCard
                                    ? null
                                    : _pickCardImage,
                                icon: _pickingCard
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.credit_card_outlined),
                                label: Text(l10n.certificationCardPick),
                              ),
                            ),
                          ],
                        ],
                      ),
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
