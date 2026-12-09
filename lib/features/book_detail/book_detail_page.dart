import 'package:material_ui/material_ui.dart';

class BookDetailPage extends StatelessWidget {
  const new({required this.bookId, super.key});

  final String bookId;

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.shrink());
  }
}
