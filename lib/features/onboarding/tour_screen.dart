import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_action.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/import/health_import.dart';
import '../../l10n/app_localizations.dart';
import '../logbook/logbook_screen.dart';

/// Rundgang (ui-spec §5.17, T69): six pages that present the app once.
///
/// Opened by „Los geht’s“ it ends in the logbook; pushed from the settings it
/// ends where it came from. Only „Los geht’s“ starts it by itself, so nothing
/// has to be remembered.
class TourScreen extends ConsumerStatefulWidget {
  const TourScreen({super.key});

  static const path = '/tour';

  @override
  ConsumerState<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends ConsumerState<TourScreen> {
  final _controller = PageController();
  int _page = 0;
  bool _ended = false;

  /// Runs while a page turns. A second tap then does not count: „Weiter“ turns
  /// into „Fertig“ half-way, and page 6 would never be seen (T70).
  Timer? _turning;
  static const _turn = Duration(milliseconds: 400);

  @override
  void dispose() {
    _turning?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _show(int page) {
    if (_turning != null) return;
    setState(() {
      _turning = Timer(_turn, () => setState(() => _turning = null));
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(page, duration: _turn, curve: Curves.easeOut);
    }
  }

  /// „Fertig“ and the back key; „Überspringen“ ends at any time.
  void _endUnlessTurning() {
    if (_turning == null) _end();
  }

  /// Only once: a second tap must not close the page below.
  void _end() {
    if (_ended) return;
    _ended = true;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(LogbookScreen.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fromSettings = context.canPop();
    final pages = _pages(
      l10n,
      // Same condition as the tile of the import (ui-spec §5.5).
      health:
          defaultTargetPlatform == TargetPlatform.iOS &&
          switch (ref.watch(healthAvailabilityProvider).value) {
            HealthAvailability.available ||
            HealthAvailability.needsNewerIos => true,
            HealthAvailability.unavailable || null => false,
          },
    );
    final first = _page == 0;
    final last = _page == pages.length - 1;

    return PopScope(
      canPop: first && fromSettings && _turning == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        first ? _endUnlessTurning() : _show(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BodyWithBottomAction(
            content: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        if (!first)
                          IconButton(
                            tooltip: l10n.tourBack,
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => _show(_page - 1),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: last
                              ? const SizedBox.shrink()
                              : Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _end,
                                    child: Text(
                                      fromSettings
                                          ? l10n.tourClose
                                          : l10n.tourSkip,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [for (final page in pages) _PageView(page)],
                  ),
                ),
              ],
            ),
            action: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  liveRegion: true,
                  label: l10n.tourPageSpoken(_page + 1, pages.length),
                  excludeSemantics: true,
                  child: Text(
                    l10n.tourPage(_page + 1, pages.length),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: last ? _endUnlessTurning : () => _show(_page + 1),
                  child: Text(last ? l10n.tourDone : l10n.tourNext),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Point = ({IconData icon, String title, String text});

typedef _Page = ({
  IconData icon,
  String title,
  String? intro,
  List<_Point> points,
  String? note,
});

List<_Page> _pages(AppLocalizations l10n, {required bool health}) => [
  (
    icon: Icons.add_circle_outline,
    title: l10n.tourAddTitle,
    intro: null,
    points: [
      (
        icon: Icons.watch_outlined,
        title: l10n.tourAddComputer,
        text: l10n.tourAddComputerText,
      ),
      if (health)
        (
          icon: Icons.favorite_outline,
          title: l10n.tourAddHealth,
          text: l10n.tourAddHealthText,
        ),
      (
        icon: Icons.description_outlined,
        title: l10n.tourAddFit,
        text: l10n.tourAddFitText,
      ),
      (
        icon: Icons.edit_outlined,
        title: l10n.tourAddManual,
        text: l10n.tourAddManualText,
      ),
    ],
    note: null,
  ),
  (
    icon: Icons.menu_book_outlined,
    title: l10n.tourLogbookTitle,
    intro: null,
    points: [
      (
        icon: Icons.list,
        title: l10n.tourLogbookList,
        text: l10n.tourLogbookListText,
      ),
      (
        icon: Icons.search,
        title: l10n.tourLogbookSearch,
        text: l10n.tourLogbookSearchText,
      ),
      (
        icon: Icons.bar_chart,
        title: l10n.tourLogbookStats,
        text: l10n.tourLogbookStatsText,
      ),
    ],
    note: null,
  ),
  (
    icon: Icons.show_chart,
    title: l10n.tourProfileTitle,
    intro: l10n.tourProfileIntro,
    points: [
      (
        icon: Icons.touch_app_outlined,
        title: l10n.tourProfileValues,
        text: l10n.tourProfileValuesText,
      ),
      (
        icon: Icons.layers_outlined,
        title: l10n.tourProfileLayers,
        text: l10n.tourProfileLayersText,
      ),
      (
        icon: Icons.open_in_full,
        title: l10n.tourProfileFullscreen,
        text: l10n.tourProfileFullscreenText,
      ),
    ],
    note: l10n.tourProfileNote,
  ),
  (
    icon: Icons.share_outlined,
    title: l10n.tourShareTitle,
    intro: null,
    points: [
      (
        icon: Icons.image_outlined,
        title: l10n.tourShareImage,
        text: l10n.tourShareImageText,
      ),
      (
        icon: Icons.photo_outlined,
        title: l10n.tourSharePhoto,
        text: l10n.tourSharePhotoText,
      ),
      (
        icon: Icons.send_outlined,
        title: l10n.tourShareSend,
        text: l10n.tourShareSendText,
      ),
    ],
    note: null,
  ),
  (
    icon: Icons.backpack_outlined,
    title: l10n.tourGearTitle,
    intro: null,
    points: [
      (icon: Icons.add, title: l10n.tourGearAdd, text: l10n.tourGearAddText),
      (
        icon: Icons.check_circle_outline,
        title: l10n.tourGearDefault,
        text: l10n.tourGearDefaultText,
      ),
      (
        icon: Icons.fitness_center,
        title: l10n.tourGearWeight,
        text: l10n.tourGearWeightText,
      ),
      (
        icon: Icons.people_outline,
        title: l10n.tourGearPartners,
        text: l10n.tourGearPartnersText,
      ),
      (
        icon: Icons.badge_outlined,
        title: l10n.tourGearCerts,
        text: l10n.tourGearCertsText,
      ),
    ],
    note: null,
  ),
  (
    icon: Icons.help_outline,
    title: l10n.tourSafeTitle,
    intro: null,
    points: [
      (
        icon: Icons.save_alt,
        title: l10n.tourSafeBackup,
        text: l10n.tourSafeBackupText,
      ),
      (
        icon: Icons.restore,
        title: l10n.tourSafeRestore,
        text: l10n.tourSafeRestoreText,
      ),
      (
        icon: Icons.file_download_outlined,
        title: l10n.tourSafeExport,
        text: l10n.tourSafeExportText,
      ),
      (
        icon: Icons.lightbulb_outline,
        title: l10n.tourSafeHelp,
        text: l10n.tourSafeHelpText,
      ),
    ],
    note: null,
  ),
];

class _PageView extends StatelessWidget {
  const _PageView(this.page);

  final _Page page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 112,
                decoration: BoxDecoration(
                  color: colors.surfaceTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  page.icon,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                container: true,
                header: true,
                child: Text(page.title, style: theme.textTheme.headlineSmall),
              ),
              if (page.intro case final intro?) ...[
                const SizedBox(height: 8),
                Semantics(
                  container: true,
                  child: Text(intro, style: theme.textTheme.bodyLarge),
                ),
              ],
              for (final point in page.points) ...[
                const SizedBox(height: 16),
                // Read as one element (ui-spec §7).
                MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(point.icon, color: theme.colorScheme.primary),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              point.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(point.text, style: theme.textTheme.bodyLarge),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (page.note case final note?) ...[
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  child: Text(
                    note,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
