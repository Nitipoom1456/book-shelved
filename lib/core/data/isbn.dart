final _noise = RegExp('[^0-9Xx]');
final _isbn10 = RegExp(r'^\d{9}[\dX]$');

String? normalizeIsbn(String? raw) {
  final isbn = raw?.replaceAll(_noise, '').toUpperCase() ?? '';
  if (isbn.isEmpty) return null;
  if (!_isbn10.hasMatch(isbn) || !_validIsbn10(isbn)) return isbn;
  final body = '978${isbn.substring(0, 9)}';
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    sum += int.parse(body[i]) * (i.isEven ? 1 : 3);
  }
  return '$body${(10 - sum % 10) % 10}';
}

bool _validIsbn10(String isbn) {
  var sum = 0;
  for (var i = 0; i < isbn.length; i++) {
    sum += (10 - i) * (isbn[i] == 'X' ? 10 : int.parse(isbn[i]));
  }
  return sum % 11 == 0;
}
