import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/partner/partner.dart';
import '../../l10n/app_localizations.dart';
import '../settings/partner_texts.dart';

/// [chosen] with the person of this [name] added: the one among [known],
/// else a new one with [role]. Unchanged for an empty name or one that is
/// already there; someone deleted is replaced, so that they come back.
List<Partner> withPartnerNamed(
  List<Partner> chosen,
  String name, {
  required List<Partner> known,
  PartnerRole role = PartnerRole.buddy,
}) {
  final key = Partner.nameKey(name);
  bool same(Partner p) => Partner.nameKey(p.name) == key;
  if (key.isEmpty || chosen.any((p) => same(p) && !p.deleted)) return chosen;
  return [
    ...chosen.where((p) => !same(p)),
    known.where(same).firstOrNull ?? Partner(name: name.trim(), role: role),
  ];
}

/// „Tauchpartner“ in the form: the chosen people as chips and a field with
/// suggestions below it (ui-spec §5.4, T78). Like the dive site, the list
/// sits in the page.
class PartnerField extends ConsumerStatefulWidget {
  const PartnerField({
    super.key,
    required this.controller,
    required this.chosen,
    required this.onChanged,
    required this.onTyped,
  });

  final TextEditingController controller;
  final List<Partner> chosen;
  final ValueChanged<List<Partner>> onChanged;
  final VoidCallback onTyped;

  @override
  ConsumerState<PartnerField> createState() => _PartnerFieldState();
}

class _PartnerFieldState extends ConsumerState<PartnerField> {
  static const _maxRecent = 5;
  final _focus = FocusNode();

  /// Dragging the page hides the keyboard and takes the focus; the list
  /// stays until someone is chosen or another field is used (review W1).
  bool _open = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
  }

  void _focusMoved() {
    final now = FocusManager.instance.primaryFocus;
    // Without a focused field the focus is on the page itself.
    final open = _focus.hasFocus || (_open && now is FocusScopeNode);
    if (open != _open) setState(() => _open = open);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    _focus.dispose();
    super.dispose();
  }

  void _add(
    String name,
    List<Partner> known, [
    PartnerRole role = PartnerRole.buddy,
  ]) {
    final next = withPartnerNamed(
      widget.chosen,
      name,
      known: known,
      role: role,
    );
    widget.controller.clear();
    _open = false;
    _focus.unfocus();
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final known = ref.watch(recentPartnersProvider).value ?? const [];
    final text = widget.controller.text.trim();
    final key = Partner.nameKey(text);

    bool isChosen(String nameKey) => widget.chosen.any(
      (p) => !p.deleted && Partner.nameKey(p.name) == nameKey,
    );
    final free = known.where((p) => !isChosen(Partner.nameKey(p.name)));
    // A name not confirmed yet keeps its rows in any case.
    final open = _open || key.isNotEmpty;
    final matches = !open
        ? const <Partner>[]
        : key.isEmpty
        ? free.take(_maxRecent).toList()
        : free.where((p) => Partner.nameKey(p.name).contains(key)).toList();
    final isNew =
        key.isNotEmpty &&
        !isChosen(key) &&
        !known.any((p) => Partner.nameKey(p.name) == key);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.fieldPartners, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        if (widget.chosen.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in guidesFirst(widget.chosen))
                  InputChip(
                    avatarBoxConstraints: partnerChipIconBox,
                    deleteIconBoxConstraints: partnerChipDeleteBox,
                    avatar: Icon(
                      partnerRoleIcon(p.role),
                      size: 18,
                      color: p.deleted ? colors.onSurfaceMuted : colors.depth,
                    ),
                    label: PartnerChipLabel(p),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    deleteButtonTooltipMessage: l10n.partnerRemove(
                      p.name,
                      partnerRoleLabel(l10n, p.role),
                    ),
                    onDeleted: () => widget.onChanged([
                      for (final other in widget.chosen)
                        if (!identical(other, p)) other,
                    ]),
                  ),
              ],
            ),
          ),
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.words,
          autocorrect: false,
          maxLength: Partner.maxNameLength,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          // Room for the first suggestions above the keyboard.
          scrollPadding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.sizeOf(context).height * 0.25,
          ),
          onChanged: (_) => widget.onTyped(),
          onSubmitted: (name) => _add(name, known),
          decoration: InputDecoration(labelText: l10n.partnerAddField),
        ),
        if (matches.isNotEmpty || isNew)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final p in matches)
                  ListTile(
                    leading: Icon(partnerRoleIcon(p.role)),
                    title: Text(partnerLabel(l10n, p)),
                    onTap: () => _add(p.name, known),
                  ),
                if (isNew)
                  for (final role in PartnerRole.values)
                    ListTile(
                      leading: const Icon(Icons.person_add_alt),
                      title: Text(
                        l10n.partnerCreateAs(
                          text,
                          partnerRoleLabel(l10n, role),
                        ),
                      ),
                      onTap: () => _add(text, known, role),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}
