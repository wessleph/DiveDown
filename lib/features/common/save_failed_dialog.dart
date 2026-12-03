import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/storage_full.dart';
import '../../domain/diagnostics/diagnostic_log.dart';
import '../../l10n/app_localizations.dart';
import '../settings/diagnostics_screen.dart';

/// Logs the kind of error only, never its message: that can hold the SQL
/// with the user's values.
Future<void> logSaveFailed(
  DiagnosticLog log,
  Object error, {
  required String what,
}) => log.log(
  errorLogCategory,
  LogLevel.error,
  '$what failed: ${error.runtimeType}'
  '${isStorageFull(error) ? ' (storage full)' : ''}',
);

/// A write failed (ui-spec §4, T46.9): full storage gets the §4 dialog,
/// anything else [text] (default „Speichern fehlgeschlagen …“) with „Logs an
/// Entwickler senden“. The page stays as it was; the caller re-enables its
/// action.
Future<void> showSaveFailed(
  BuildContext context,
  WidgetRef ref,
  Object error, {
  String what = 'save',
  String? text,
}) async {
  final full = isStorageFull(error);
  await logSaveFailed(ref.read(diagnosticLogProvider), error, what: what);
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final logs = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(full ? l10n.storageFull : text ?? l10n.saveFailed),
      actions: [
        if (!full)
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.sendLogs),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
  if (logs == true && context.mounted) {
    await context.push(DiagnosticsScreen.path);
  }
}
