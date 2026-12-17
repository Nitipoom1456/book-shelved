import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/christmas/christmas_decor.dart';
import 'package:book_shelved/core/design_system/themes/theme_clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late List<(double, bool)> painted;

  setUp(() => painted = []);

  void record(Canvas canvas, Size size, double seconds, {required bool calm}) =>
      painted.add((seconds, calm));

  Widget layer(AppTheme theme, {bool reduceMotion = false}) => MaterialApp(
    theme: theme.data(Brightness.dark),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: ThemeClock(
        child: Center(
          child: ChristmasLayer(paint: record, size: const Size(40, 40)),
        ),
      ),
    ),
  );

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('draws nothing outside the Christmas theme', (tester) async {
    await tester.pumpWidget(layer(AppTheme.paper));
    await frames(tester);

    expect(painted, isEmpty);
    expect(tester.getSize(find.byType(ChristmasLayer)), const Size(40, 40));
  });

  testWidgets('moves with the theme clock at Christmas', (tester) async {
    await tester.pumpWidget(layer(AppTheme.christmas));
    await frames(tester);

    expect(painted.last.$1, greaterThan(0.3));
    expect(painted.last.$2, isFalse);
  });

  testWidgets('holds still and calm with reduce motion', (tester) async {
    await tester.pumpWidget(layer(AppTheme.christmas, reduceMotion: true));
    await frames(tester);

    expect(painted, isNotEmpty);
    expect(painted.every((paint) => paint == (0.0, true)), isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('never takes a tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.christmas.data(Brightness.dark),
        home: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapped = true,
              child: const SizedBox.expand(),
            ),
            Center(
              child: ChristmasLayer(paint: record, size: const Size(40, 40)),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byType(ChristmasLayer), warnIfMissed: false);

    expect(tapped, isTrue);
  });
}
