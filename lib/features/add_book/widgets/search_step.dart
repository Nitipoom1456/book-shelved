import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/search/book_search_bloc.dart';
import 'package:book_shelved/features/add_book/widgets/step_header.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SearchStep extends StatelessWidget {
  const new({super.key});

  static const fieldKey = Key('add-book-search');
  static const scanKey = Key('add-book-scan');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final search = context.read<BookSearchBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l10n.addBookTitle),
        TextFormField(
          key: fieldKey,
          initialValue: switch (search.state) {
            BookSearchLoading(:final query) ||
            BookSearchResults(:final query) ||
            BookSearchEmpty(:final query) ||
            BookSearchError(:final query) => query,
            BookSearchIdle() => '',
          },
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.addBookSearchHint,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (query) => search.add(QueryChanged(query)),
        ),
        SizedBox(height: spacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: scanKey,
            onPressed: context.read<AddBookCubit>().openScanner,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.addBookScanIsbn),
          ),
        ),
        SizedBox(height: spacing.lg),
        const Expanded(child: _Results()),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<BookSearchBloc>().state;
    final cubit = context.read<AddBookCubit>();
    return switch (state) {
      BookSearchIdle() => _Message(
        text: l10n.addBookIdleHint,
        action: TextButton(
          onPressed: cubit.enterManually,
          child: Text(l10n.addBookManualEntry),
        ),
      ),
      BookSearchLoading() => Center(
        child: Semantics(
          label: l10n.addBookSearching,
          child: const CircularProgressIndicator.adaptive(),
        ),
      ),
      BookSearchEmpty(:final query) => _Message(
        text: l10n.addBookNoResults(query),
        detail: l10n.addBookNoResultsHint,
        action: FilledButton(
          onPressed: () => cubit.enterManually(title: query),
          child: Text(l10n.addBookManualEntryWithTitle(query)),
        ),
      ),
      BookSearchError(:final query) => _Message(
        text: l10n.addBookSearchError,
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.of(context).sm,
          children: [
            FilledButton(
              onPressed: () =>
                  context.read<BookSearchBloc>().add(QueryChanged(query)),
              child: Text(l10n.addBookTryAgain),
            ),
            TextButton(
              onPressed: () => cubit.enterManually(title: query),
              child: Text(l10n.addBookManualEntry),
            ),
          ],
        ),
      ),
      BookSearchResults(:final query, :final books) => ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: books.length + 1,
        itemBuilder: (context, index) => index < books.length
            ? _ResultTile(
                book: books[index],
                onTap: () => cubit.chooseResult(books[index]),
              )
            : _NotListed(onTap: () => cubit.enterManually(title: query)),
      ),
    };
  }
}

class _ResultTile extends StatelessWidget {
  const new({required this.book, required this.onTap});

  final CatalogBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final pages = book.pageCount;
    final details = [
      if (book.authors.isNotEmpty) book.authors.join(', '),
      if (pages != null) context.l10n.addBookPages(pages),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.of(context).sm),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.sm),
        child: Row(
          spacing: spacing.md,
          children: [
            CoverThumbnail(
              seed: book.googleBooksId ?? book.title,
              coverUrl: book.coverUrl,
              width: AppSizes.coverSmall,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: type.body.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotListed extends StatelessWidget {
  const new({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.of(context).lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            l10n.addBookNotListed,
            style: AppTypography.of(context).bodySecondary
                .copyWith(color: colors.textSecondary),
          ),
          TextButton(onPressed: onTap, child: Text(l10n.addBookManualEntry)),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const new({required this.text, required this.action, this.detail});

  final String text;
  final String? detail;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(top: spacing.xxl),
      child: Column(
        spacing: spacing.sm,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: type.body.copyWith(color: colors.textPrimary),
          ),
          if (detail case final detail?)
            Text(
              detail,
              textAlign: TextAlign.center,
              style: type.bodySecondary.copyWith(color: colors.textSecondary),
            ),
          SizedBox(height: spacing.sm),
          action,
        ],
      ),
    );
  }
}
