import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/feedback/feedback_mail.dart';

import '../features/import/dive_computer_screen.dart';
import '../features/import/fit_import_screen.dart';
import '../features/import/health_import_screen.dart';
import '../features/import/import_screen.dart';
import '../features/logbook/dive_detail_screen.dart';
import '../features/logbook/logbook_screen.dart';
import '../features/logbook/manual_dive_screen.dart';
import '../features/logbook/profile_fullscreen_screen.dart';
import '../features/logbook/share_dive_screen.dart';
import '../features/logbook/statistics_screen.dart';
import '../features/onboarding/tour_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/certification_edit_screen.dart';
import '../features/settings/diagnostics_screen.dart';
import '../features/settings/equipment_edit_screen.dart';
import '../features/settings/partner_edit_screen.dart';
import '../features/settings/feedback_screen.dart';
import '../features/settings/settings_screen.dart';
import 'home_shell.dart';
import 'providers.dart';
import 'sheet_page.dart';

// Top-level navigation from ui-spec §2: Logbuch, Statistik, Profil (T80).
// Importing and settings are pages below the logbook and the profile.
// Without an active diver everything leads to the welcome (§5.1).

/// Routes above the tab shell, without the tab bar.
final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final diverChanged = ValueNotifier(0);
  ref.listen(activeDiverProvider, (_, _) => diverChanged.value++);
  ref.onDispose(diverChanged.dispose);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: LogbookScreen.path,
    refreshListenable: diverChanged,
    redirect: (context, state) {
      final diver = ref.read(activeDiverProvider);
      if (!diver.hasValue) return null;
      final welcome = state.matchedLocation == WelcomeScreen.path;
      if (diver.value == null) return welcome ? null : WelcomeScreen.path;
      // Just created there, so the tour follows (§5.17, T69).
      return welcome ? TourScreen.path : null;
    },
    routes: [
      GoRoute(
        path: WelcomeScreen.path,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: TourScreen.path,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TourScreen(),
      ),
      // Above the tab shell, reachable from settings and error states.
      GoRoute(
        path: DiagnosticsScreen.path,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DiagnosticsScreen(),
      ),
      GoRoute(
        path: FeedbackScreen.bugPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const FeedbackScreen(kind: FeedbackKind.bug),
      ),
      GoRoute(
        path: FeedbackScreen.ideaPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const FeedbackScreen(kind: FeedbackKind.idea),
      ),
      GoRoute(
        path: EquipmentEditScreen.newPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const EquipmentEditScreen(),
      ),
      GoRoute(
        path: '/settings/equipment/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            EquipmentEditScreen(equipmentId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/settings/partner/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            PartnerEditScreen(partnerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: CertificationEditScreen.newPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CertificationEditScreen(),
      ),
      GoRoute(
        path: '/settings/certification/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => CertificationEditScreen(
          certificationId: state.pathParameters['id'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: LogbookScreen.path,
                builder: (context, state) => const LogbookScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const ManualDiveScreen(),
                  ),
                  // A sheet over the logbook. The flows lie above it without the
                  // tab bar, so nothing can leave a running transfer; going
                  // back from them leads to the choice of the source.
                  GoRoute(
                    path: 'import',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) => SheetPage(
                      key: state.pageKey,
                      child: const ImportScreen(),
                    ),
                    routes: [
                      GoRoute(
                        path: 'divecomputer',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const DiveComputerScreen(),
                      ),
                      GoRoute(
                        path: 'fit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const FitImportScreen(),
                      ),
                      GoRoute(
                        path: 'health',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const HealthImportScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'dive/:id',
                    builder: (context, state) =>
                        DiveDetailScreen(diveId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'profile',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => ProfileFullscreenScreen(
                          diveId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'share',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => ShareDiveScreen(
                          diveId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => ManualDiveScreen(
                          diveId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: StatisticsScreen.path,
                builder: (context, state) => const StatisticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ProfileScreen.path,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
