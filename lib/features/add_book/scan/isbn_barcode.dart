final _bookland = RegExp(r'^97[89]\d{10}$');

String? isbnFromBarcode(String? raw) {
  final code = raw?.trim();
  if (code == null || !_bookland.hasMatch(code)) return null;
  var sum = 0;
  for (var i = 0; i < 12; i++) {
    sum += int.parse(code[i]) * (i.isEven ? 1 : 3);
  }
  final check = (10 - sum % 10) % 10;
  return check == int.parse(code[12]) ? code : null;
}
