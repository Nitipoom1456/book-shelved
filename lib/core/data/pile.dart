import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:equatable/equatable.dart';

enum PileKind {
  dong,
  wish;

  String get defaultPileId => switch (this) {
    dong => Pile.defaultId,
    wish => Pile.defaultWishId,
  };

  String get defaultPileName => switch (this) {
    dong => 'Main',
    wish => 'Wishlist',
  };
}

enum PileOrderMode { defaultOrder, custom }

class Pile extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.createdAt,
    this.kind = PileKind.dong,
    this.orderMode = PileOrderMode.defaultOrder,
    this.spineFinish,
  });

  static const defaultId = 'main';
  static const defaultWishId = 'wishlist';

  final String id;
  final String name;
  final int sortOrder;
  final DateTime createdAt;
  final PileKind kind;
  final PileOrderMode orderMode;
  final SpineFinish? spineFinish;

  bool get isDefault => id == kind.defaultPileId;

  @override
  List<Object?> get props => [
    id,
    name,
    sortOrder,
    createdAt,
    kind,
    orderMode,
    spineFinish,
  ];
}

class ScatterPosition extends Equatable {
  const new({
    required this.bookId,
    required this.x,
    required this.y,
    required this.angle,
  });

  final String bookId;
  final double x;
  final double y;
  final double angle;

  @override
  List<Object?> get props => [bookId, x, y, angle];
}
