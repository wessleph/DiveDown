import 'package:flutter/material.dart';

import '../../domain/certification/certification.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';

/// Full-screen viewer for a diving certification card image together with its
/// number and issue date so it can be shown offline at check-in.
class CertificationCardViewer extends StatelessWidget {
  const CertificationCardViewer({
    super.key,
    required this.certification,
    this.onEdit,
  });

  final Certification certification;
  final VoidCallback? onEdit;

  static Future<void> show(
    BuildContext context,
    Certification certification, {
    VoidCallback? onEdit,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) =>
          CertificationCardViewer(certification: certification, onEdit: onEdit),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final image = certification.cardImage;
    final number = certification.number?.trim();
    final hasNumber = number != null && number.isNotEmpty;
    final issued = certification.issuedOn;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${certification.organization} · ${certification.name}'),
        actions: [
          if (onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.detailEdit,
              onPressed: () {
                Navigator.of(context).pop();
                onEdit!();
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: image == null
                  ? const SizedBox.shrink()
                  : InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(image, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              color: Colors.white.withValues(alpha: 0.08),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasNumber)
                    SelectableText(
                      '#$number',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                    ),
                  if (issued != null) ...[
                    if (hasNumber) const SizedBox(height: 4),
                    Text(
                      l10n.dateFormat.format(issued),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.white70),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    l10n.certificationCardZoomHint,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Colors.white54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
