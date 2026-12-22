import 'package:book_shelved/core/data/book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const allowed = {
    (BookStatus.wish, BookStatus.dong),
    (BookStatus.dong, BookStatus.reading),
    (BookStatus.reading, BookStatus.finished),
    (BookStatus.reading, BookStatus.dnf),
    (BookStatus.reading, BookStatus.dong),
    (BookStatus.dnf, BookStatus.dong),
    (BookStatus.dnf, BookStatus.reading),
  };

  for (final from in BookStatus.values) {
    for (final to in BookStatus.values) {
      final expected = allowed.contains((from, to));
      test(
        '${from.name} -> ${to.name} is ${expected ? '' : 'not '}allowed',
        () {
          expect(from.canTransitionTo(to), expected);
        },
      );
    }
  }
}
