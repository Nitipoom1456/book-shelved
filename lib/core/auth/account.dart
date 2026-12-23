import 'package:equatable/equatable.dart';

enum SignInProvider { apple, google }

class Account extends Equatable {
  const new({required this.id, required this.providers});

  final String id;
  final Set<SignInProvider> providers;

  @override
  List<Object?> get props => [id, providers];
}
