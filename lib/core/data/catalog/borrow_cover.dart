import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/same_book.dart';

extension BorrowCover on BookCatalog {
  static const _thai = 'th';
  static const _thaiZero = 0x0E50;
  static final _thaiDigit = RegExp('[๐-๙]');
  static final _lastVolume = RegExp(r'\(\s*เล่มจบ\s*\)');
  static final _volumeNumber = RegExp(
    r'(?:เล่ม(?:ที่)?|(?<![a-z])vol(?:ume|\.)?)\s*0*(\d+)|(?<!\d)0*(\d+)\s*$',
    caseSensitive: false,
  );

  Future<String?> borrowCover(CatalogBook book) async {
    if (book.coverUrl != null || book.language != _thai) return null;
    final List<CatalogBook> editions;
    try {
      editions = await search(book.title);
    } on CatalogException {
      return null;
    }
    final wanted = _titleAndVolume(book);
    return editions
        .where((e) => e.language == _thai && _titleAndVolume(e) == wanted)
        .map((e) => e.coverUrl)
        .nonNulls
        .firstOrNull;
  }

  static (String, String?) _titleAndVolume(CatalogBook book) {
    final text = '${book.title} ${book.subtitle ?? ''}'
        .replaceAllMapped(
          _thaiDigit,
          (digit) => '${digit[0]!.codeUnitAt(0) - _thaiZero}',
        )
        .replaceAll(_lastVolume, '');
    final number = _volumeNumber.firstMatch(text);
    if (number == null) return (SameBook.normalize(text), null);
    return (
      SameBook.normalize(text.replaceRange(number.start, number.end, ' ')),
      number[1] ?? number[2],
    );
  }
}
