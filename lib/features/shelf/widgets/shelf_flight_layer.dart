import 'dart:ui';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:material_ui/material_ui.dart';

class ShelfFlightLayer extends StatefulWidget {
  const new({
    required this.book,
    required this.from,
    required this.to,
    required this.onDone,
    this.calm = false,
    super.key,
  });

  final Book book;
  final Rect from;
  final Rect to;
  final VoidCallback onDone;
  final bool calm;

  static Offset pathAt(Rect from, Rect to, double t) {
    final control =
        Offset.lerp(from.center, to.center, 0.5)! -
        const Offset(0, AppMotion.shelfFlightArc);
    final u = 1 - t;
    return from.center * (u * u) + control * (2 * u * t) + to.center * (t * t);
  }

  @override
  State<ShelfFlightLayer> createState() => _ShelfFlightLayerState();
}

class _ShelfFlightLayerState extends State<ShelfFlightLayer>
    with SingleTickerProviderStateMixin {
  late final _flight = AnimationController(
    vsync: this,
    duration: widget.calm ? AppMotion.standard : AppMotion.shelfFlight,
  );
  late final _t = CurvedAnimation(
    parent: _flight,
    curve: AppMotion.shelfFlightCurve,
  );

  @override
  void initState() {
    super.initState();
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
    _flight.forward().ignore();
  }

  @override
  void dispose() {
    _t.dispose();
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final cover = CoverThumbnail(
      seed: book.id,
      width: widget.from.width,
      coverUrl: book.coverUrl,
      coverPath: book.coverPath,
    );
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) {
          final t = widget.calm ? 0.0 : _t.value;
          final left = 1 - _flight.value;
          final center = ShelfFlightLayer.pathAt(widget.from, widget.to, t);
          final scale = lerpDouble(1, AppMotion.shelfFlightScale, t)!;
          final size = widget.from.size;
          return Stack(
            children: [
              Positioned(
                left: center.dx - size.width / 2,
                top: center.dy - size.height / 2,
                width: size.width,
                height: size.height,
                child: Opacity(
                  opacity: widget.calm ? left : (left / 0.2).clamp(0, 1),
                  child: Transform.scale(scale: scale, child: child),
                ),
              ),
            ],
          );
        },
        child: cover,
      ),
    );
  }
}
