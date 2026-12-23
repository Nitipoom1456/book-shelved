import 'dart:convert';

import 'package:book_shelved/core/api/generated/models/problem.dart';
import 'package:equatable/equatable.dart';

class ApiProblem extends Equatable implements Exception {
  const new({
    required this.status,
    this.type = blank,
    this.detail,
    this.requestId,
  });

  factory fromResponse(int status, String body) {
    try {
      final problem = Problem.fromJson(
        jsonDecode(body) as Map<String, Object?>,
      );
      return ApiProblem(
        status: status,
        type: problem.type,
        detail: problem.detail,
        requestId: problem.requestId,
      );
    } on Object {
      return ApiProblem(status: status);
    }
  }

  static const blank = 'about:blank';
  static const cursorExpired = 'sync/cursor-expired';
  static const paidOnly = 'entitlements/required';
  static const signInTaken = 'sign-ins/taken';
  static const alreadyLinked = 'sign-ins/already-linked';
  static const unreachable = 0;

  final int status;
  final String type;
  final String? detail;
  final String? requestId;

  bool get isUnreachable => status == unreachable;

  bool get isUnauthorized => status == 401;

  @override
  List<Object?> get props => [status, type, detail, requestId];

  @override
  String toString() =>
      'ApiProblem: $status $type ${detail ?? ''} (request ${requestId ?? '?'})';
}
