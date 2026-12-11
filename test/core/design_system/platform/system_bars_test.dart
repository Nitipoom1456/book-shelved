import 'package:book_shelved/core/design_system/platform/system_bars.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<BuildContext> _context(
  WidgetTester tester, {
  required TargetPlatform platform,
  Brightness brightness = Brightness.light,
}) async {
  late BuildContext captured;
  await tester.pumpWidget(
    Theme(
      data: ThemeData(platform: platform, brightness: brightness),
      child: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return captured;
}

void main() {
  testWidgets('on the brand colour Android shows light icons, like its '
      'system splash', (tester) async {
    final context = await _context(tester, platform: TargetPlatform.android);

    final style = SystemBars.onBrand(context);
    expect(style.statusBarIconBrightness, Brightness.light);
    expect(style.systemNavigationBarColor, isNull);
  });

  testWidgets('on the brand colour iOS keeps the icons of the theme, like '
      'its launch screen', (tester) async {
    final context = await _context(tester, platform: TargetPlatform.iOS);

    expect(SystemBars.onBrand(context), SystemBars.onCanvas(context));
  });

  testWidgets('on the canvas the icons contrast with the theme', (
    tester,
  ) async {
    final light = await _context(tester, platform: TargetPlatform.android);
    expect(SystemBars.onCanvas(light).statusBarIconBrightness, Brightness.dark);

    final dark = await _context(
      tester,
      platform: TargetPlatform.android,
      brightness: Brightness.dark,
    );
    expect(SystemBars.onCanvas(dark).statusBarIconBrightness, Brightness.light);
  });
}
