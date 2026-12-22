import 'package:equatable/equatable.dart';

enum SignInProvider { apple, google }

class Account extends Equatable {
  const new({required this.id, required this.provider});

  final String id;
  final SignInProvider provider;

  @override
  List<Object?> get props => [id, provider];
}
