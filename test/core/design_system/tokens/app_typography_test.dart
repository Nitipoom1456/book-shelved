import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _longThaiTitle =
    'ฆาตกรรมกลางกรุงเทพมหานครในคืนที่ฝนตกหนักที่สุดของปี '
    'และความลับของร้านหนังสือเก่าริมแม่น้ำเจ้าพระยา';

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}

double _width(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  const t = AppTypography.standard;

  final expected = {
    'Display/Hero number': (
      t.heroNumber,
      'Fraunces',
      FontWeight.w700,
      64.0,
      1.00,
      0.0,
    ),
    'Display/Title': (
      t.displayTitle,
      'Fraunces',
      FontWeight.w600,
      32.0,
      1.10,
      0.0,
    ),
    'Heading/Book title': (
      t.bookTitle,
      'Fraunces',
      FontWeight.w600,
      22.0,
      1.25,
      0.0,
    ),
    'Body/Regular': (t.body, 'Anuphan', FontWeight.w400, 16.0, 1.50, 0.0),
    'Body/Secondary': (
      t.bodySecondary,
      'Anuphan',
      FontWeight.w400,
      14.0,
      1.45,
      0.0,
    ),
    'Label/Medium': (
      t.labelMedium,
      'Anuphan',
      FontWeight.w500,
      13.0,
      1.30,
      0.0,
    ),
    'Label/Caps': (t.labelCaps, 'Anuphan', FontWeight.w600, 11.0, 1.30, 0.88),
  };

  for (final MapEntry(
        key: name,
        value: (style, family, weight, size, height, spacing),
      )
      in expected.entries) {
    test('$name matches the design tokens', () {
      expect(style.fontFamily, family);
      expect(style.fontWeight, weight);
      expect(style.fontSize, size);
      expect(style.height, closeTo(height, 0.001));
      expect(style.letterSpacing, closeTo(spacing, 0.001));
    });
  }

  test('Fraunces styles fall back to Anuphan for Thai', () {
    for (final style in [t.heroNumber, t.displayTitle, t.bookTitle]) {
      expect(style.fontFamilyFallback, ['Anuphan']);
    }
  });

  test('Fraunces styles set the optical size to the font size', () {
    for (final style in [t.heroNumber, t.displayTitle, t.bookTitle]) {
      expect(
        style.fontVariations,
        contains(FontVariation.opticalSize(style.fontSize!)),
      );
    }
  });

  test('styles that can show Thai keep a line height of at least 125 %', () {
    for (final style in [
      t.bookTitle,
      t.body,
      t.bodySecondary,
      t.labelMedium,
      t.labelCaps,
    ]) {
      expect(style.height, greaterThanOrEqualTo(1.25));
    }
  });

  test('Label/Caps drops letter spacing in Thai', () {
    expect(t.labelCapsFor(const Locale('th')).letterSpacing, 0);
    expect(t.labelCapsFor(const Locale('en')).letterSpacing, 0.88);
  });

  test('copyWith replaces only the given style', () {
    const replaced = TextStyle(fontSize: 99);
    final changed = t.copyWith(body: replaced);

    expect(changed.body, replaced);
    expect(changed.bookTitle, t.bookTitle);
  });

  test('lerp blends styles and ignores other extensions', () {
    final bigger = t.copyWith(body: t.body.copyWith(fontSize: 32));

    expect(t.lerp(bigger, 0.5).body.fontSize, 24);
    expect(t.lerp(null, 0.5), same(t));
  });

  testWidgets('of reads the typography from the theme', (tester) async {
    late AppTypography found;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppTypography.standard]),
        home: Builder(
          builder: (context) {
            found = AppTypography.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(found, same(AppTypography.standard));
  });

  group('bundled fonts', () {
    setUpAll(() async {
      await _loadFont('Fraunces', 'assets/fonts/Fraunces.ttf');
      await _loadFont('Anuphan', 'assets/fonts/Anuphan.ttf');
    });

    test('a Thai title in a Fraunces style is drawn with Anuphan', () {
      final asAnuphan = t.bookTitle.copyWith(
        fontFamily: 'Anuphan',
        fontFamilyFallback: const <String>[],
      );
      final missing = t.bookTitle.copyWith(
        fontFamily: 'NoSuchFont',
        fontFamilyFallback: const <String>[],
      );
      const thai = 'ฆาตกรรมกลางกรุง';

      expect(_width(thai, t.bookTitle), _width(thai, asAnuphan));
      expect(_width(thai, t.bookTitle), isNot(_width(thai, missing)));
    });

    test('a Latin title in a Fraunces style is drawn with Fraunces', () {
      final asAnuphan = t.bookTitle.copyWith(fontFamily: 'Anuphan');
      const latin = 'The Midnight Library';

      expect(_width(latin, t.bookTitle), isNot(_width(latin, asAnuphan)));
    });

    test('bold inside body text is drawn bolder', () {
      const sample = 'Bought at the book fair ซื้อที่งานหนังสือ';
      final bold = t.body.merge(const TextStyle(fontWeight: FontWeight.w700));

      expect(_width(sample, bold), greaterThan(_width(sample, t.body)));
    });

    test('every style is drawn at its own weight', () {
      const sample = 'The Midnight Library ฆาตกรรม';
      for (final style in [
        t.heroNumber,
        t.displayTitle,
        t.bookTitle,
        t.labelMedium,
        t.labelCaps,
      ]) {
        final regular = style.copyWith(fontWeight: FontWeight.w400);
        expect(
          _width(sample, style),
          greaterThan(_width(sample, regular)),
          reason: '${style.fontFamily} ${style.fontWeight}',
        );
      }
    });

    testWidgets('a long Thai title wraps to two lines with an ellipsis', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 240,
              child: Text(
                _longThaiTitle,
                style: t.bookTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      );

      final paragraph = tester.renderObject<RenderParagraph>(find.byType(Text));
      final lines = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: _longThaiTitle.length),
      );
      final lineTops = lines.map((box) => box.top.round()).toSet();

      expect(tester.takeException(), isNull);
      expect(lineTops, hasLength(2));
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(paragraph.size.height, closeTo(2 * 22 * 1.25, 2));
    });
  });
}
