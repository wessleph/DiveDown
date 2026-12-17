import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/dive/diver.dart';
import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';
import '../common/save_failed_dialog.dart';
import 'tour_screen.dart';

/// Erster Start: Taucher anlegen (ui-spec §5.1).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  static const path = '/welcome';

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _name = TextEditingController();
  bool _saving = false;
  Diver? _created;

  /// Suggested by the phone's region, stored with „Los geht’s“ (ADR 0010).
  UnitSystem _units = unitSystemForRegion(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _saving = true);
    try {
      // Created on an earlier try whose second step failed (T46.13).
      final name = _name.text.trim();
      final created = _created;
      final diver = created != null && created.name == name
          ? created
          : _created = await ref
                .read(diverRepositoryProvider)
                .create(Diver(name: name));
      await ref.read(unitSystemProvider.notifier).set(_units);
      await ref.read(appSettingsProvider).setActiveDiverId(diver.id!);
    } on Object catch (error) {
      // The name stays; „Los geht’s“ works again (K10, T46.9).
      if (!mounted) return;
      setState(() => _saving = false);
      await showSaveFailed(context, ref, error);
      return;
    }
    ref.invalidate(activeDiverProvider);
    if (mounted) context.go(TourScreen.path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hasName = _name.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),
            Text(l10n.welcomeTitle, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(l10n.welcomeBody, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => hasName && !_saving ? _start() : null,
              decoration: InputDecoration(
                labelText: l10n.welcomeName,
                helperText: hasName ? null : l10n.welcomeNameMissing,
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.units, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<UnitSystem>(
              showSelectedIcon: false,
              segments: [
                for (final system in UnitSystem.values)
                  ButtonSegment(
                    value: system,
                    label: Text(unitSystemLabel(l10n, system)),
                  ),
              ],
              selected: {_units},
              onSelectionChanged: (s) => setState(() => _units = s.single),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: hasName && !_saving ? _start : null,
              child: Text(l10n.welcomeStart),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.welcomeLocalOnly,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
