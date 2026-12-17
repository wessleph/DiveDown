import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/settings/app_settings.dart';
import '../domain/units/unit_formatter.dart';
import '../features/common/app_formats.dart';
import '../features/import/fit_import_screen.dart';
import '../l10n/app_localizations.dart';
import 'app_locale.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class DiveDownApp extends ConsumerWidget {
  const DiveDownApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // „Teilen → DiveDown“ opens the FIT preview from anywhere (ui-spec §2).
    ref.listen(sharedFileEventsProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        ref.read(pendingImportFileProvider.notifier).set(value);
        ref.read(routerProvider).go(FitImportScreen.path);
      }
    });
    // Wait for the setting „Sprache“, so a chosen language never flashes in
    // the phone's language first (review T74). A read error falls back to
    // the phone's language. The same for „Einheiten“ (T76.4); a read error
    // falls back to metric.
    final language = ref.watch(appLanguageProvider);
    final units = ref.watch(unitSystemProvider);
    // Riverpod keeps retrying after an error; do not wait for that.
    bool waiting(AsyncValue<Object> setting) =>
        setting.isLoading && !setting.hasValue && !setting.hasError;
    if (waiting(language) || waiting(units)) {
      return const SizedBox.shrink();
    }
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: switch (ref.watch(themeModeProvider).value) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      // The setting „Sprache“, else the phone's language, else English
      // (ADR 0009).
      locale: switch (language.value) {
        null || AppLanguage.system => null,
        final language => Locale(language.name),
      },
      localeListResolutionCallback: (device, _) =>
          resolveAppLocale(device ?? const [], AppLanguage.system),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // Above the navigator, so dialogs and sheets have it too.
      builder: (context, child) => UnitSystemScope(
        system: units.value ?? UnitSystem.metric,
        child: child!,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
