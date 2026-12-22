import 'package:book_shelved/core/data/book.dart';
import 'package:material_ui/material_ui.dart';

class ShelfFlight {
  new({required this.shelve});

  final void Function(Book book, Rect from) shelve;
  final GlobalKey tabKey = GlobalKey(debugLabel: 'shelf-tab');
  final pulse = ValueNotifier<int>(0);
  final ringed = ValueNotifier<String?>(null);

  void ring(String bookId) {
    ringed.value = null;
    ringed.value = bookId;
  }

  void dispose() {
    pulse.dispose();
    ringed.dispose();
  }
}

class ShelfFlightScope extends InheritedWidget {
  const new({required this.flight, required super.child, super.key});

  final ShelfFlight flight;

  static ShelfFlight? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShelfFlightScope>()?.flight;

  @override
  bool updateShouldNotify(ShelfFlightScope oldWidget) =>
      flight != oldWidget.flight;
}
