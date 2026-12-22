import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/wrapped/wrapped_cubit.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class WrappedArchivePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final season = context.read<WrappedSeason>();
    return BlocProvider(
      create: (context) {
        final cubit = WrappedArchiveCubit(
          context.read<BookRepository>(),
          openYear: season.openYear,
          now: season.now,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: const _Archive(),
    );
  }
}

class _Archive extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final state = context.watch<WrappedArchiveCubit>().state;
    final secondary = typography.bodySecondary.copyWith(
      color: colors.textSecondary,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.wrappedArchiveTitle)),
      body: switch (state.status) {
        WrappedStatus.loading => const Center(
          child: CircularProgressIndicator.adaptive(),
        ),
        WrappedStatus.failure => Center(
          child: Text(l10n.wrappedLoadFailed, style: secondary),
        ),
        WrappedStatus.ready => ListView(
          padding: EdgeInsets.all(spacing.screenMargin),
          children: [
            if (state.years.isEmpty)
              Text(l10n.wrappedArchiveEmpty, style: secondary)
            else ...[
              for (final year in state.years) ...[
                _YearRow(year: year, isNew: year.year == state.openYear),
                SizedBox(height: spacing.sm),
              ],
              SizedBox(height: spacing.sm),
              Text(l10n.wrappedArchiveFootnote, style: secondary),
            ],
          ],
        ),
      },
    );
  }
}

class _YearRow extends StatelessWidget {
  const new({required this.year, required this.isNew});

  final WrappedYear year;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          title: Text(
            '${year.year}',
            style: typography.bookTitle.copyWith(color: colors.textPrimary),
          ),
          subtitle: Text(l10n.wrappedArchiveRow(year.finished, year.added)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: spacing.sm,
            children: [
              if (isNew)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.accentPrimary,
                    borderRadius: BorderRadius.circular(
                      AppRadii.of(context).full,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.sm,
                      vertical: spacing.xs,
                    ),
                    child: Text(
                      l10n.wrappedArchiveNew,
                      style: typography.labelMedium.copyWith(
                        color: colors.textOnAccent,
                      ),
                    ),
                  ),
                ),
              Icon(Icons.chevron_right, color: colors.textTertiary),
            ],
          ),
          onTap: () => context.push('/wrapped/${year.year}'),
        ),
      ),
    );
  }
}
