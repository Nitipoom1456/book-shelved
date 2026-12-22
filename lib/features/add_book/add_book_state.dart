import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:equatable/equatable.dart';

enum AddBookStep { search, scan, confirm, manual }

enum IsbnLookup { idle, lookingUp, failed }

enum SaveStatus { idle, saving, saved, failed }

enum AddBookOutcome { added, bought, goTo }

typedef AddBookResult = ({Book book, AddBookOutcome outcome});

double? parsePrice(String text) {
  final value = double.tryParse(text.replaceAll(',', '').trim());
  return value != null && value >= 0 ? value : null;
}

class BookDraft extends Equatable {
  const new({
    this.title = '',
    this.authors = const [],
    this.pageCount,
    this.coverUrl,
    this.borrowedCoverUrl,
    this.coverPath,
    this.isbn,
    this.googleBooksId,
    this.categories = const [],
    this.dimensions = BookDimensions.none,
    this.sizeClass,
    this.spinePhoto,
  });

  final String title;
  final List<String> authors;
  final int? pageCount;
  final String? coverUrl;
  final String? borrowedCoverUrl;
  final String? coverPath;
  final String? isbn;
  final String? googleBooksId;
  final List<String> categories;
  final BookDimensions dimensions;
  final SizeClass? sizeClass;
  final String? spinePhoto;

  BookSize get size => BookSize.of(
    dimensions: dimensions,
    chosen: sizeClass,
    pageCount: pageCount,
  );

  bool get hasTitle => title.trim().isNotEmpty;

  BookDraft copyWith({
    String? title,
    List<String>? authors,
    int? Function()? pageCount,
    String? Function()? borrowedCoverUrl,
    String? Function()? coverPath,
    String? Function()? isbn,
    BookDimensions? dimensions,
    SizeClass? Function()? sizeClass,
    String? Function()? spinePhoto,
  }) => BookDraft(
    title: title ?? this.title,
    authors: authors ?? this.authors,
    pageCount: pageCount == null ? this.pageCount : pageCount(),
    coverUrl: coverUrl,
    borrowedCoverUrl: borrowedCoverUrl == null
        ? this.borrowedCoverUrl
        : borrowedCoverUrl(),
    coverPath: coverPath == null ? this.coverPath : coverPath(),
    isbn: isbn == null ? this.isbn : isbn(),
    googleBooksId: googleBooksId,
    categories: categories,
    dimensions: dimensions ?? this.dimensions,
    sizeClass: sizeClass == null ? this.sizeClass : sizeClass(),
    spinePhoto: spinePhoto == null ? this.spinePhoto : spinePhoto(),
  );

  @override
  List<Object?> get props => [
    title,
    authors,
    pageCount,
    coverUrl,
    borrowedCoverUrl,
    coverPath,
    isbn,
    googleBooksId,
    categories,
    dimensions,
    sizeClass,
    spinePhoto,
  ];
}

class AddBookState extends Equatable {
  const new({
    required this.purchasedAt,
    this.step = AddBookStep.search,
    this.draft = const BookDraft(),
    this.pricePaid,
    this.pileId = Pile.defaultId,
    this.kind = PileKind.dong,
    this.allPiles = const [],
    this.lookup = IsbnLookup.idle,
    this.scannedIsbn,
    this.notFoundIsbn,
    this.showTitleError = false,
    this.coverAccessDenied,
    this.saveStatus = SaveStatus.idle,
    this.saved,
    this.outcome = AddBookOutcome.added,
    this.duplicate,
  });

  final AddBookStep step;
  final BookDraft draft;
  final double? pricePaid;
  final DateTime purchasedAt;
  final String pileId;
  final PileKind kind;
  final List<Pile> allPiles;
  final IsbnLookup lookup;
  final String? scannedIsbn;
  final String? notFoundIsbn;
  final bool showTitleError;
  final CoverPhotoSource? coverAccessDenied;
  final SaveStatus saveStatus;
  final Book? saved;
  final AddBookOutcome outcome;
  final Book? duplicate;

  List<Pile> get piles => [
    for (final pile in allPiles)
      if (pile.kind == kind) pile,
  ];

  Pile? get pile => allPiles.where((p) => p.id == pileId).firstOrNull;

  String? get pileName => pile?.name;

  AddBookResult? get result => switch (saved) {
    final book? => (book: book, outcome: outcome),
    null => null,
  };

  bool get bought => kind == PileKind.dong;

  AddBookState copyWith({
    AddBookStep? step,
    BookDraft? draft,
    double? Function()? pricePaid,
    DateTime? purchasedAt,
    String? pileId,
    PileKind? kind,
    List<Pile>? allPiles,
    IsbnLookup? lookup,
    String? Function()? scannedIsbn,
    String? Function()? notFoundIsbn,
    bool? showTitleError,
    CoverPhotoSource? Function()? coverAccessDenied,
    SaveStatus? saveStatus,
    Book? Function()? saved,
    AddBookOutcome? outcome,
    Book? Function()? duplicate,
  }) => AddBookState(
    step: step ?? this.step,
    draft: draft ?? this.draft,
    pricePaid: pricePaid == null ? this.pricePaid : pricePaid(),
    purchasedAt: purchasedAt ?? this.purchasedAt,
    pileId: pileId ?? this.pileId,
    kind: kind ?? this.kind,
    allPiles: allPiles ?? this.allPiles,
    lookup: lookup ?? this.lookup,
    scannedIsbn: scannedIsbn == null ? this.scannedIsbn : scannedIsbn(),
    notFoundIsbn: notFoundIsbn == null ? this.notFoundIsbn : notFoundIsbn(),
    showTitleError: showTitleError ?? this.showTitleError,
    coverAccessDenied: coverAccessDenied == null
        ? this.coverAccessDenied
        : coverAccessDenied(),
    saveStatus: saveStatus ?? this.saveStatus,
    saved: saved == null ? this.saved : saved(),
    outcome: outcome ?? this.outcome,
    duplicate: duplicate == null ? this.duplicate : duplicate(),
  );

  @override
  List<Object?> get props => [
    step,
    draft,
    pricePaid,
    purchasedAt,
    pileId,
    kind,
    allPiles,
    lookup,
    scannedIsbn,
    notFoundIsbn,
    showTitleError,
    coverAccessDenied,
    saveStatus,
    saved,
    outcome,
    duplicate,
  ];
}
