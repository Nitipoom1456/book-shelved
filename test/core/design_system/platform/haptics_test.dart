import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<Object?>> _feedbackFor(
  WidgetTester tester,
  Future<void> Function(Haptics haptics) play,
) async {
  final calls = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
      return null;
    },
  );
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  await play(Haptics.of(tester.element(find.byType(SizedBox))));
  return calls;
}

void main() {
  final expectations = {
    TargetPlatform.iOS: {
      'light': 'HapticFeedbackType.lightImpact',
      'medium': 'HapticFeedbackType.mediumImpact',
      'heavy': 'HapticFeedbackType.heavyImpact',
      'selection': 'HapticFeedbackType.selectionClick',
    },
    TargetPlatform.android: {
      'light': 'HapticFeedbackType.lightImpact',
      'medium': 'HapticFeedbackType.heavyImpact',
      'heavy': 'HapticFeedbackType.heavyImpact',
      'selection': 'HapticFeedbackType.selectionClick',
    },
  };

  for (final MapEntry(key: platform, value: byStrength)
      in expectations.entries) {
    for (final MapEntry(key: strength, value: feedback) in byStrength.entries) {
      testWidgets('$strength plays $feedback on ${platform.name}', (
        tester,
      ) async {
        final calls = await _feedbackFor(
          tester,
          (haptics) => switch (strength) {
            'light' => haptics.light(),
            'medium' => haptics.medium(),
            'heavy' => haptics.heavy(),
            _ => haptics.selection(),
          },
        );

        expect(calls, [feedback]);
      }, variant: TargetPlatformVariant.only(platform));
    }
  }
}
