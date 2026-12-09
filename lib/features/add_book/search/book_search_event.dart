import 'package:equatable/equatable.dart';

sealed class BookSearchEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

final class QueryChanged extends BookSearchEvent {
  const new(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
