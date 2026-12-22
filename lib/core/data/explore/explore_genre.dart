import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/same_book.dart';

enum ExploreGenre {
  fiction('Fiction', thaiWord: 'รางวัล'),
  fantasy(
    'Fantasy',
    thaiWord: 'แฟนตาซี',
    thaiShelf: 'Fiction',
    thaiSigns: ['แฟนตาซี', 'เวทมนตร์', 'พ่อมด', 'แม่มด'],
  ),
  mystery(
    'Detective and mystery stories',
    thaiWord: 'สืบสวน',
    thaiShelf: 'Fiction',
    thaiSigns: ['สืบสวน', 'นักสืบ', 'ฆาตกร', 'ไขคดี'],
  ),
  scienceFiction(
    'Science fiction',
    thaiWord: 'ไซไฟ',
    thaiShelf: 'Fiction',
    thaiSigns: ['ไซไฟ', 'นิยายวิทยาศาสตร์', 'อวกาศ', 'มนุษย์ต่างดาว'],
  ),
  history('History', thaiWord: 'ไทย'),
  psychology('Psychology', thaiWord: 'ใจ'),
  selfHelp('Self-Help', thaiWord: 'เปลี่ยน'),
  business('Business & Economics', thaiWord: 'การตลาด'),
  comics('Comics & Graphic Novels', thaiWord: 'มังงะ'),
  travel('Travel', thaiWord: 'เที่ยว'),
  food('Cooking', thaiWord: 'เมนู'),
  poetry('Poetry', thaiWord: 'บทกวี');

  new(
    this.subject, {
    required this.thaiWord,
    String? thaiShelf,
    this.thaiSigns = const [],
  }) : thaiShelf = thaiShelf ?? subject;

  final String subject;
  final String thaiWord;
  final String thaiShelf;
  final List<String> thaiSigns;

  static final Map<String, ExploreGenre> _bySubject = {
    for (final genre in values) SameBook.normalize(genre.subject): genre,
  };

  static ExploreGenre? ofSubject(String subject) =>
      _bySubject[SameBook.normalize(subject)];

  bool fitsThai(CatalogBook book) {
    final text = '${book.title} ${book.description ?? ''}';
    return thaiSigns.isEmpty || thaiSigns.any(text.contains);
  }
}
