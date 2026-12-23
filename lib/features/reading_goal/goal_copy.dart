import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/l10n/l10n.dart';

extension GoalCopy on AppLocalizations {
  String goalAmount(GoalKind kind, int amount) => switch (kind) {
    GoalKind.books => goalBooks(amount),
    GoalKind.height => goalCentimeters(amount),
  };
}
