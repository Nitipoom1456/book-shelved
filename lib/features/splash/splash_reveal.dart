import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/features/splash/splash_timeline.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class SplashReveal extends ChangeNotifier {
  new({required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  SplashTimeline _timeline = SplashTimeline.grow(books: BrandMark.bookCount);
  Duration _elapsed = Duration.zero;
  bool _started = false;
  bool _done = false;

  SplashTimeline get timeline => _timeline;
  Duration get elapsed => _elapsed;
  bool get started => _started;
  bool get done => _done;

  double get chrome => _done ? 1 : _timeline.chrome(_elapsed);

  double get background => _done ? 1 : _timeline.background(_elapsed);

  bool get landed => _started && _timeline.landed(_elapsed);

  SplashRow row(int row) =>
      _done ? SplashTimeline.still : _timeline.row(row, _elapsed);

  void start(SplashTimeline timeline) {
    if (_started) return;
    _started = true;
    _timeline = timeline;
    _ticker.start().ignore();
    notifyListeners();
  }

  void _tick(Duration elapsed) {
    _elapsed = elapsed;
    if (_timeline.isDone(elapsed)) {
      _ticker.stop();
      _done = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class SplashRevealScope extends InheritedWidget {
  const new({required this.reveal, required super.child, super.key});

  final SplashReveal reveal;

  static SplashReveal? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SplashRevealScope>()?.reveal;

  @override
  bool updateShouldNotify(SplashRevealScope oldWidget) =>
      reveal != oldWidget.reveal;
}

class SplashChrome extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reveal = SplashRevealScope.maybeOf(context);
    if (reveal == null) return child;
    return ListenableBuilder(
      listenable: reveal,
      builder: (context, child) =>
          Opacity(opacity: reveal.chrome, child: child),
      child: child,
    );
  }
}

class SplashRise extends StatelessWidget {
  const new({required this.row, required this.child, super.key});

  final int row;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reveal = SplashRevealScope.maybeOf(context);
    if (reveal == null) return child;
    return ListenableBuilder(
      listenable: reveal,
      builder: (context, child) {
        final (:dy, :opacity) = reveal.row(row);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
      child: child,
    );
  }
}
