import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final folder = Directory('build/perf')..createSync(recursive: true);
    for (final MapEntry(:key, :value) in (data ?? const {}).entries) {
      File('${folder.path}/$key.json')
          .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(value));
    }
  },
);
