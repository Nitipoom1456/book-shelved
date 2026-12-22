import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';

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

class NotAWish implements Exception {
  const new(this.id, this.status);

  final String id;
  final BookStatus status;

  @override
  String toString() => 'NotAWish: $id is ${status.name}';
}

class AddNotUndoable implements Exception {
  const new(this.id, this.status);

  final String id;
  final BookStatus status;

  @override
  String toString() => 'AddNotUndoable: $id is ${status.name}';
}

class DefaultPileUndeletable implements Exception {
  const new(this.pileId);

  final String pileId;

  @override
  String toString() => 'DefaultPileUndeletable: $pileId';
}

class WrongPileKind implements Exception {
  const new(this.pileId, this.expected);

  final String pileId;
  final PileKind expected;

  @override
  String toString() => 'WrongPileKind: $pileId is not a ${expected.name} pile';
}
