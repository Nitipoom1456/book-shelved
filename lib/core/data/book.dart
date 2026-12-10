import 'package:equatable/equatable.dart';

enum BookStatus {
  dong,
  reading,
  finished,
  dnf;

  bool canTransitionTo(BookStatus next) => switch ((this, next)) {
    (dong, reading) => true,
    (reading, finished || dnf || dong) => true,
    _ => false,
  };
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

  DateTime get dongSince => purchasedAt ?? addedAt;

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

  static int byDongAgeNewestFirst(Book a, Book b) {
    final bySince = b.dongSince.compareTo(a.dongSince);
    if (bySince != 0) return bySince;
    final byAdded = b.addedAt.compareTo(a.addedAt);
    if (byAdded != 0) return byAdded;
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
  ];
}

const minRating = 1;
const maxRating = 5;
