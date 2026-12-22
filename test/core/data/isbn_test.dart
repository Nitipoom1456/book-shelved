import 'package:book_shelved/core/data/isbn.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cases = {
    '0441172717': '9780441172719',
    '0-441-17271-7': '9780441172719',
    '080442957x': '9780804429573',
    '978-0-441-17271-9': '9780441172719',
    '0441172718': '0441172718',
    '12345': '12345',
    ' - ': null,
    '': null,
  };

  for (final MapEntry(key: raw, value: expected) in cases.entries) {
    test(
      '"$raw" becomes $expected',
      () => expect(normalizeIsbn(raw), expected),
    );
  }

  test('no ISBN stays no ISBN', () => expect(normalizeIsbn(null), isNull));
}
