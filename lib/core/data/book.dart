import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:equatable/equatable.dart';

enum BookStatus {
  wish,
  dong,
  reading,
  finished,
  dnf;

  bool canTransitionTo(BookStatus next) => switch ((this, next)) {
    (wish, dong) => true,
    (dong, reading) => true,
    (reading, finished || dnf || dong) => true,
    (dnf, dong || reading) => true,
    _ => false,
  };
}

class BookRead extends Equatable {
  const new({required this.finishedAt, this.startedAt, this.returnedAt});

  final DateTime? startedAt;
  final DateTime finishedAt;
  final DateTime? returnedAt;

  @override
  List<Object?> get props => [startedAt, finishedAt, returnedAt];
}

class Book extends Equatable {
  const new({
    required this.id,
    required this.title,
    required this.authors,
    required this.status,
    required this.pileId,
    required this.addedAt,
    this.pageCount,
    this.coverUrl,
    this.coverPath,
    this.isbn,
    this.googleBooksId,
    this.pricePaid,
    this.purchasedAt,
    this.startedAt,
    this.finishedAt,
    this.rating,
    this.notes,
    this.spineColor,
    this.sortOrder,
    this.pastReads = const [],
    this.categories = const [],
    this.dimensions = BookDimensions.none,
    this.sizeClass,
    this.spinePhoto,
    this.spineFinish,
  });

  final String id;
  final String title;
  final List<String> authors;
  final BookStatus status;
  final String pileId;
  final DateTime addedAt;
  final int? pageCount;
  final String? coverUrl;
  final String? coverPath;
  final String? isbn;
  final String? googleBooksId;
  final double? pricePaid;
  final DateTime? purchasedAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int? rating;
  final String? notes;
  final int? spineColor;
  final int? sortOrder;
  final List<BookRead> pastReads;
  final List<String> categories;
  final BookDimensions dimensions;
  final SizeClass? sizeClass;
  final String? spinePhoto;
  final SpineFinish? spineFinish;

  BookSize get size => BookSize.of(
    dimensions: dimensions,
    chosen: sizeClass,
    pageCount: pageCount,
  );

  DateTime get dongSince =>
      pastReads.lastOrNull?.returnedAt ?? purchasedAt ?? addedAt;

  DateTime get _enteredAt => pastReads.lastOrNull?.returnedAt ?? addedAt;

  List<BookRead> get finishes => [
    ...pastReads,
    if (finishedAt case final finishedAt? when status == BookStatus.finished)
      BookRead(startedAt: startedAt, finishedAt: finishedAt),
  ];

  int get timesRead => finishes.length;

  int daysInPile(DateTime now) {
    final until = switch (status) {
      BookStatus.dong => now,
      _ => startedAt ?? finishedAt ?? now,
    };
    final days = _calendarDay(until).difference(_calendarDay(dongSince)).inDays;
    return days < 0 ? 0 : days;
  }

  static DateTime _calendarDay(DateTime moment) {
    final local = moment.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  static int byCustomOrderTopFirst(Book a, Book b) {
    final bySortOrder = switch ((a.sortOrder, b.sortOrder)) {
      (null, null) => 0,
      (null, _) => -1,
      (_, null) => 1,
      (final x?, final y?) => y.compareTo(x),
    };
    if (bySortOrder != 0) return bySortOrder;
    return byDongAgeNewestFirst(a, b);
  }

  static int byArrival(Book a, Book b) {
    final byAdded = a.addedAt.compareTo(b.addedAt);
    if (byAdded != 0) return byAdded;
    return a.id.compareTo(b.id);
  }

  static int byDongAgeNewestFirst(Book a, Book b) {
    final byDay = _calendarDay(b.dongSince)
        .compareTo(_calendarDay(a.dongSince));
    if (byDay != 0) return byDay;
    final byEntry = b._enteredAt.compareTo(a._enteredAt);
    if (byEntry != 0) return byEntry;
    return a.id.compareTo(b.id);
  }

  @override
  List<Object?> get props => [
    id,
    title,
    authors,
    status,
    pileId,
    addedAt,
    pageCount,
    coverUrl,
    coverPath,
    isbn,
    googleBooksId,
    pricePaid,
    purchasedAt,
    startedAt,
    finishedAt,
    rating,
    notes,
    spineColor,
    sortOrder,
    pastReads,
    categories,
    dimensions,
    sizeClass,
    spinePhoto,
    spineFinish,
  ];
}

class NewBook extends Equatable {
  const new({
    required this.title,
    this.authors = const [],
    this.pileId,
    this.pageCount,
    this.coverUrl,
    this.coverPath,
    this.isbn,
    this.googleBooksId,
    this.pricePaid,
    this.purchasedAt,
    this.spineColor,
    this.categories = const [],
    this.dimensions = BookDimensions.none,
    this.sizeClass,
    this.spinePhoto,
  });

  final String title;
  final List<String> authors;
  final String? pileId;
  final int? pageCount;
  final String? coverUrl;
  final String? coverPath;
  final String? isbn;
  final String? googleBooksId;
  final double? pricePaid;
  final DateTime? purchasedAt;
  final int? spineColor;
  final List<String> categories;
  final BookDimensions dimensions;
  final SizeClass? sizeClass;
  final String? spinePhoto;

  @override
  List<Object?> get props => [
    title,
    authors,
    pileId,
    pageCount,
    coverUrl,
    coverPath,
    isbn,
    googleBooksId,
    pricePaid,
    purchasedAt,
    spineColor,
    categories,
    dimensions,
    sizeClass,
    spinePhoto,
  ];
}

const minRating = 1;
const maxRating = 5;
