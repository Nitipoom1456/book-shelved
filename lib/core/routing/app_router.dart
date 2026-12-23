import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/gallery/dev_gallery_page.dart';
import 'package:book_shelved/core/design_system/platform/over_page.dart';
import 'package:book_shelved/core/routing/sheet_page.dart';
import 'package:book_shelved/features/account/move_in_gate.dart';
import 'package:book_shelved/features/account/sign_in_sheet.dart';
import 'package:book_shelved/features/add_book/add_book_page.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/explore/explore_page.dart';
import 'package:book_shelved/features/explore/explore_visit.dart';
import 'package:book_shelved/features/monthly_summary/monthly_reminders.dart';
import 'package:book_shelved/features/monthly_summary/monthly_summary_sheet.dart';
import 'package:book_shelved/features/notifications/notification_gate.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/piles/piles_page.dart';
import 'package:book_shelved/features/reading_goal/goal_sheet.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:book_shelved/features/spine_photo/spine_capture_page.dart';
import 'package:book_shelved/features/theme_editor/theme_editor_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_archive_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_page.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const NotificationGate(child: MoveInGate(child: PilePage())),
        routes: [
          GoRoute(
            path: 'book/:id',
            pageBuilder: (context, state) => OverPage<void>(
              key: state.pageKey,
              name: state.name,
              child: BookDetailPage(
                bookId: state.pathParameters['id']!,
                initial: switch (state.extra) {
                  final Book book => book,
                  _ => null,
                },
              ),
            ),
          ),
          GoRoute(
            path: 'piles',
            builder: (context, state) => const PilesPage(),
          ),
          GoRoute(
            path: 'explore',
            builder: (context, state) => ExplorePage(
              visit: switch (state.extra) {
                final ExploreVisit visit => visit,
                _ => null,
              },
            ),
          ),
          GoRoute(
            path: 'spine',
            builder: (context, state) => const SpineCapturePage(),
          ),
          GoRoute(
            path: 'paywall',
            builder: (context, state) => const PaywallPage(),
          ),
          GoRoute(
            path: 'sign-in',
            pageBuilder: (context, state) => SheetPage<bool>(
              key: state.pageKey,
              name: state.name,
              child: const SignInSheet(),
            ),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const SettingsPage(),
          ),
          GoRoute(
            path: 'theme',
            builder: (context, state) => const ThemeEditorPage(),
          ),
          GoRoute(
            path: 'goal',
            pageBuilder: (context, state) => SheetPage<void>(
              key: state.pageKey,
              name: state.name,
              child: const GoalSheet(),
            ),
          ),
          GoRoute(
            path: 'month/:month',
            pageBuilder: (context, state) => SheetPage<void>(
              key: state.pageKey,
              name: state.name,
              child: MonthlySummarySheet(
                month: MonthlyReminders.parse(state.pathParameters['month']!),
              ),
            ),
          ),
          GoRoute(
            path: 'wrapped',
            builder: (context, state) => const WrappedArchivePage(),
            routes: [
              GoRoute(
                path: ':year',
                builder: (context, state) =>
                    switch (int.tryParse(state.pathParameters['year']!)) {
                      final year? => WrappedPage(year: year),
                      null => const WrappedArchivePage(),
                    },
              ),
            ],
          ),
          GoRoute(
            path: 'add',
            pageBuilder: (context, state) => SheetPage<void>(
              key: state.pageKey,
              name: state.name,
              child: switch (state.extra) {
                final String pileId => AddBookPage(pileId: pileId),
                _ => const AddBookPage(),
              },
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/dev/gallery',
        builder: (context, state) => const DevGalleryPage(),
      ),
    ],
  );
}
