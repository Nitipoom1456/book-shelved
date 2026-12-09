import 'package:material_ui/material_ui.dart';

class SheetPage<T> extends Page<T> {
  const new({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) {
    return ModalBottomSheetRoute<T>(
      settings: this,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => child,
    );
  }
}
