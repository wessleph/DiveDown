import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database.dart';
import '../domain/diagnostics/diagnostic_log.dart';
import '../domain/settings/app_settings.dart';
import '../l10n/app_localizations.dart';
import 'app.dart';
import 'app_locale.dart';
import 'providers.dart';
import 'theme.dart';

/// Opens the database before the app starts. While opening it shows
/// nothing, on failure an error card with „Erneut versuchen“ (ui-spec §4).
class AppStartupGate extends StatefulWidget {
  const AppStartupGate({
    super.key,
    required this.openDatabase,
    this.diagnosticLog,
  });

  /// Opens the database and loads the catalogue; may throw.
  final Future<AppDatabase> Function() openDatabase;

  /// The app's diagnostic log (T10); null keeps nothing.
  final DiagnosticLog? diagnosticLog;

  @override
  State<AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<AppStartupGate> {
  late Future<AppDatabase> _opening = widget.openDatabase();

  /// New after a restore or retry, so the FutureBuilder never reuses a closed
  /// database snapshot and every provider starts fresh (T11).
  var _generation = 0;

  void _restart() => setState(() {
    _generation++;
    _opening = widget.openDatabase();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      key: ValueKey(_generation),
      future: _opening,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        if (snapshot.data case final db?) {
          return ProviderScope(
            key: ValueKey(_generation),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              restartAppProvider.overrideWithValue(_restart),
              if (widget.diagnosticLog case final log?)
                diagnosticLogProvider.overrideWithValue(log),
            ],
            child: const DiveDownApp(),
          );
        }
        if (!snapshot.hasError) return const SizedBox.shrink();
        return _StartupError(onRetry: _restart);
      },
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      // No database, so no setting: the phone's language (ADR 0009).
      localeListResolutionCallback: (device, _) =>
          resolveAppLocale(device ?? const [], AppLanguage.system),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: SingleChildScrollView(
                child: Card(
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.startupError, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: onRetry,
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
