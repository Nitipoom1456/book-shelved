import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/covers/cover_frame.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Map<String, (Widget, double)> _covers = {
  'the detail cover': (
    BookCover(
      book: Book(
        id: 'b',
        title: 'Piranesi',
        authors: const [],
        status: BookStatus.dong,
        pileId: Pile.defaultId,
        addedAt: DateTime.utc(2026, 12, 23),
        spineColor: 0xFFFFFFFF,
      ),
      width: 200,
    ),
    AppRadii.standard.md,
  ),
  'the desk cover': (
    const CoverThumbnail(seed: 'b', width: 56),
    AppRadii.standard.sm,
  ),
};

void main() {
  for (final MapEntry(key: name, value: (cover, radius)) in _covers.entries) {
    testWidgets('$name has an edge in light mode only', (tester) async {
      Future<BoxDecoration> edgeIn(ThemeData theme) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Center(child: cover),
          ),
        );
        await tester.pumpAndSettle();
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(CoverFrame),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(box.position, DecorationPosition.foreground);
        return box.decoration as BoxDecoration;
      }

      final light = await edgeIn(AppTheme.light());
      expect(light.border!.top.color, AppColors.light.borderCover);
      expect(light.borderRadius, BorderRadius.circular(radius));

      final dark = await edgeIn(AppTheme.dark());
      expect(dark.border!.top.color.a, 0);
    });
  }
}
