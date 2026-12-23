import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/themes/readable_background.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_height.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:material_ui/material_ui.dart';

abstract final class PileCard {
  static const _anyDays = 2;
  static const _shade = 0.05;

  static Map<String, Object?> of({
    required AppLocalizations l10n,
    required bool unlocked,
    required List<Book> unread,
    required List<Book> pile,
  }) => {
    'unlocked': unlocked,
    'locked': l10n.widgetLocked,
    'lockedLink': WidgetLink.to(WidgetLink.paywall),
    'empty': l10n.pileEmptyTitle,
    'pileLink': WidgetLink.to(WidgetLink.pile),
    'dayZero': l10n.pileFocusDays(0),
    'dayOne': l10n.pileFocusDays(1),
    'dayOther': l10n.pileFocusDays(_anyDays).replaceFirst('$_anyDays', '#'),
    if (unlocked && unread.isNotEmpty) 'book': _book(longest(unread)),
    if (unlocked && pile.isNotEmpty)
      'pile': {
        'books': l10n.pileBookCount(pile.length),
        'height': HeightCounter.text(l10n, PileHeight.centimeters(pile)),
      },
  };

  static Book longest(List<Book> unread) =>
      unread.reduce((a, b) => Book.byDongAgeNewestFirst(a, b) > 0 ? a : b);

  static Map<String, Object?> _book(Book book) {
    final (:cover, :ink) = readable(SpineColors.of(book));
    return {
      'title': book.title,
      'color': cover.toARGB32(),
      'ink': ink.toARGB32(),
      'since': CalendarDay.key(CalendarDay.of(book.dongSince)),
      'link': WidgetLink.to(WidgetLink.book(book.id)),
    };
  }

  static ({Color cover, Color ink}) readable(Color cover) {
    final dark = AppColors.light.textPrimary;
    final light = AppColors.dark.textPrimary;
    if (contrastBetween(dark, cover) >= ReadableBackground.minContrast) {
      return (cover: cover, ink: dark);
    }
    var shade = 0.0;
    var shaded = cover;
    while (contrastBetween(light, shaded) < ReadableBackground.minContrast) {
      shade += _shade;
      shaded = Color.lerp(cover, dark, shade)!;
    }
    return (cover: shaded, ink: light);
  }
}
