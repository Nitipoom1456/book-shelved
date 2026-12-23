import 'dart:io';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_photos.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/spine_photo.dart';

final bool _goldensOnlyOnLinux = !Platform.isLinux;
const _spineKey = Key('golden-spine');
const _finishWidth = 756.0;

Book _book(
  String id, {
  String title = 'Dune',
  List<String> authors = const ['Frank Herbert'],
  int? pageCount,
  int? spineColor,
  BookStatus status = BookStatus.dong,
  BookDimensions dimensions = BookDimensions.none,
  SizeClass? sizeClass,
  String? spinePhoto,
}) => Book(
  id: id,
  title: title,
  authors: authors,
  status: status,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  pageCount: pageCount,
  spineColor: spineColor,
  dimensions: dimensions,
  sizeClass: sizeClass,
  spinePhoto: spinePhoto,
);

final Map<String, Book> _cases = {
  'thin': _book('thin', pageCount: 120, spineColor: 0xFFC0623E),
  'thick': _book('thick', pageCount: 560, spineColor: 0xFF3F4A6B),
  'no_cover': _book('no-cover', pageCount: 320),
  'unknown_pages': _book('unknown-pages', spineColor: 0xFF8E5A7A),
  'one_page': _book('one-page', pageCount: 1, spineColor: 0xFFD6A93F),
  'huge': _book('huge', pageCount: 4800, spineColor: 0xFF4E6E58),
  'white_cover': _book('white-cover', pageCount: 260, spineColor: 0xFFFBF8F3),
  'pocket': _book(
    'pocket',
    pageCount: 200,
    spineColor: 0xFFC0623E,
    sizeClass: SizeClass.pocket,
  ),
  'b5': _book(
    'b5',
    pageCount: 200,
    spineColor: 0xFFC0623E,
    sizeClass: SizeClass.b5,
  ),
  'measured': _book(
    'measured',
    spineColor: 0xFF3F4A6B,
    dimensions: const BookDimensions(heightMm: 240, thicknessMm: 54),
  ),
  'photo': _book('photo', pageCount: 320, spinePhoto: 'spine.png'),
  'long_thai_title': _book(
    'long-thai-title',
    title:
        'ฆาตกรรมกลางกรุง ฉบับพิมพ์ครั้งที่สอง '
        'พร้อมบทส่งท้ายที่ยาวมากจนต้องตัดบรรทัด',
    authors: const ['วินทร์ เลียววาริณ'],
    pageCount: 448,
    spineColor: 0xFF7FB39A,
  ),
};

final Map<String, ({Book book, double age})> _aged = {
  'photo_aged': (
    book: _book('photo-aged', pageCount: 320, spinePhoto: 'spine.png'),
    age: 1,
  ),
  'aged_mid': (
    book: _book('aged-mid', pageCount: 320, spineColor: 0xFF3F4A6B),
    age: 0.5,
  ),
  'aged_full': (
    book: _book('aged-full', pageCount: 320, spineColor: 0xFF3F4A6B),
    age: 1,
  ),
  'aged_full_red': (
    book: _book('aged-full-red', pageCount: 180, spineColor: 0xFFC0623E),
    age: 1,
  ),
  'aged_full_white_cover': (
    book: _book('aged-full-white', pageCount: 260, spineColor: 0xFFFBF8F3),
    age: 1,
  ),
};

final Map<String, ({Book book, double age})> _ghosts = {
  'ghost': (
    book: _book(
      'ghost',
      pageCount: 320,
      spineColor: 0xFF3F4A6B,
      status: BookStatus.wish,
    ),
    age: 0,
  ),
  'ghost_thin_red': (
    book: _book(
      'ghost-thin-red',
      pageCount: 120,
      spineColor: 0xFFC0623E,
      status: BookStatus.wish,
    ),
    age: 0,
  ),
  'ghost_white_cover': (
    book: _book(
      'ghost-white',
      pageCount: 260,
      spineColor: 0xFFFBF8F3,
      status: BookStatus.wish,
    ),
    age: 0,
  ),
  'ghost_never_ages': (
    book: _book(
      'ghost-never-ages',
      pageCount: 320,
      spineColor: 0xFF3F4A6B,
      status: BookStatus.wish,
    ),
    age: 1,
  ),
};

final Map<String, ({Book book, double age})> _allCases = {
  for (final MapEntry(:key, :value) in _cases.entries)
    key: (book: value, age: 0.0),
  ..._aged,
  ..._ghosts,
};

final Map<String, ({Book book, double age, SpineFinish finish})> _finished = {
  for (final finish in SpineFinish.values)
    if (finish != SpineFinish.plain)
      for (final (suffix, age) in [('', 0.0), ('_aged', 1.0)])
        '${finish.name}$suffix': (
          book: _book('finish', pageCount: 320, spineColor: 0xFF3F4A6B),
          age: age,
          finish: finish,
        ),
};

final Map<String, ThemeData> _themes = {
  'light': AppTheme.light(),
  'dark': AppTheme.dark(),
};

void main() {
  for (final MapEntry(key: themeName, value: theme) in _themes.entries) {
    group(themeName, () {
      for (final (caseName, book, age, finish) in [
        for (final MapEntry(:key, :value) in _allCases.entries)
          (key, value.book, value.age, SpineFinish.plain),
        for (final MapEntry(:key, :value) in _finished.entries)
          (key, value.book, value.age, value.finish),
      ]) {
        testWidgets(caseName, skip: _goldensOnlyOnLinux, (tester) async {
          final photos = SpinePhotos((_) async => titledSpine());
          final spine = Builder(
            builder: (context) => ColoredBox(
              color: AppColors.of(context).bgCanvas,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SpinePhotoScope(
                  photos: photos,
                  child: BookSpine(book: book, age: age, finish: finish),
                ),
              ),
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: Center(
                child: RepaintBoundary(
                  key: _spineKey,
                  child: finish == SpineFinish.plain
                      ? spine
                      : SizedBox(
                          width: _finishWidth,
                          child: FittedBox(child: spine),
                        ),
                ),
              ),
            ),
          );

          await tester.pump();
          await tester.pump();

          await expectLater(
            find.byKey(_spineKey),
            matchesGoldenFile('goldens/book_spine_${caseName}_$themeName.png'),
          );
        });
      }
    });
  }
}
