import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/move_in_cubit.dart';
import 'package:book_shelved/features/account/move_in_stage.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

typedef _Content = (Widget words, List<Widget> actions);

class MoveInSheet extends StatefulWidget {
  const new({required this.books, super.key});

  final List<Book> books;

  static Future<void> show(BuildContext context, List<Book> books) {
    final cubit = context.read<MoveInCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => BlocProvider.value(
        value: cubit,
        child: MoveInSheet(books: books),
      ),
    );
  }

  @override
  State<MoveInSheet> createState() => _MoveInSheetState();
}

class _MoveInSheetState extends State<MoveInSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(vsync: this);
  bool _merging = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow(context.read<MoveInCubit>().state);
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  void _follow(MoveInState state) {
    final moveIn = state.moveIn;
    if (moveIn == null) return;
    final target = moveIn.sent / moveIn.total;
    if (AppMotion.reduceMotion(context)) {
      _rise.value = target;
    } else if (target > _rise.value) {
      _rise.animateTo(target, duration: AppMotion.moveIn).ignore();
    }
  }

  void _answer({required bool merge}) {
    context.read<MoveInCubit>().answer(merge: merge).ignore();
    if (!merge) return Navigator.of(context).pop();
    setState(() => _merging = true);
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final radius = AppRadii.of(context).xl;
    return BlocConsumer<MoveInCubit, MoveInState>(
      listener: (context, state) {
        if (state.status == SyncStatus.off) return Navigator.of(context).pop();
        _follow(state);
      },
      builder: (context, state) => GlassSurface(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.all(spacing.screenMargin),
            child: AnimatedBuilder(
              animation: _rise,
              builder: (context, _) {
                final (words, actions) = switch (state) {
                  (moveIn: null, status: _) when !_merging => _question(
                    context,
                  ),
                  _ when _rise.value >= 1 => _done(context),
                  _ => _moving(context, state.status),
                };
                final content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing.lg,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: spacing.lg,
                          children: [
                            MoveInStage(
                              books: widget.books,
                              progress: _rise.value,
                            ),
                            words,
                          ],
                        ),
                      ),
                    ),
                    ...actions,
                  ],
                );
                if (AppMotion.reduceMotion(context)) return content;
                return AnimatedSize(
                  duration: AppMotion.standard,
                  curve: AppMotion.standardCurve,
                  alignment: Alignment.topCenter,
                  child: content,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  _Content _question(BuildContext context) {
    final l10n = context.l10n;
    final words = _Words(
      title: l10n.moveInAskTitle,
      body: l10n.moveInAskBody(widget.books.length),
    );
    return (
      words,
      [
        FilledButton(
          onPressed: () => _answer(merge: true),
          child: Text(l10n.moveInMerge),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.of(context).textPrimary,
          ),
          onPressed: () => _answer(merge: false),
          child: Text(l10n.moveInKeep),
        ),
      ],
    );
  }

  _Content _moving(BuildContext context, SyncStatus status) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final words = _Words(
      title: l10n.moveInTitle,
      body: switch (status) {
        SyncStatus.offline => l10n.moveInOffline,
        SyncStatus.failed => l10n.moveInFailed,
        _ => l10n.moveInBody,
      },
    );
    return (
      words,
      [
        LinearProgressIndicator(
          value: _rise.value,
          color: colors.accentPickle,
          backgroundColor: colors.borderSubtle,
          borderRadius: BorderRadius.circular(AppRadii.of(context).full),
          semanticsLabel: l10n.moveInTitle,
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.moveInHide),
        ),
      ],
    );
  }

  _Content _done(BuildContext context) {
    final l10n = context.l10n;
    final words = _Words(
      title: l10n.moveInDoneTitle,
      body: l10n.moveInDoneBody(widget.books.length),
    );
    return (
      words,
      [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.moveInDone),
        ),
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const new({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.of(context).sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: typography.displayTitle.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          Text(
            body,
            style: typography.body.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
