import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../domain/partner/partner.dart';
import '../../l10n/app_localizations.dart';

/// „Buddy“ or „Guide“ (ui-spec §5.11).
String partnerRoleLabel(AppLocalizations l10n, PartnerRole role) =>
    switch (role) {
      PartnerRole.buddy => l10n.partnerRoleBuddy,
      PartnerRole.guide => l10n.partnerRoleGuide,
    };

IconData partnerRoleIcon(PartnerRole role) => switch (role) {
  PartnerRole.buddy => Icons.person_outline,
  PartnerRole.guide => Icons.tour_outlined,
};

/// „Anna“, „Omar · Guide“: the role in words, not by the icon alone.
String partnerLabel(AppLocalizations l10n, Partner p) => switch (p.role) {
  PartnerRole.buddy => p.name,
  PartnerRole.guide => l10n.partnerWithRole(
    p.name,
    partnerRoleLabel(l10n, p.role),
  ),
};

/// Guides first, then buddies; the order within each stays.
List<Partner> guidesFirst(Iterable<Partner> partners) => [
  ...partners.where((p) => p.role == PartnerRole.guide),
  ...partners.where((p) => p.role != PartnerRole.guide),
];

/// For the icons of a partner chip: by default they are as wide as the chip
/// is high, which leaves no room for a name on several lines (T78.17).
const partnerChipIconBox = BoxConstraints(minWidth: 18, maxWidth: 18);

/// With the padding around it, 48 dp to tap (ui-spec §7).
const partnerChipDeleteBox = BoxConstraints(minWidth: 32, maxWidth: 32);

/// [partnerLabel] inside a chip; a deleted partner muted and marked
/// „(gelöscht)“.
class PartnerChipLabel extends StatelessWidget {
  const PartnerChipLabel(this.partner, {super.key});

  final Partner partner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = partner.deleted
        ? TextStyle(
            color: Theme.of(context).extension<DiveColors>()!.onSurfaceMuted,
          )
        : null;
    // A chip's own text style allows one line only; a long name wraps
    // (T78.17).
    final name = Text(
      partnerLabel(l10n, partner),
      style: style,
      softWrap: true,
      maxLines: 20,
    );
    if (!partner.deleted) return name;
    return Wrap(
      spacing: 4,
      children: [
        name,
        Text(l10n.equipmentDeletedSuffix, style: style),
      ],
    );
  }
}
