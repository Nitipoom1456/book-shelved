import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/covers/cover_image.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_dependencies.dart';

void main() {
  testWidgets('the hero cover uses the image precached at the detail size', (
    tester,
  ) async {
    final book = Book(
      id: 'b',
      title: 'Piranesi',
      authors: const ['Susanna Clarke'],
      status: BookStatus.dong,
      pileId: Pile.defaultId,
      addedAt: DateTime.utc(2026, 12, 16),
      coverUrl: 'https://covers.example/piranesi.jpg',
    );
    await tester.pumpWidget(
      RepositoryProvider<CoverCache>.value(
        value: FakeCoverCache(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: BookCover(book: book, width: AppSizes.coverDetail),
        ),
      ),
    );

    final context = tester.element(find.byType(BookCover));
    final precached = coverImage(
      context,
      width: AppSizes.coverDetail,
      coverUrl: book.coverUrl,
    );
    expect(tester.widget<Image>(find.byType(Image)).image, precached);
  });
}
