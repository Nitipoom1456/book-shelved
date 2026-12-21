import 'dart:math' as math;

import 'package:book_shelved/core/design_system/spine/stable_seed.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class ScatterParticles extends ChangeNotifier {
  final _dust = <_Mote>[];
  final _pages = <_Page>[];
  int _pagesLeft = AppMotion.smashPagesMax;

  bool get isEmpty => _dust.isEmpty && _pages.isEmpty;

  int get dustCount => _dust.length;

  int get pageCount => _pages.length;

  void reset() {
    _dust.clear();
    _pages.clear();
    _pagesLeft = AppMotion.smashPagesMax;
    notifyListeners();
  }

  void puff(
    String id,
    Offset at, {
    required double age,
    required double strength,
  }) {
    final random = math.Random(StableSeed.hash(id, salt: _dustSalt));
    final count =
        (AppMotion.smashDustPerLanding * (0.2 + 0.8 * age.clamp(0, 1))).round();
    for (var i = 0; i < count; i++) {
      if (_dust.length >= AppMotion.smashDustMax) break;
      final side = random.nextBool() ? 1 : -1;
      _dust.add(
        _Mote(
          position: at,
          velocity: Offset(
            side *
                AppMotion.smashDustSpread *
                (0.3 + 0.7 * random.nextDouble()) *
                (0.5 + 0.5 * strength),
            -AppMotion.smashDustSpread * 0.4 * random.nextDouble(),
          ),
          radius:
              AppMotion.smashDustRadius *
              (0.6 + 0.8 * random.nextDouble()) *
              (0.6 + 0.4 * age.clamp(0, 1)),
        ),
      );
    }
    notifyListeners();
  }

  void flutter(String id, Offset at) {
    if (_pagesLeft <= 0) return;
    _pagesLeft--;
    final random = math.Random(StableSeed.hash(id, salt: _pageSalt));
    _pages.add(
      _Page(
        origin: at + Offset((random.nextDouble() - 0.5) * 24, 0),
        phase: random.nextDouble() * 2 * math.pi,
        side: random.nextBool() ? 1 : -1,
      ),
    );
    notifyListeners();
  }

  void advance(Duration elapsed) {
    if (isEmpty) return;
    final dt = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    for (final mote in _dust) {
      mote
        ..age += dt
        ..position += mote.velocity * dt
        ..velocity *= math.max(0, 1 - _dustDrag * dt);
    }
    _dust.removeWhere((mote) => mote.progress >= 1);
    for (final page in _pages) {
      page
        ..age += dt
        ..fall += (AppMotion.smashPageFall - page.fall) * _pageEase * dt
        ..drop += page.fall * dt;
    }
    _pages.removeWhere((page) => page.progress >= 1);
    notifyListeners();
  }

  void paint(Canvas canvas, {required Color dust, required Color page}) {
    final paint = Paint();
    for (final mote in _dust) {
      final p = mote.progress;
      paint.color = dust.withValues(alpha: dust.a * 0.5 * (1 - p) * (1 - p));
      canvas.drawCircle(mote.position, mote.radius * (1 + 1.5 * p), paint);
    }
    for (final sheet in _pages) {
      final t = sheet.age;
      final sway = math.sin(
        2 * math.pi * AppMotion.smashPageHertz * t + sheet.phase,
      );
      final center =
          sheet.origin +
          Offset(sheet.side * AppMotion.smashPageSway * sway, sheet.drop);
      final fade = sheet.progress < 0.7 ? 1.0 : (1 - sheet.progress) / 0.3;
      paint.color = page.withValues(alpha: page.a * fade);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(0.6 * sway)
        ..scale(1, 0.35 + 0.65 * math.cos(t * 5 + sheet.phase).abs())
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: AppSizes.scatterPageWidth,
            height: AppSizes.scatterPageHeight,
          ),
          paint,
        )
        ..restore();
    }
  }

  static const _dustSalt = 0xd057;
  static const _pageSalt = 0x9a6e;
  static const _dustDrag = 4.0;
  static const _pageEase = 3.0;
  static const _pageLift = -160.0;
}

class _Mote {
  new({required this.position, required this.velocity, required this.radius});

  Offset position;
  Offset velocity;
  final double radius;
  double age = 0;

  double get progress =>
      age /
      (AppMotion.smashDustLife.inMicroseconds / Duration.microsecondsPerSecond);
}

class _Page {
  new({required this.origin, required this.phase, required this.side});

  final Offset origin;
  final double phase;
  final int side;
  double age = 0;
  double fall = ScatterParticles._pageLift;
  double drop = 0;

  double get progress =>
      age /
      (AppMotion.smashPageLife.inMicroseconds / Duration.microsecondsPerSecond);
}

class ScatterParticlesPainter extends CustomPainter {
  new(
    this.particles, {
    required this.origin,
    required this.dust,
    required this.page,
  }) : super(repaint: particles);

  final ScatterParticles particles;
  final Offset origin;
  final Color dust;
  final Color page;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(-origin.dx, -origin.dy);
    particles.paint(canvas, dust: dust, page: page);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ScatterParticlesPainter oldDelegate) =>
      oldDelegate.origin != origin ||
      oldDelegate.dust != dust ||
      oldDelegate.page != page;
}
