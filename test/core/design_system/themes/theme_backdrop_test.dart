import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/theme_backdrop.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _Recorder extends BackgroundPainter {
  new();

  double last = -1;
  double safeTop = -1;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) {
    last = seconds;
    this.safeTop = safeTop;
  }

  @override
  List<Color> tones(AppColors colors) => const [];
}

Future<void> _frames(WidgetTester tester, [int count = 30]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  late _Recorder recorder;

  setUp(() => recorder = _Recorder());

  Widget backdrop({
    bool reduceMotion = false,
    GlassQuality quality = GlassQuality.blur,
    bool still = false,
  }) => MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: GlassQualityScope(
        quality: quality,
        child: ThemeBackdrop(painter: recorder, still: still),
      ),
    ),
  );

  testWidgets('Paper is the canvas and never asks for a frame', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const ThemeBackdrop()),
    );
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
    await expectLater(
      find.byType(ThemeBackdrop),
      paints..something(
        (method, args) =>
            method == #drawColor && args.first == AppColors.light.bgCanvas,
      ),
    );
  });

  testWidgets('hands the safe area top to the painter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ThemeBackdrop(painter: recorder, safeTop: 59),
      ),
    );

    expect(recorder.safeTop, 59);
  });

  testWidgets('a moving background plays', (tester) async {
    await tester.pumpWidget(backdrop());
    await _frames(tester);

    expect(recorder.last, greaterThan(0.3));
  });

  testWidgets('holds still with reduce motion', (tester) async {
    await tester.pumpWidget(backdrop(reduceMotion: true));
    await _frames(tester);

    expect(recorder.last, 0);
  });

  testWidgets('holds still when glass falls back to solid', (tester) async {
    await tester.pumpWidget(backdrop());
    await _frames(tester);
    final before = recorder.last;

    await tester.pumpWidget(backdrop(quality: GlassQuality.solid));
    await _frames(tester);

    expect(recorder.last, closeTo(before, 0.02));
  });

  testWidgets('holds still when asked to', (tester) async {
    await tester.pumpWidget(backdrop(still: true));
    await _frames(tester);

    expect(recorder.last, 0);
  });

  testWidgets('pauses in the background and picks up where it was', (
    tester,
  ) async {
    await tester.pumpWidget(backdrop());
    await _frames(tester);
    final before = recorder.last;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _frames(tester, 5);

    expect(recorder.last, greaterThan(before));
    expect(recorder.last, lessThan(before + 1));
  });

  testWidgets('pauses while another page covers it', (tester) async {
    await tester.pumpWidget(backdrop());
    await _frames(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    navigator
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()))
        .ignore();
    await tester.pumpAndSettle();
    final covered = recorder.last;
    await _frames(tester);

    expect(recorder.last, covered);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('pauses under a see-through page on top', (tester) async {
    await tester.pumpWidget(backdrop());
    await _frames(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    navigator
        .push(
          PageRouteBuilder<void>(
            opaque: false,
            pageBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    final covered = recorder.last;
    await _frames(tester);

    expect(recorder.last, covered);

    navigator.pop();
    await _frames(tester);

    expect(recorder.last, greaterThan(covered));
  });
}
