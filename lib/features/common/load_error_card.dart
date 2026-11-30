import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../settings/diagnostics_screen.dart';

/// Unexpected read error (ui-spec §4, T49.5): icon, short cause,
/// „Erneut versuchen“ and „Logs an Entwickler senden“.
class LoadErrorCard extends StatelessWidget {
  const LoadErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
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
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.push(DiagnosticsScreen.path),
                  child: Text(l10n.sendLogs),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
