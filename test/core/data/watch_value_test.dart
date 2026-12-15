import 'dart:async';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts with the current value and misses no change after listen', () {
    var value = 1;
    final changes = StreamController<int>.broadcast();
    final values = watchValue(() => value, changes.stream);

    expect(values, emitsInOrder([1, 2]));
    value = 2;
    changes.add(2);
  });
}
