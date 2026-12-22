import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/widgets/review_section.dart';
import 'package:material_ui/material_ui.dart';

typedef FinishReview = ({int? rating, String notes});

Future<FinishReview?> showFinishSheet(
  BuildContext context, {
  int? rating,
  String notes = '',
}) => showModalBottomSheet<FinishReview>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => FinishSheet(rating: rating, notes: notes),
);

class FinishSheet extends StatefulWidget {
  const new({super.key, this.rating, this.notes = ''});

  static const skipKey = Key('finish-sheet-skip');
  static const shelveKey = Key('finish-sheet-shelve');

  final int? rating;
  final String notes;

  @override
  State<FinishSheet> createState() => _FinishSheetState();
}

class _FinishSheetState extends State<FinishSheet> {
  late int? _rating = widget.rating;
  late final _notes = TextEditingController(text: widget.notes);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final navigator = Navigator.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: GlassSurface(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.of(context).xl),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.screenMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: spacing.lg,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: spacing.xs,
                  children: [
                    Semantics(
                      header: true,
                      namesRoute: true,
                      child: Text(
                        l10n.finishSheetTitle,
                        style: typography.displayTitle.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      l10n.finishSheetQuestion,
                      style: typography.body.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                StarRating(
                  rating: _rating,
                  onRate: (star) =>
                      setState(() => _rating = star == _rating ? null : star),
                ),
                TextField(
                  controller: _notes,
                  maxLines: 3,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: l10n.detailNotesHint),
                ),
                Row(
                  spacing: spacing.sm,
                  children: [
                    Expanded(
                      child: TextButton(
                        key: FinishSheet.skipKey,
                        onPressed: navigator.pop,
                        child: Text(l10n.finishSheetSkip),
                      ),
                    ),
                    Expanded(
                      child: FilledButton(
                        key: FinishSheet.shelveKey,
                        onPressed: () => navigator.pop<FinishReview>((
                          rating: _rating,
                          notes: _notes.text,
                        )),
                        child: Text(l10n.finishSheetShelve),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
