import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/spine_finish_scope.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_label.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_sheet.dart';
import 'package:material_ui/material_ui.dart';

class SpineFinishRow extends StatelessWidget {
  const new({required this.book, this.age = 0, super.key});

  final Book book;
  final double age;

  static bool offeredFor(Book book) =>
      book.status != BookStatus.wish && book.spinePhoto == null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final finish = SpineFinishScope.of(context, book);
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.finishTitle),
        subtitle: Text(finish.label(l10n)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showBookFinishSheet(context, book, age: age),
      ),
    );
  }
}
