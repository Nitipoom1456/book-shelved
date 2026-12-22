import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/monthly_summary/monthly_stats.dart';

extension MonthlyCopy on AppLocalizations {
  String monthlyTitleOf(MonthlyStats stats) =>
      monthlyTitle(monthlyMonth('${stats.month.month}'));

  String monthlyBodyOf(MonthlyStats stats) {
    final shorter = stats.shorterCentimeters;
    final shrank = shorter > 0 || stats.added == 0;
    final facts = shrank
        ? [
            if (stats.finished > 0) monthlyFinished(stats.finished),
            if (shorter > 0) monthlyShorter(shorter),
          ]
        : [
            monthlyJoined(stats.added),
            if (stats.finished > 0) monthlyAlsoFinished(stats.finished),
          ];
    return monthlyBody(
      facts.join(monthlyFactSeparator),
      shrank ? monthlyShrankTag : monthlyGrewTag,
    );
  }
}
