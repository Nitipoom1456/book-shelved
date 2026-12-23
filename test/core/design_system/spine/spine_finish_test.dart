import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_painter.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/design_system/spine/spine_shine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/spine_photo.dart';

const _size = Size(240, 24);

Book _book({
  BookStatus status = BookStatus.dong,
  SpineFinish? finish,
  String? photo,
}) => Book(
  id: 'dune',
  title: 'Dune',
  authors: const [],
  status: status,
  pileId: 'main',
  addedAt: DateTime.utc(2026),
  pageCount: 320,
  spineColor: 0xFF3F4A6B,
  spineFinish: finish,
  spinePhoto: photo,
);

BoundSpinePainter _painter(
  SpineFinish finish, {
  double ghost = 0,
  double age = 0,
  bool textured = true,
  ui.Image? photo,
  ValueListenable<double>? shine,
}) => BoundSpinePainter(
  cover: const Color(0xFF3F4A6B),
  pageBlock: const Color(0xFFF3EDE3),
  radius: 4,
  age: age,
  dustSeed: 7,
  ghost: ghost,
  photo: photo,
  finish: finish,
  textured: textured,
  shine: shine,
);

Future<Uint8List> _pixels(BoundSpinePainter painter, [Size size = _size]) =>
    _drawn(painter.paint, size);

Future<Uint8List> _drawn(
  void Function(Canvas, Size) paint, [
  Size size = _size,
]) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder), size);
  final image = recorder.endRecording().toImageSync(
    size.width.ceil(),
    size.height.ceil(),
  );
  final data = await image.toByteData();
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  final finishes = SpineFinish.values.where((f) => f != SpineFinish.plain);

  group('drawing', () {
    test('every finish looks different', () async {
      final seen = <String>{
        for (final finish in SpineFinish.values)
          (await _pixels(_painter(finish))).join(','),
      };
      expect(seen, hasLength(SpineFinish.values.length));
    });

    for (final finish in finishes) {
      test('${finish.name} is hidden on a ghost and fades in', () async {
        final ghost = await _pixels(_painter(SpineFinish.plain, ghost: 1));
        expect(await _pixels(_painter(finish, ghost: 1)), ghost);
        expect(
          await _pixels(_painter(finish, ghost: 0.5)),
          isNot(await _pixels(_painter(SpineFinish.plain, ghost: 0.5))),
        );
      });

      test('a photo covers ${finish.name}', () async {
        final photo = titledSpine();
        expect(
          await _pixels(_painter(finish, photo: photo)),
          await _pixels(_painter(SpineFinish.plain, photo: photo)),
        );
      });

      test('${finish.name} ages', () async {
        expect(
          await _pixels(_painter(finish, age: 1)),
          isNot(await _pixels(_painter(finish))),
        );
      });

      test('${finish.name} draws on the thinnest and the tiniest spine', () {
        for (final size in const [Size(150, 8), Size(6, 2), Size(20, 1)]) {
          expect(_pixels(_painter(finish), size), completes);
        }
      });
    }

    test('gold tarnishes as the book ages', () async {
      Future<Uint8List> gold(double age) => _drawn(
        SpineFinishPainter(
          finish: SpineFinish.foil,
          cover: const Color(0xFF3F4A6B),
          seed: 7,
          strength: 1,
          age: age,
          textured: true,
          shine: 0.5,
        ).paint,
      );
      expect(await gold(1), isNot(await gold(0)));
    });

    test('no finish is heavy to draw on every frame', () {
      int bytes(SpineFinish finish) {
        final recorder = ui.PictureRecorder();
        _painter(finish).paint(Canvas(recorder), const Size(345, 60));
        final picture = recorder.endRecording();
        final bytes = picture.approximateBytesUsed;
        picture.dispose();
        return bytes;
      }

      for (final finish in finishes) {
        expect(bytes(finish), lessThan(16 * 1024), reason: finish.name);
      }
    });

    test('from far away only the shapes stay', () async {
      final plain = await _pixels(_painter(SpineFinish.plain));
      expect(
        await _pixels(_painter(SpineFinish.cloth, textured: false)),
        plain,
      );
      expect(
        await _pixels(_painter(SpineFinish.foil, textured: false)),
        isNot(plain),
      );
    });

    test('the pages of a hardcover stay between its boards', () async {
      final pixels = await _pixels(_painter(SpineFinish.hardcover));
      Color at(int x, int y) {
        final i = (y * _size.width.toInt() + x) * 4;
        return Color.fromARGB(
          pixels[i + 3],
          pixels[i],
          pixels[i + 1],
          pixels[i + 2],
        );
      }

      expect(at(234, 12), const Color(0xFFF3EDE3));
      expect(at(234, 1), isNot(const Color(0xFFF3EDE3)));
      expect(at(234, 22), isNot(const Color(0xFFF3EDE3)));
    });

    test('a hardcover has thicker boards, within a thin book', () {
      final hardcover = _painter(SpineFinish.hardcover);
      final plain = _painter(SpineFinish.plain);
      expect(hardcover.board(30), greaterThan(plain.board(30)));
      expect(hardcover.board(8), lessThanOrEqualTo(2));
    });

    test('the shine moves the gold, and asks for a repaint', () async {
      final shine = ValueNotifier<double>(0.2);
      addTearDown(shine.dispose);
      final painter = _painter(SpineFinish.foil, shine: shine);
      final before = await _pixels(painter);
      var repaints = 0;
      void count() => repaints++;
      painter.addListener(count);

      shine.value = 0.8;

      expect(repaints, 1);
      expect(await _pixels(painter), isNot(before));
      painter.removeListener(count);
    });

    test('repaints when the finish changes', () {
      expect(
        _painter(SpineFinish.cloth)
            .shouldRepaint(_painter(SpineFinish.leather)),
        isTrue,
      );
    });
  });

  group('which finish a book wears', () {
    Future<SpineFinish> resolve(
      WidgetTester tester,
      Book book, {
      bool unlocked = true,
      SpineFinish? pile,
    }) async {
      late SpineFinish finish;
      await tester.pumpWidget(
        SpineFinishScope(
          unlocked: unlocked,
          piles: {'main': ?pile},
          child: Builder(
            builder: (context) {
              finish = SpineFinishScope.of(context, book);
              return const SizedBox();
            },
          ),
        ),
      );
      return finish;
    }

    testWidgets('its own, then its pile, then plain', (tester) async {
      const cloth = SpineFinish.cloth;
      const foil = SpineFinish.foil;
      expect(await resolve(tester, _book()), SpineFinish.plain);
      expect(await resolve(tester, _book(), pile: foil), foil);
      expect(await resolve(tester, _book(finish: cloth), pile: foil), cloth);
      expect(
        await resolve(tester, _book(finish: SpineFinish.plain), pile: foil),
        SpineFinish.plain,
      );
    });

    testWidgets('none without Lifetime, for a wish, or under a photo', (
      tester,
    ) async {
      const foil = SpineFinish.foil;
      expect(
        await resolve(tester, _book(finish: foil), unlocked: false),
        SpineFinish.plain,
      );
      expect(
        await resolve(tester, _book(finish: foil, status: BookStatus.wish)),
        SpineFinish.plain,
      );
      expect(
        await resolve(tester, _book(finish: foil, photo: 'spine.png')),
        SpineFinish.plain,
      );
    });
  });

  group('shine', () {
    double? shineOf(WidgetTester tester) =>
        (tester
                    .widget<CustomPaint>(
                      find.descendant(
                        of: find.byType(BookSpine),
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as BoundSpinePainter)
            .shine
            ?.value;

    Widget spine({
      Offset offset = Offset.zero,
      double angle = 0,
      double turn = 0,
      bool still = false,
      bool detailed = true,
      SpineFinish finish = SpineFinish.foil,
    }) => MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: child!,
      ),
      home: Center(
        child: Transform.translate(
          offset: offset,
          child: Transform.rotate(
            angle: angle,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(turn),
              child: BookSpine(
                book: _book(),
                finish: finish,
                detailed: detailed,
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('follows the spine as it slides, tilts and turns', (
      tester,
    ) async {
      await tester.pumpWidget(spine());
      await tester.pumpAndSettle();
      final rest = shineOf(tester)!;

      for (final moved in [
        spine(offset: const Offset(0, 40)),
        spine(angle: 0.05),
        spine(turn: 0.1),
      ]) {
        await tester.pumpWidget(moved);
        await tester.pumpAndSettle();
        expect(shineOf(tester), isNot(closeTo(rest, 0.01)));
        await tester.pumpWidget(spine());
        await tester.pumpAndSettle();
        expect(shineOf(tester), closeTo(rest, 1e-9));
      }
    });

    testWidgets('comes to rest when the spine does', (tester) async {
      await tester.pumpWidget(spine());
      await tester.pumpAndSettle();

      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('stays put under reduce motion, far away and off foil', (
      tester,
    ) async {
      for (final widget in [
        spine(still: true),
        spine(detailed: false),
        spine(finish: SpineFinish.leather),
      ]) {
        await tester.pumpWidget(widget);
        await tester.pumpAndSettle();
        expect(find.byType(SpineShine), findsNothing);
        expect(shineOf(tester), isNull);
      }
    });

    test('has no answer for a spine that is not laid out on screen', () {
      expect(SpineShine.of(Matrix4.zero(), _size), isNull);
    });

    test('does not jump when a tumbling spine passes half a turn', () {
      const step = 0.001;
      const pi = 3.141592653589793;
      final before = SpineShine.of(Matrix4.rotationZ(pi - step), Size.zero);
      expect(before, isNotNull);
      final at = [
        for (final angle in [pi - step, pi + step])
          SpineShine.of(Matrix4.rotationZ(angle), _size)!,
      ];
      expect(at.first, closeTo(at.last, 0.05));
    });
  });
}
