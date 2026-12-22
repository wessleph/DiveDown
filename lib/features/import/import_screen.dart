import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/import/health_import.dart';
import '../../l10n/app_localizations.dart';
import '../common/icon_badge.dart';
import '../logbook/manual_dive_screen.dart';
import 'dive_computer_screen.dart';
import 'fit_import_screen.dart';
import 'health_import_screen.dart';
import 'last_used.dart';

/// Choose where dives come from (ui-spec §5.5): a sheet over the logbook
/// since T80, with entering by hand as the last, quiet choice.
class ImportScreen extends ConsumerWidget {
  const ImportScreen({super.key});

  static const path = '/logbook/import';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    Future<void> pickFit() async {
      final file = await ref.read(importFilePickerProvider).pick();
      if (file == null || !context.mounted) return;
      ref.read(pendingImportFileProvider.notifier).set(file);
      context.go(FitImportScreen.path);
    }

    // The known device with the newest dive (ui-spec §5.5, T28).
    final known = ref.watch(knownComputersProvider).value ?? const [];
    final newest = known
        .where((k) => k.lastDive != null)
        .fold<({String product, DateTime lastDive})?>(
          null,
          (best, k) => best == null || k.lastDive!.isAfter(best.lastDive)
              ? (product: k.computer.product, lastDive: k.lastDive!)
              : best,
        );

    final theme = Theme.of(context);
    final sources = [
      _Source(
        icon: Icons.watch_outlined,
        title: l10n.importSourceComputer,
        subtitle: l10n.importSourceComputerHint,
        note: newest == null
            ? null
            : lastUsedText(
                l10n,
                newest.product,
                newest.lastDive,
                DateTime.now(),
              ),
        onTap: () => context.go(DiveComputerScreen.path),
      ),
      if (defaultTargetPlatform == TargetPlatform.iOS)
        ...switch (ref.watch(healthAvailabilityProvider).value) {
          HealthAvailability.available => [
            _Source(
              icon: Icons.favorite_outline,
              title: l10n.importSourceHealth,
              subtitle: l10n.importSourceHealthHint,
              onTap: () => context.go(HealthImportScreen.path),
            ),
          ],
          // Diving workouts exist in HealthKit from iOS 17 (T6.10).
          HealthAvailability.needsNewerIos => [
            _Source(
              icon: Icons.favorite_outline,
              title: l10n.importSourceHealth,
              subtitle: l10n.importSourceHealthHint,
              note: l10n.healthNeedsNewerIos,
              onTap: null,
            ),
          ],
          HealthAvailability.unavailable || null => const <Widget>[],
        },
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Source(
            icon: Icons.description_outlined,
            title: l10n.importSourceFit,
            subtitle: l10n.importSourceFitHint,
            onTap: pickFit,
          ),
          Padding(
            // Below the text of the row.
            padding: const EdgeInsetsDirectional.only(start: 62, bottom: 4),
            child: TextButton(
              onPressed: () => showFitGuide(context),
              child: Text(l10n.fitGuideTitle),
            ),
          ),
        ],
      ),
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.addDive,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, source) in sources.indexed) ...[
                    if (i > 0)
                      Divider(height: 1, color: theme.colorScheme.outline),
                    source,
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => context.go(ManualDiveScreen.newPath),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.logbookManualEntry),
            ),
          ],
        ),
      ),
    );
  }
}

/// The three steps to export a FIT file from the Suunto app (ui-spec §5.8).
Future<void> showFitGuide(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.fitGuideTitle),
      content: Text(l10n.fitGuideSteps),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.ok),
        ),
      ],
    );
  },
);

class _Source extends StatelessWidget {
  const _Source({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.note,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// A third, quieter line, e.g. „Zuletzt: EON Core, vor 3 Tagen“.
  final String? note;

  /// Null shows the card disabled.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return Semantics(
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                IconBadge(icon, enabled: onTap != null),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                      if (note case final n?)
                        Text(
                          n,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right, color: colors.onSurfaceMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
