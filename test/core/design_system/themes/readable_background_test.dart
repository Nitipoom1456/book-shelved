import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/themes/background_painter.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _Flat extends BackgroundPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(
    Canvas canvas,
    Size size,
    AppColors colors,
    double seconds, {
    double safeTop = 0,
    double? floorInset,
  }) => canvas.drawColor(color, BlendMode.src);

  @override
  List<Color> tones(AppColors colors) => [color];
}

void expectReadable(ReadableBackground background, AppColors colors) {
  for (final tone in background.tones(colors)) {
    for (final ground in [
      tone,
      Color.alphaBlend(colors.bgGlass, tone),
      Color.alphaBlend(colors.bgGlassSolid, tone),
    ]) {
      for (final text in [colors.textPrimary, colors.textSecondary]) {
        expect(
          contrastBetween(text, ground),
          greaterThanOrEqualTo(4.5),
          reason: '$text on $ground',
        );
      }
    }
  }
}

void main() {
  test('contrast follows WCAG', () {
    expect(contrastBetween(Colors.black, Colors.white), closeTo(21, 0.01));
    expect(
      contrastBetween(const Color(0xFF777777), Colors.white),
      closeTo(4.48, 0.01),
    );
  });

  for (final scene in ThemeScene.values) {
    for (final theme in AppTheme.all) {
      for (final brightness in Brightness.values) {
        final colors = theme.data(brightness).extension<AppColors>()!;
        test('${scene.name} in ${theme.id} ${brightness.name} reads, and the '
            'scene still shows', () {
          final background = SceneBackgrounds.of(scene) as ReadableBackground;

          expectReadable(background, colors);
          expect(background.veilFor(colors), lessThanOrEqualTo(0.5));
        });
      }
    }
  }

  test('a scene that already reads is left as it is', () {
    const background = _Flat(Color(0xFF000000));

    expect(ReadableBackground(background).veilFor(AppColors.dark), 0);
  });

  test('white behind light text is darkened until it reads', () {
    final background = ReadableBackground(const _Flat(Colors.white));

    expectReadable(background, AppColors.dark);
    expect(background.veilFor(AppColors.dark), lessThan(1));
  });

  test('black behind dark text is lightened until it reads', () {
    final background = ReadableBackground(const _Flat(Colors.black));

    expectReadable(background, AppColors.light);
    expect(
      background.tones(AppColors.light).single.computeLuminance(),
      greaterThan(0.5),
    );
  });

  test('light and dark each get their own veil', () {
    final background = ReadableBackground(const _Flat(Colors.white));

    expect(background.veilFor(AppColors.light), 0);
    expect(background.veilFor(AppColors.dark), greaterThan(0));
    expect(background.veilFor(AppColors.light), 0);
  });

  test('glass counts too, not only the bare background', () {
    const tone = Color(0xFF333333);
    final paleGlass = AppColors.dark.copyWith(
      bgGlass: Colors.white.withValues(alpha: 0.08),
    );
    final background = ReadableBackground(const _Flat(tone));

    expect(
      contrastBetween(AppColors.dark.textSecondary, tone),
      greaterThanOrEqualTo(4.5),
    );
    expect(background.veilFor(paleGlass), greaterThan(0));
    expectReadable(background, paleGlass);
  });

  test('colors that never read end on the plain canvas', () {
    final muddy = AppColors.dark.copyWith(textPrimary: Colors.black);

    expect(ReadableBackground(const _Flat(Colors.white)).veilFor(muddy), 1);
  });

  testWidgets('paints the scene under the veil', (tester) async {
    await tester.pumpWidget(
      CustomPaint(
        size: const Size(10, 10),
        painter: _Once(
          ReadableBackground(const _Flat(Colors.white)),
          AppColors.dark,
        ),
      ),
    );

    expect(
      find.byType(CustomPaint),
      paints
        ..something((method, _) => method == #drawColor)
        ..something(
          (method, arguments) =>
              method == #drawColor &&
              arguments[1] == BlendMode.srcOver &&
              (arguments[0] as Color).a < 1,
        ),
    );
  });
}

class _Once extends CustomPainter {
  const new(this.background, this.colors);

  final BackgroundPainter background;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) =>
      background.paint(canvas, size, colors, 0);

  @override
  bool shouldRepaint(_Once oldDelegate) => false;
}
