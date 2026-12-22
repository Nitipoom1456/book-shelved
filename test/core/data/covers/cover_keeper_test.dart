import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/covers/cover_keeper.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_dependencies.dart';
import '../../../helpers/fake_explore_repository.dart';

class _RecordingCovers extends FakeCoverCache {
  final synced = <Set<String>>[];

  @override
  Future<void> keepOnly(Set<String> urls) async => synced.add(urls);
}

void main() {
  testWidgets(
    'keeps the covers of the library and of saved cards, until it is gone',
    (tester) async {
      final books = MockBookRepository();
      final urls = StreamController<Set<String>>();
      when(books.watchCoverUrls).thenAnswer((_) => urls.stream);
      final explore = FakeExploreRepository();
      final covers = _RecordingCovers();

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<BookRepository>.value(value: books),
            RepositoryProvider<ExploreRepository>.value(value: explore),
            RepositoryProvider<CoverCache>.value(value: covers),
          ],
          child: const CoverKeeper(child: SizedBox()),
        ),
      );
      urls.add({'https://covers.example/a.jpg'});
      await tester.pump();
      await explore.saveCards(const [
        CatalogBook(title: 'Card', coverUrl: 'https://covers.example/b.jpg'),
      ]);
      await tester.pump();

      expect(covers.synced.last, {
        'https://covers.example/a.jpg',
        'https://covers.example/b.jpg',
      });

      await tester.pumpWidget(const SizedBox());
      expect(urls.hasListener, isFalse);
    },
  );
}
