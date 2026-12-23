import 'dart:async';

import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:flutter/foundation.dart';

final class LocalEntitlementService extends EntitlementService {
  new({Entitlement initial = Entitlement.free}) : _current = initial;

  factory fromEnvironment() {
    final initial = kDebugMode
        ? Entitlement.values.asNameMap()[requested] ?? Entitlement.free
        : Entitlement.free;
    return LocalEntitlementService(initial: initial);
  }

  static const requested = String.fromEnvironment('DEV_ENTITLEMENT');

  Entitlement _current;
  final _changes = StreamController<Entitlement>.broadcast();

  @override
  Entitlement get current => _current;

  @override
  Stream<Entitlement> watch() {
    StreamSubscription<Entitlement>? changes;
    late final StreamController<Entitlement> controller;
    controller = StreamController<Entitlement>(
      onListen: () {
        controller.add(_current);
        changes = _changes.stream.listen(
          controller.add,
          onDone: controller.close,
        );
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  void setForDevelopment(Entitlement entitlement) {
    if (!kDebugMode) {
      throw StateError('The entitlement can only be switched in debug builds');
    }
    if (entitlement == _current) return;
    _current = entitlement;
    _changes.add(entitlement);
  }

  @override
  Future<void> close() => _changes.close();
}
