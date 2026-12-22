import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:book_shelved/features/book_detail/widgets/rise_in.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ReviewSection extends StatelessWidget {
  const new({required this.book, this.rise = false, super.key});

  final Book book;
  final bool rise;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context).sm;
    final label = typography
        .labelCapsFor(Localizations.localeOf(context))
        .copyWith(color: colors.textSecondary);
    Widget group(Duration delay, List<Widget> children) => RiseIn(
      enabled: rise,
      delay: delay,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: children,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        group(AppMotion.gongRatingDelay, [
          Text(l10n.detailRating.toUpperCase(), style: label),
          StarRating(
            rating: book.rating,
            onRate: context.read<BookDetailCubit>().rate,
          ),
        ]),
        group(AppMotion.gongNotesDelay, [
          Text(l10n.detailNotes.toUpperCase(), style: label),
          NotesField(notes: book.notes),
        ]),
      ],
    );
  }
}

class StarRating extends StatelessWidget {
  const new({required this.rating, required this.onRate, super.key});

  final int? rating;
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final current = rating ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var star = minRating; star <= maxRating; star++)
          IconButton(
            tooltip: l10n.detailRatingStars(star),
            isSelected: star == current,
            onPressed: () => onRate(star),
            icon: Icon(
              star <= current ? Icons.star_rounded : Icons.star_border_rounded,
              color: star <= current
                  ? colors.accentPrimary
                  : colors.textTertiary,
            ),
          ),
      ],
    );
  }
}

class NotesField extends StatefulWidget {
  const new({required this.notes, super.key});

  final String? notes;

  @override
  State<NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<NotesField> {
  late final _controller = TextEditingController(text: widget.notes);
  final _focus = FocusNode();
  late final BookDetailCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<BookDetailCubit>();
    _focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (!_focus.hasFocus) _cubit.saveNotes(_controller.text).ignore();
  }

  @override
  void didUpdateWidget(NotesField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notes != oldWidget.notes && !_focus.hasFocus) {
      _controller.text = widget.notes ?? '';
    }
  }

  @override
  void dispose() {
    _cubit.saveNotes(_controller.text).ignore();
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      minLines: 3,
      maxLines: null,
      textCapitalization: TextCapitalization.sentences,
      onTapOutside: (_) => _focus.unfocus(),
      decoration: InputDecoration(hintText: context.l10n.detailNotesHint),
    );
  }
}
