import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    for (final MapEntry(:key, :value) in (data ?? const {}).entries) {
      final timeline = Timeline.fromJson(value as Map<String, dynamic>);
      await TimelineSummary.summarize(timeline)
          .writeTimelineToFile(key, destinationDirectory: 'build/perf');
    }
  },
);
