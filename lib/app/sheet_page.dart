import 'package:flutter/material.dart';

/// A route shown as a sheet over the page below it (T80). Being a page of the
/// router, the back key, links and the flows above it work as for any other.
class SheetPage extends Page<void> {
  const SheetPage({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute<void>(
    settings: this,
    builder: (_) => child,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  );
}
