import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Icon on a small tinted tile, in front of a row (T80).
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.enabled = true});

  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: colors.surfaceTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: enabled ? theme.colorScheme.primary : colors.onSurfaceMuted,
      ),
    );
  }
}
