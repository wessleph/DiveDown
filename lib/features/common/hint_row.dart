import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Above this text size a button no longer fits beside its sentence.
const _stackFrom = 1.2;

/// A sentence with a button beside it; with large text the button moves
/// below, so the sentence keeps its room (ui-spec §4, T58).
class HintRow extends StatelessWidget {
  const HintRow({
    super.key,
    this.leading,
    required this.text,
    required this.action,
    this.trailing,
  });

  /// With its own distance to the sentence.
  final Widget? leading;
  final Widget text;
  final Widget action;

  /// Stays beside the sentence, e.g. „✕“.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(1) > _stackFrom;
    // Read in this order, also where the button is below (T64.4).
    Widget ordered(double order, Widget child) =>
        Semantics(sortKey: OrdinalSortKey(order), child: child);
    final action = ordered(1, this.action);
    final row = Row(
      children: [
        ?leading,
        Expanded(child: ordered(0, text)),
        if (!stacked) action,
        if (trailing case final trailing?) ...[
          // Two things to tap, 8 dp apart (ui-spec §7, T59.4).
          const SizedBox(width: 8),
          ordered(2, trailing),
        ],
      ],
    );
    if (!stacked) return row;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          if (trailing != null) const SizedBox(height: 8),
          action,
        ],
      ),
    );
  }
}
