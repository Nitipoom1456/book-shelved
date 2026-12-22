import 'package:book_shelved/core/data/book.dart';

abstract final class SameBook {
  static final _noise = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
  static final _splitSaraAm = RegExp('\u0E4D([\u0E48-\u0E4B]?)\u0E32');
  static const _saraAm = '\u0E33';

  static String normalize(String text) {
    final lower = text.trim().toLowerCase();
    final bare = lower
        .replaceAll(_noise, '')
        .replaceAllMapped(_splitSaraAm, (match) => '${match[1]}$_saraAm');
    return bare.isEmpty ? lower : bare;
  }

  static bool titled(Book book, String title, List<String> authors) {
    if (normalize(book.title) != normalize(title)) return false;
    final theirs = book.authors.map(normalize).toSet();
    final ours = authors.map(normalize).toSet();
    return theirs.isEmpty ||
        ours.isEmpty ||
        theirs.intersection(ours).isNotEmpty;
  }

  static const List<BookStatus> _mostRelevantFirst = [
    BookStatus.reading,
    BookStatus.dong,
    BookStatus.wish,
    BookStatus.finished,
    BookStatus.dnf,
  ];

  static int byRelevance(Book a, Book b) {
    final byStatus = _mostRelevantFirst
        .indexOf(a.status)
        .compareTo(_mostRelevantFirst.indexOf(b.status));
    return byStatus != 0 ? byStatus : Book.byArrival(a, b);
  }
}
