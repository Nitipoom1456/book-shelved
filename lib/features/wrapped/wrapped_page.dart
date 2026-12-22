import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/wrapped/widgets/wrapped_chrome.dart';
import 'package:book_shelved/features/wrapped/widgets/wrapped_player.dart';
import 'package:book_shelved/features/wrapped/wrapped_cubit.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class WrappedPage extends StatelessWidget {
  const new({required this.year, super.key});

  final int year;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = WrappedCubit(
          context.read<BookRepository>(),
          year: year,
          now: context.read<WrappedSeason>().now,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: Scaffold(
        body: BlocBuilder<WrappedCubit, WrappedState>(
          builder: (context, state) {
            final l10n = context.l10n;
            return switch ((state.status, state.stats)) {
              (WrappedStatus.ready, final stats?) when !stats.isEmpty =>
                WrappedPlayer(stats: stats),
              (WrappedStatus.ready, _) => _Message(
                year: year,
                title: l10n.wrappedEmptyTitle,
                body: l10n.wrappedEmptyBody('$year'),
              ),
              (WrappedStatus.failure, _) => _Message(
                year: year,
                title: l10n.wrappedLoadFailed,
              ),
              (WrappedStatus.loading, _) => ColoredBox(
                color: AppColors.of(context).bgSurface,
                child: const Center(
                  child: CircularProgressIndicator.adaptive(),
                ),
              ),
            };
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const new({required this.year, required this.title, this.body});

  final int year;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final body = this.body;
    return ColoredBox(
      color: colors.bgSurface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.lg,
            spacing.lg,
            spacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WrappedHeader(year: year, tint: colors.bgSurface),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.sm,
                    vertical: spacing.xxxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: spacing.md,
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
                      if (body != null)
                        Text(
                          body,
                          style: typography.body.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              WrappedPillButton(
                label: context.l10n.wrappedEmptyBack,
                tint: colors.bgSurface,
                onPressed: () => closeWrapped(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
