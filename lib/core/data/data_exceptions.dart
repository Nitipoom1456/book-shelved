import 'package:book_shelved/core/data/book.dart';

class InvalidStatusTransition implements Exception {
  const new(this.from, this.to);

  final BookStatus from;
  final BookStatus to;

  @override
  String toString() => 'InvalidStatusTransition: ${from.name} -> ${to.name}';
}

class DeskFull implements Exception {
  const new();

  @override
  String toString() => 'DeskFull: at most $deskCapacity books can be reading';
}

class BookNotFound implements Exception {
  const new(this.id);

  final String id;

  @override
  String toString() => 'BookNotFound: $id';
}

const deskCapacity = 3;

class PileNotFound implements Exception {
  const new(this.id);

  final String id;

  @override
  String toString() => 'PileNotFound: $id';
}
