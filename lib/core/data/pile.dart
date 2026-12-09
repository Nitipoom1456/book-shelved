import 'package:equatable/equatable.dart';

class Pile extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.createdAt,
  });

  static const defaultId = 'main';

  final String id;
  final String name;
  final int sortOrder;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, name, sortOrder, createdAt];
}
