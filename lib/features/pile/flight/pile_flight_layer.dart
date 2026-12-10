import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/features/pile/flight/pile_flight.dart';
import 'package:material_ui/material_ui.dart';

class PileFlightLayer extends StatelessWidget {
  const new({
    required this.flight,
    required this.books,
    required this.ageOf,
    super.key,
  });

  final PileFlight flight;
  final List<Book> books;
  final double Function(Book book) ageOf;

  @override
  Widget build(BuildContext context) {
    final baseLength = SpineMetrics.baseLengthFor(
      MediaQuery.sizeOf(context).width,
    );
    final byId = {for (final book in books) book.id: book};
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          flight.measure(
            constraints.biggest,
            reach: baseLength * SpineMetrics.maxLengthFactor / 2,
          );
          return ListenableBuilder(
            listenable: flight,
            builder: (context, _) => Stack(
              children: [
                for (final id in flight.ids)
                  if (byId[id] case final book?)
                    _spine(book, flight.poseOf(id), baseLength),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _spine(Book book, ({Offset center, double angle}) pose, double base) {
    final size = SpineMetrics.size(book, baseLength: base);
    return Positioned(
      key: ValueKey(book.id),
      left: pose.center.dx - size.width / 2,
      top: pose.center.dy - size.height / 2,
      width: size.width,
      height: size.height,
      child: Transform.rotate(
        angle: pose.angle,
        child: HeroMode(
          enabled: false,
          child: BookSpine(book: book, baseLength: base, age: ageOf(book)),
        ),
      ),
    );
  }
}
