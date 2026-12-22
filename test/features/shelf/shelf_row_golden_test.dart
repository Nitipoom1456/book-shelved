import 'dart:io';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/shelf/shelf_cubit.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

final bool _goldensOnlyOnLinux = !Platform.isLinux;

const _width = 393.0;

Book _book(
  String id, {
  required int pages,
  BookStatus status = BookStatus.finished,
  int year = 2026,
}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime(2024),
  finishedAt: DateTime(year, 6),
  pageCount: pages,
);

final List<ShelfRow> _rows = ShelfRow.group([
  for (final (i, pages) in [180, 420, 260, 610, 330].indexed)
    _book('a$i', pages: pages, year: 2025),
  _book('a9', pages: 380, status: BookStatus.dnf, year: 2025),
  for (final (i, pages) in [240, 520, 300].indexed) _book('b$i', pages: pages),
  _book('b9', pages: 290, status: BookStatus.dnf),
  _book('c0', pages: 450, status: BookStatus.dnf, year: 2024),
  for (var i = 0; i < 24; i++)
    _book('d$i', pages: 300 + (i * 37) % 400, year: 2023),
]);

void main() {
  Future<void> pumpRows(WidgetTester tester, ThemeData theme) async {
    tester.view
      ..physicalSize = const Size(_width, 900) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: AppDependencies().providers,
        child: MaterialApp(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('rows'),
              child: Column(
                children: [
                  for (final row in _rows) ...[
                    const SizedBox(height: 24),
                    ShelfRowView(row: row),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shelf rows, light', skip: _goldensOnlyOnLinux, (tester) async {
    await pumpRows(tester, AppTheme.light());

    await expectLater(
      find.byKey(const ValueKey('rows')),
      matchesGoldenFile('goldens/shelf_rows_light.png'),
    );
  });

  testWidgets('shelf rows, dark', skip: _goldensOnlyOnLinux, (tester) async {
    await pumpRows(tester, AppTheme.dark());

    await expectLater(
      find.byKey(const ValueKey('rows')),
      matchesGoldenFile('goldens/shelf_rows_dark.png'),
    );
  });
}
