import 'package:book_shelved/features/add_book/scan/isbn_barcode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts an ISBN-13 that starts with 978', () {
    expect(isbnFromBarcode('9780441172719'), '9780441172719');
  });

  test('accepts an ISBN-13 that starts with 979', () {
    expect(isbnFromBarcode('9790000000001'), '9790000000001');
  });

  test('trims whitespace around the code', () {
    expect(isbnFromBarcode(' 9780441172719\n'), '9780441172719');
  });

  test('rejects other EAN-13 codes such as groceries', () {
    expect(isbnFromBarcode('8850999220000'), isNull);
    expect(isbnFromBarcode('9770000000000'), isNull);
  });

  test('rejects a misread check digit', () {
    expect(isbnFromBarcode('9780441172710'), isNull);
  });

  test('rejects codes of the wrong length or with letters', () {
    expect(isbnFromBarcode('978044117271'), isNull);
    expect(isbnFromBarcode('97804411727190'), isNull);
    expect(isbnFromBarcode('978044117271X'), isNull);
    expect(isbnFromBarcode('0441172717'), isNull);
  });

  test('rejects nothing at all', () {
    expect(isbnFromBarcode(null), isNull);
    expect(isbnFromBarcode(''), isNull);
  });
}
