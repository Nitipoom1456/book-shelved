import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_ghost.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _longThaiTitle =
    'ฆาตกรรมกลางกรุง ฉบับพิมพ์ครั้งที่สอง '
    'พร้อมบทส่งท้ายที่ยาวมากจนต้องตัดบรรทัด';

Book _book({
  String id = 'book-1',
  String title = 'Dune',
  List<String> authors = const ['Frank Herbert'],
  int? pageCount = 412,
  int? spineColor,
  BookStatus status = BookStatus.dong,
}) => Book(
  id: id,
  title: title,
  authors: authors,
  status: status,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  pageCount: pageCount,
  spineColor: spineColor,
);

Future<void> _pump(
  WidgetTester tester,
  Book book, {
  double baseLength = SpineMetrics.baseLength,
  ThemeData? theme,
}) => tester.pumpWidget(
  MaterialApp(
    theme: theme ?? AppTheme.light(),
    home: Scaffold(
      body: Center(
        child: BookSpine(book: book, baseLength: baseLength),
      ),
    ),
  ),
);

BoundSpinePainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(BookSpine),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as BoundSpinePainter;

void main() {
  testWidgets('is as thick as the page count says and as long as the book '
      'id says', (tester) async {
    final book = _book(pageCount: 300);
    await _pump(tester, book);

    expect(
      tester.getSize(find.byType(BookSpine)),
      Size(280 * SpineMetrics.lengthFactor(book.id), 32.5),
    );
  });

  testWidgets('uses the base length it is given', (tester) async {
    final book = _book();
    await _pump(tester, book, baseLength: 200);

    expect(
      tester.getSize(find.byType(BookSpine)).width,
      200 * SpineMetrics.lengthFactor(book.id),
    );
  });

  testWidgets('a book with no page count gets the default thickness', (
    tester,
  ) async {
    await _pump(tester, _book(pageCount: null));

    expect(tester.getSize(find.byType(BookSpine)).height, 28);
  });

  testWidgets('is a hero tagged by the book id', (tester) async {
    await _pump(tester, _book(id: 'abc'));

    final hero = tester.widget<Hero>(find.byType(Hero));
    expect(hero.tag, BookSpine.heroTag('abc'));
    expect(BookSpine.heroTag('abc'), BookSpine.heroTag('abc'));
    expect(BookSpine.heroTag('abc'), isNot(BookSpine.heroTag('abd')));
  });

  testWidgets('never shows the title', (tester) async {
    await _pump(tester, _book(title: _longThaiTitle));

    expect(find.byType(Text), findsNothing);
    expect(find.text(_longThaiTitle), findsNothing);
  });

  testWidgets('tells screen readers the title and the author', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _book());

    expect(
      tester.getSemantics(find.byType(BookSpine)),
      matchesSemantics(label: 'Dune, Frank Herbert', isImage: true),
    );
    semantics.dispose();
  });

  testWidgets('reads a long Thai title in full to screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      _book(title: _longThaiTitle, authors: const ['วินทร์ เลียววาริณ']),
    );

    expect(
      tester.getSemantics(find.byType(BookSpine)),
      matchesSemantics(
        label: '$_longThaiTitle, วินทร์ เลียววาริณ',
        isImage: true,
      ),
    );
    semantics.dispose();
  });

  test('the label lists every author and skips a missing one', () {
    expect(
      BookSpine.semanticLabel(_book(authors: const ['A. Author', 'B. Author'])),
      'Dune, A. Author, B. Author',
    );
    expect(BookSpine.semanticLabel(_book(authors: const [])), 'Dune');
  });

  testWidgets('paints the cached spine color', (tester) async {
    await _pump(tester, _book(spineColor: 0xFF123456));

    expect(_painter(tester).cover, const Color(0xFF123456));
  });

  testWidgets('paints a cover-less palette color without a cached one', (
    tester,
  ) async {
    final book = _book();
    await _pump(tester, book);

    expect(_painter(tester).cover, SpineColors.coverlessFor(book.id));
  });

  for (final (name, theme, shadow) in [
    ('light', AppTheme.light(), AppElevation.light.low),
    ('dark', AppTheme.dark(), AppElevation.dark.low),
  ]) {
    testWidgets('rests on elevation/low in $name mode', (tester) async {
      await _pump(tester, _book(), theme: theme);

      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(BookSpine),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.boxShadow, shadow);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppRadii.standard.xs),
      );
    });
  }

  testWidgets('takes the page block color and end radius from tokens', (
    tester,
  ) async {
    await _pump(tester, _book(), theme: AppTheme.dark());

    final painter = _painter(tester);
    expect(painter.pageBlock, AppColors.dark.spinePageBlock);
    expect(painter.radius, AppRadii.standard.xs);
  });

  group('BoundSpinePainter', () {
    const cover = Color(0xFF3F4A6B);
    const painter = BoundSpinePainter(
      cover: cover,
      pageBlock: Color(0xFFF3EDE3),
      radius: 4,
    );

    double lightness(Color c) => HSLColor.fromColor(c).lightness;

    test('the headband is 6 % lighter', () {
      expect(
        lightness(painter.headband),
        closeTo(lightness(cover) + 0.06, 0.005),
      );
    });

    test('the bottom edge is 3 % darker', () {
      expect(
        lightness(painter.bottomEdge),
        closeTo(lightness(cover) - 0.03, 0.005),
      );
    });

    test('shading stays in range on white and black covers', () {
      const white = BoundSpinePainter(
        cover: Color(0xFFFFFFFF),
        pageBlock: Color(0xFFF3EDE3),
        radius: 4,
      );
      const black = BoundSpinePainter(
        cover: Color(0xFF000000),
        pageBlock: Color(0xFFF3EDE3),
        radius: 4,
      );

      expect(white.headband, const Color(0xFFFFFFFF));
      expect(black.bottomEdge, const Color(0xFF000000));
    });

    test('repaints only when something it draws changes', () {
      expect(
        painter.shouldRepaint(
          const BoundSpinePainter(
            cover: cover,
            pageBlock: Color(0xFFF3EDE3),
            radius: 4,
          ),
        ),
        isFalse,
      );
      expect(
        painter.shouldRepaint(
          const BoundSpinePainter(
            cover: Color(0xFF000000),
            pageBlock: Color(0xFFF3EDE3),
            radius: 4,
          ),
        ),
        isTrue,
      );
    });
  });

  group('aging', () {
    const cover = Color(0xFF3F4A6B);
    const paper = Color(0xFFF3EDE3);
    const aged = Color(0xFFE2CC98);
    const dust = Color(0x736E675D);

    BoundSpinePainter at(double age) => BoundSpinePainter(
      cover: cover,
      pageBlock: paper,
      radius: 4,
      age: age,
      pageAged: aged,
      dust: dust,
      dustSeed: 7,
    );

    test('a clean spine is painted as it is', () {
      final clean = at(0);
      expect(clean.fadedCover, cover);
      expect(clean.agedPageBlock, paper);
      expect(clean.dustSpecks, 0);
    });

    test('a fully aged spine fades 35 % toward paper', () {
      expect(at(1).fadedCover, Color.lerp(cover, paper, 0.35));
    });

    test('a fully aged spine has yellow pages and full dust', () {
      final old = at(1);
      expect(old.agedPageBlock, aged);
      expect(old.dustSpecks, 40);
    });

    test('dust grows with age', () {
      expect(at(0.5).dustSpecks, 20);
      expect(at(0.01).dustSpecks, 0);
    });

    test('the headband and bottom edge follow the faded color', () {
      final old = at(1);
      expect(
        HSLColor.fromColor(old.headband).lightness,
        closeTo(HSLColor.fromColor(old.fadedCover).lightness + 0.06, 0.005),
      );
    });

    test('repaints when the age changes', () {
      expect(at(0.5).shouldRepaint(at(0.5)), isFalse);
      expect(at(0.5).shouldRepaint(at(0.6)), isTrue);
    });

    testWidgets('BookSpine passes the age, aging tokens and a stable seed', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Center(child: BookSpine(book: _book(), age: 0.4)),
        ),
      );
      final first = _painter(tester);
      expect(first.age, 0.4);
      expect(first.pageAged, AppColors.dark.spinePageAged);
      expect(first.dust, AppColors.dark.spineDust);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Center(child: BookSpine(book: _book(), age: 0.4)),
        ),
      );
      expect(_painter(tester).dustSeed, first.dustSeed);
    });

    testWidgets('a spine is clean unless it is given an age', (tester) async {
      await _pump(tester, _book());

      expect(_painter(tester).age, 0);
    });
  });

  group('ghost', () {
    const cover = Color(0xFF3F4A6B);

    BoundSpinePainter ghost(double ghost, {double age = 0}) =>
        BoundSpinePainter(
          cover: cover,
          pageBlock: const Color(0xFFF3EDE3),
          radius: 4,
          age: age,
          pageAged: const Color(0xFFE2CC98),
          dust: const Color(0x736E675D),
          ghost: ghost,
        );

    test('a ghost is 45 % opaque and a real spine is solid', () {
      expect(ghost(1).bodyOpacity, closeTo(0.45, 1e-9));
      expect(ghost(0).bodyOpacity, 1);
      expect(ghost(0.5).bodyOpacity, closeTo(0.725, 1e-9));
    });

    test('the dashed outline stays visible on white and black covers', () {
      double outline(Color cover) => HSLColor.fromColor(
        BoundSpinePainter(
          cover: cover,
          pageBlock: const Color(0xFFF3EDE3),
          radius: 4,
          ghost: 1,
        ).ghostOutline,
      ).lightness;

      expect(outline(const Color(0xFFFFFFFF)), closeTo(0.6, 0.01));
      expect(outline(const Color(0xFF000000)), closeTo(0.25, 0.01));
      expect(
        outline(cover),
        closeTo(HSLColor.fromColor(cover).lightness, 0.01),
      );
    });

    test('a ghost never ages', () {
      final wish = ghost(1, age: 1);
      expect(wish.age, 0);
      expect(wish.fadedCover, cover);
      expect(wish.dustSpecks, 0);
    });

    test('repaints when the ghost changes', () {
      expect(ghost(1).shouldRepaint(ghost(0.5)), isTrue);
      expect(ghost(1).shouldRepaint(ghost(1)), isFalse);
    });

    testWidgets('a wish book is a ghost with no shadow', (tester) async {
      await _pump(tester, _book(status: BookStatus.wish));

      expect(_painter(tester).ghost, 1);
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(BookSpine),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((box.decoration as BoxDecoration).boxShadow, isNull);
    });

    testWidgets('a bought book is solid', (tester) async {
      await _pump(tester, _book());

      expect(_painter(tester).ghost, 0);
    });

    testWidgets('a scope sets the ghost, as a falling bought book does', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Center(
            child: SpineGhostScope(ghost: 0.3, child: BookSpine(book: _book())),
          ),
        ),
      );

      expect(_painter(tester).ghost, 0.3);
    });
  });
}
