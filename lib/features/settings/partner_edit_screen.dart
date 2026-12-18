import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_action.dart';
import '../../app/providers.dart';
import '../../domain/partner/partner.dart';
import '../../l10n/app_localizations.dart';
import '../common/save_failed_dialog.dart';
import 'partner_texts.dart';

/// „Tauchpartner bearbeiten“: name, role, delete (ui-spec §5.11, T78).
class PartnerEditScreen extends ConsumerStatefulWidget {
  const PartnerEditScreen({super.key, required this.partnerId});

  static String pathFor(String id) => '/settings/partner/$id';

  final String partnerId;

  @override
  ConsumerState<PartnerEditScreen> createState() => _PartnerEditScreenState();
}

class _PartnerEditScreenState extends ConsumerState<PartnerEditScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  PartnerRole _role = PartnerRole.buddy;

  /// Set once loaded.
  Partner? _original;
  bool _loaded = false;
  bool _submitted = false;
  bool _saving = false;

  /// The refused name; the message goes as soon as the name changes.
  String? _takenName;
  ({PartnerRole role, String name})? _initial;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await ref.read(partnerListProvider.future);
    _original = all.where((p) => p.id == widget.partnerId).firstOrNull;
    if (_original case final p?) {
      _role = p.role;
      _name.text = p.name;
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _initial = _current;
    });
  }

  ({PartnerRole role, String name}) get _current =>
      (role: _role, name: _name.text);

  bool get _dirty => _loaded && !_saving && _current != _initial;

  String? _nameError(AppLocalizations l10n) {
    if (_submitted && _name.text.trim().isEmpty) return l10n.partnerNameMissing;
    return _takenName == _name.text ? l10n.partnerNameTaken : null;
  }

  /// Dives show the name and the role, too.
  void _refresh() {
    ref.invalidate(partnerListProvider);
    ref.invalidate(diveDetailProvider);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final original = _original;
    if (original == null) return;
    if (_name.text.trim().isEmpty) {
      _nameFocus.requestFocus();
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(partnerRepositoryProvider)
          .update(Partner(id: original.id, name: _name.text, role: _role));
    } on PartnerNameTaken {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _takenName = _name.text;
      });
      _nameFocus.requestFocus();
      return;
    } on Object catch (error) {
      await _failed(error);
      return;
    }
    if (!mounted) return;
    _refresh();
    context.pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final e = _original!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.partnerDeleteQuestion(e.name)),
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
      await ref.read(partnerRepositoryProvider).delete(e.id!);
    } on Object catch (error) {
      await _failed(error);
      return;
    }
    if (!mounted) return;
    _refresh();
    context.pop();
  }

  /// The page stays as it was; the buttons work again (K10, T46.9).
  Future<void> _failed(Object error) async {
    if (!mounted) return;
    setState(() => _saving = false);
    await showSaveFailed(context, ref, error);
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
    if (discard == true && mounted) {
      _initial = _current;
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          // Smaller rather than cut off with large text (T65.3).
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(l10n.partnerEditTitle),
          ),
          actions: [
            if (_original != null)
              PopupMenuButton<String>(
                onSelected: (_) => _delete(),
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                ],
              ),
          ],
        ),
        body: !_loaded
            ? const SizedBox.shrink()
            : BodyWithBottomAction(
                action: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.save),
                ),
                content: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    TextField(
                      controller: _name,
                      focusNode: _nameFocus,
                      maxLength: Partner.maxNameLength,
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.requiredField(l10n.partnerNameField),
                        errorText: _nameError(l10n),
                        errorMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<PartnerRole>(
                      showSelectedIcon: false,
                      segments: [
                        for (final role in PartnerRole.values)
                          ButtonSegment(
                            value: role,
                            label: Text(partnerRoleLabel(l10n, role)),
                          ),
                      ],
                      selected: {_role},
                      onSelectionChanged: (s) =>
                          setState(() => _role = s.single),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
