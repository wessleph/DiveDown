import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../domain/equipment/equipment.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';

/// German name of an equipment kind (ui-spec §5.11).
String equipmentKindLabel(AppLocalizations l10n, EquipmentKind kind) =>
    switch (kind) {
      EquipmentKind.suit => l10n.equipmentKindSuit,
      EquipmentKind.bcd => l10n.equipmentKindBcd,
      EquipmentKind.regulator => l10n.equipmentKindRegulator,
      EquipmentKind.computer => l10n.equipmentKindComputer,
      EquipmentKind.tank => l10n.equipmentKindTank,
      EquipmentKind.mask => l10n.equipmentKindMask,
      EquipmentKind.fins => l10n.equipmentKindFins,
      EquipmentKind.light => l10n.equipmentKindLight,
      EquipmentKind.other => l10n.equipmentKindOther,
    };

/// Icon of an equipment kind, in lists and chips.
IconData equipmentKindIcon(EquipmentKind kind) => switch (kind) {
  EquipmentKind.suit => Icons.checkroom,
  EquipmentKind.bcd => Icons.backpack_outlined,
  EquipmentKind.regulator => Icons.air,
  EquipmentKind.computer => Icons.watch_outlined,
  EquipmentKind.tank => Icons.propane_tank_outlined,
  EquipmentKind.mask => Icons.visibility_outlined,
  EquipmentKind.fins => Icons.scuba_diving,
  EquipmentKind.light => Icons.flashlight_on_outlined,
  EquipmentKind.other => Icons.category_outlined,
};

/// „6“, „6,5“ (or „6.5“ in English): lead with at most one decimal and
/// the separator of the app language (ADR 0009).
String formatKg(double kg, AppLocalizations l10n) {
  final rounded = (kg * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : l10n.units.fixed(rounded, 1);
}

/// The name of a piece of equipment; a deleted one muted and marked
/// „(gelöscht)“, not by colour alone (ui-spec §5.3, §7; T52.4).
class EquipmentName extends StatelessWidget {
  const EquipmentName(this.name, {super.key, required this.deleted});

  final String name;
  final bool deleted;

  @override
  Widget build(BuildContext context) {
    if (!deleted) return Text(name);
    final muted = TextStyle(
      color: Theme.of(context).extension<DiveColors>()!.onSurfaceMuted,
    );
    // Wraps with large text instead of running out of the chip (T54.1);
    // a chip's own text style allows one line only.
    return Wrap(
      spacing: 4,
      children: [
        Text(
          name,
          style: muted,
          softWrap: true,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
        Text(AppLocalizations.of(context).equipmentDeletedSuffix, style: muted),
      ],
    );
  }
}
