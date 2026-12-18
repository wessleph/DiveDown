import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/backup/logbook_backup.dart';
import '../../domain/diagnostics/diagnostic_log.dart';
import '../../domain/import/file_import.dart';
import '../../l10n/app_localizations.dart';
import 'diagnostics_screen.dart';
import '../common/app_formats.dart';

/// „Logbuch sichern“ (ui-spec §5.12): hint and warning, then the share
/// dialog with the backup file.
Future<void> showCreateBackup(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      final warning = theme.extension<DiveColors>()!.warning;
      return AlertDialog(
        title: Text(l10n.backupEntry),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.backupInfo),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.backupWarning,
                    style: TextStyle(color: warning),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.backupCreate),
          ),
        ],
      );
    },
  );
  if (ok != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final backupActions = ref.read(backupActionsProvider);
  final shareFile = ref.read(shareFileProvider);
  final settings = ref.read(appSettingsProvider);
  final log = ref.read(diagnosticLogProvider);
  try {
    final file = await backupActions.create(
      fileNamePrefix: l10n.backupFilePrefix,
    );
    // Closed without a target: nothing was saved anywhere (T49.4).
    if (!await shareFile(file.name, file.bytes)) return;
    await settings.setLastBackupAt(clock.now().toUtc());
    if (context.mounted) {
      ref.invalidate(backupReminderProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupCreated)));
    }
  } on Object catch (e) {
    await log.log(
      backupLogCategory,
      LogLevel.error,
      'backup failed: ${e.runtimeType}',
    );
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupFailed)));
    }
  }
}

/// Runs [restore] behind a dialog that cannot be closed: the database is
/// shut meanwhile (T57). The dialog always goes away again; an unexpected
/// error counts as a failed restore.
Future<RestoreResult> _restoreLocked(
  NavigatorState navigator,
  BuildContext context,
  Future<RestoreResult> Function() restore,
) async {
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Text(AppLocalizations.of(context).restoreRunning),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  unawaited(navigator.push(route));
  try {
    // Reading the file blocks the app, so let the dialog fade in first.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return await restore();
  } on Object catch (error) {
    return RestoreFailed(error);
  } finally {
    if (navigator.mounted && route.isActive) navigator.removeRoute(route);
  }
}

/// „Logbuch wiederherstellen“ (ui-spec §5.12): choose, check, confirm,
/// replace, then reopen the app.
Future<void> runRestore(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final picked = await ref.read(backupFilePickerProvider).pick();
  if (picked == null || !context.mounted) return;
  final actions = ref.read(backupActionsProvider);

  Future<void> tell(String text, {bool offerLogs = false}) async {
    final logs = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(text),
        actions: [
          if (offerLogs)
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

  String problemText(BackupProblem problem) => switch (problem) {
    BackupProblem.tooLarge => l10n.restoreTooLarge,
    BackupProblem.invalid => l10n.restoreInvalid,
    BackupProblem.corrupt => l10n.restoreCorrupt,
    BackupProblem.newerVersion => l10n.restoreNewer,
  };

  final ImportFile file;
  switch (picked) {
    case Picked(file: final f):
      file = f;
    case PickFailed(reason: FileImportFailure.tooLarge):
      await tell(l10n.restoreTooLarge);
      return;
    case PickFailed():
      await tell(l10n.restoreInvalid);
      return;
  }
  if (!context.mounted) return;

  final check = await actions.inspect(file.bytes);
  if (!context.mounted) return;
  if (check case BackupRejected(:final problem)) {
    await tell(problemText(problem));
    return;
  }
  final manifest = (check as BackupReadable).manifest;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.restoreEntry),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.restoreSummary(
              l10n.dateFormat.format(manifest.createdAt.toLocal()),
              manifest.diveCount,
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(l10n.restoreReplaceInfo),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.restoreAction),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;

  // Read before the database closes: afterwards the page may be gone.
  final restart = ref.read(restartAppProvider);
  final log = ref.read(diagnosticLogProvider);
  final result = await _restoreLocked(
    Navigator.of(context, rootNavigator: true),
    context,
    () => actions.restore(file.bytes),
  );
  await log.log(
    backupLogCategory,
    LogLevel.info,
    'restore: ${result.runtimeType}',
  );
  if (!context.mounted) {
    // Replaced or tried: the closed database must be opened again (T46.8).
    if (result is! RestoreRejected) restart();
    return;
  }
  switch (result) {
    case Restored():
      await tell(l10n.restoreDone);
      // The database was replaced: open it again with fresh providers.
      restart();
    case RestoreRejected(:final problem):
      await tell(problemText(problem));
    case RestoreFailed(:final error, :final oldLogbookKept, :final copyKept):
      // The database was closed for the attempt: open it again (K4, T46.8),
      // whatever happens below. The kind of error only, no paths.
      try {
        await log.log(
          backupLogCategory,
          LogLevel.error,
          'restore failed: ${error.runtimeType}',
        );
        if (context.mounted) {
          await tell(switch ((oldLogbookKept, copyKept)) {
            (true, _) => l10n.restoreFailed,
            (false, true) => l10n.restoreFailedDamaged,
            (false, false) => l10n.restoreFailedNoCopy,
          }, offerLogs: true);
        }
      } finally {
        restart();
      }
  }
}
