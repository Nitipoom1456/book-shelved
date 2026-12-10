import 'package:book_shelved/core/data/book.dart';

typedef DemoEntry = ({NewBook book, BookStatus status});

String _cover(String isbn) =>
    'https://covers.openlibrary.org/b/isbn/$isbn-L.jpg';

DemoEntry _english(
  String title,
  String author,
  String isbn,
  int? pages, {
  BookStatus status = BookStatus.dong,
  double? price,
  DateTime? purchasedAt,
}) => (
  book: NewBook(
    title: title,
    authors: [author],
    isbn: isbn,
    pageCount: pages,
    coverUrl: _cover(isbn),
    pricePaid: price,
    purchasedAt: purchasedAt,
  ),
  status: status,
);

DemoEntry _thai(
  String title,
  String author,
  int? pages,
  int spineColor, {
  BookStatus status = BookStatus.dong,
  double? price,
  DateTime? purchasedAt,
}) => (
  book: NewBook(
    title: title,
    authors: [author],
    pageCount: pages,
    spineColor: spineColor,
    pricePaid: price,
    purchasedAt: purchasedAt,
  ),
  status: status,
);

final demoLibrary = <DemoEntry>[
  _english(
    'Thinking, Fast and Slow',
    'Daniel Kahneman',
    '9780374533557',
    499,
    status: BookStatus.dnf,
  ),
  _thai(
    'สี่แผ่นดิน',
    'ม.ร.ว.คึกฤทธิ์ ปราโมช',
    1140,
    0xFF7A2E2A,
    price: 650,
    purchasedAt: DateTime.utc(2021, 4, 10),
  ),
  _english(
    'Atomic Habits',
    'James Clear',
    '9780735211292',
    320,
    status: BookStatus.finished,
    price: 495,
    purchasedAt: DateTime.utc(2025, 1, 12),
  ),
  _english(
    'Dune',
    'Frank Herbert',
    '9780441172719',
    535,
    purchasedAt: DateTime.utc(2023, 2, 14),
  ),
  _thai(
    'ข้างหลังภาพ',
    'ศรีบูรพา',
    168,
    0xFFC9A66B,
    price: 180,
    purchasedAt: DateTime.utc(2022, 9, 3),
  ),
  _english(
    'The Midnight Library',
    'Matt Haig',
    '9780525559474',
    288,
    status: BookStatus.finished,
  ),
  _english(
    'Clean Code',
    'Robert C. Martin',
    '9780132350884',
    431,
    purchasedAt: DateTime.utc(2022, 1, 20),
  ),
  _thai(
    'เจ้าชายน้อย',
    'อองตวน เดอ แซงเตกซูเปรี',
    112,
    0xFF3E6E8E,
    status: BookStatus.finished,
    price: 145,
  ),
  _english(
    'Designing Data-Intensive Applications',
    'Martin Kleppmann',
    '9781449373320',
    624,
    price: 1890,
    purchasedAt: DateTime.utc(2025, 3, 2),
  ),
  _thai(
    'คำพิพากษา',
    'ชาติ กอบจิตติ',
    272,
    0xFF2F3B2C,
    purchasedAt: DateTime.utc(2024, 6, 15),
  ),
  _english(
    'Norwegian Wood',
    'Haruki Murakami',
    '9780375704024',
    296,
    purchasedAt: DateTime.utc(2024, 11, 2),
  ),
  _english(
    'The Three-Body Problem',
    'Liu Cixin',
    '9780765382030',
    416,
    purchasedAt: DateTime.utc(2025, 7, 19),
  ),
  _thai(
    'ลูกอีสาน',
    'คำพูน บุญทวี',
    320,
    0xFFB5652B,
    price: 220,
    purchasedAt: DateTime.utc(2023, 10, 8),
  ),
  _english(
    'Sapiens',
    'Yuval Noah Harari',
    '9780062316097',
    443,
    purchasedAt: DateTime.utc(2024, 2, 25),
  ),
  _english('The Road', 'Cormac McCarthy', '9780307387899', 287),
  _english(
    'The Pragmatic Programmer',
    'David Thomas',
    '9780135957059',
    352,
    purchasedAt: DateTime.utc(2025, 9),
  ),
  _thai(
    'ปีศาจ',
    'เสนีย์ เสาวพงศ์',
    456,
    0xFF4A1F3D,
    purchasedAt: DateTime.utc(2021, 12, 24),
  ),
  _english(
    'Klara and the Sun',
    'Kazuo Ishiguro',
    '9780593318171',
    304,
    purchasedAt: DateTime.utc(2026, 5, 5),
  ),
  _english(
    'A Little Life',
    'Hanya Yanagihara',
    '9780804172707',
    816,
    purchasedAt: DateTime.utc(2023, 6, 30),
  ),
  _thai('เวลาในขวดแก้ว', 'ประภัสสร เสวิกุล', null, 0xFF8FA3A6),
  _english(
    'Deep Work',
    'Cal Newport',
    '9781455586691',
    295,
    price: 420,
    purchasedAt: DateTime.utc(2026, 2, 14),
  ),
  _english(
    'Piranesi',
    'Susanna Clarke',
    '9781635575637',
    272,
    purchasedAt: DateTime.utc(2026, 10),
  ),
  _english(
    'Tomorrow, and Tomorrow, and Tomorrow',
    'Gabrielle Zevin',
    '9780593321201',
    401,
    price: 560,
    purchasedAt: DateTime.utc(2025, 11, 28),
  ),
  _thai(
    'ความสุขของกะทิ',
    'งามพรรณ เวชชาชีวะ',
    120,
    0xFFE0B341,
    status: BookStatus.reading,
  ),
  _english(
    'Project Hail Mary',
    'Andy Weir',
    '9780593135204',
    496,
    status: BookStatus.reading,
    price: 590,
    purchasedAt: DateTime.utc(2025, 12),
  ),
];
