import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/add_book/widgets/duplicate_sheet.dart';
import 'package:book_shelved/features/book_detail/widgets/bought_sheet.dart';
import 'package:material_ui/material_ui.dart';

extension BringBack on BookRepository {
  Future<Book> bringBack(Book book) => book.status == BookStatus.finished
      ? readAgain(book.id)
      : changeStatus(book.id, BookStatus.dong);
}

Future<DuplicateChoice?> resolveDuplicate(
  BuildContext context, {
  required Book book,
  required List<Pile> piles,
  required Future<bool> Function() returnToPile,
  required Future<bool> Function(Purchase purchase) buy,
  Purchase? initial,
}) async {
  var failed = false;
  while (true) {
    final choice = await showDuplicateSheet(
      context,
      book: book,
      piles: piles,
      failed: failed,
    );
    if (!context.mounted) return null;
    switch (choice) {
      case null || DuplicateChoice.anotherCopy || DuplicateChoice.goTo:
        return choice;
      case DuplicateChoice.backToPile:
        if (await returnToPile()) return choice;
      case DuplicateChoice.bought:
        final purchase = await showBoughtSheet(
          context,
          piles: [
            for (final pile in piles)
              if (pile.kind == PileKind.dong) pile,
          ],
          today: DateTime.now(),
          initial: initial,
        );
        if (purchase == null) return null;
        if (await buy(purchase)) return choice;
    }
    if (!context.mounted) return null;
    failed = true;
  }
}
