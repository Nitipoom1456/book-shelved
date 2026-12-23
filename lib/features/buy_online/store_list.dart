import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:book_shelved/features/buy_online/store_region_label.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

bool sellsOnline(BuildContext context) =>
    context.read<Bookstores>().stores.isNotEmpty;

Future<void> openStore(BuildContext context, BookStore store, Book book) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l10n.buyOnlineOpenFailed(store.name);
  if (await context.read<Bookstores>().open(store.linkFor(book))) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failed)));
}

Future<void> showBuyOnlineSheet(BuildContext context, Book book) async {
  final store = await showModalBottomSheet<BookStore>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _BuyOnlineSheet(),
  );
  if (store != null && context.mounted) await openStore(context, store, book);
}

class BuyOnlineSection extends StatelessWidget {
  const new({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final l10n = context.l10n;
    final stores = context.read<Bookstores>().byRegion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.of(context).sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.buyOnlineTitle.toUpperCase(),
            style: typography
                .labelCapsFor(Localizations.localeOf(context))
                .copyWith(color: colors.textSecondary),
          ),
        ),
        _StoreList(stores, onStore: (store) => openStore(context, store, book)),
        _StoreNotes(stores),
      ],
    );
  }
}

class _StoreList extends StatelessWidget {
  const new(this.stores, {required this.onStore});

  final List<BookStore> stores;
  final ValueChanged<BookStore> onStore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final store in stores)
              Semantics(
                hint: l10n.buyOnlineOpenStore(store.name),
                child: ListTile(
                  leading: _StoreMark(store.name),
                  title: Text(store.name),
                  subtitle: Text(store.region.label(l10n)),
                  trailing: Icon(
                    Icons.open_in_new_rounded,
                    color: colors.textTertiary,
                  ),
                  onTap: () => onStore(store),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StoreNotes extends StatelessWidget {
  const new(this.stores);

  final List<BookStore> stores;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = AppTypography.of(context).bodySecondary
        .copyWith(color: AppColors.of(context).textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.of(context).xs,
      children: [
        Text(l10n.buyOnlineHint, style: style),
        Text(l10n.buyOnlineDisclosure, style: style),
        if (stores.any((store) => store.paysAsAmazonAssociate))
          Text(l10n.buyOnlineAmazonDisclosure, style: style),
      ],
    );
  }
}

class _StoreMark extends StatelessWidget {
  const new(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.storeMark,
        height: AppSizes.storeMark,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.of(context).full),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Text(
          name.characters.first,
          style: AppTypography.of(context).bookTitle
              .copyWith(color: colors.textPrimary),
        ),
      ),
    );
  }
}

class _BuyOnlineSheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stores = context.read<Bookstores>().byRegion;
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final radius = AppRadii.of(context).xl;
    return GlassSurface(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.screenMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing.md,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.buyOnlineAgain,
                  style: typography.displayTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _StoreList(stores, onStore: Navigator.of(context).pop),
              _StoreNotes(stores),
            ],
          ),
        ),
      ),
    );
  }
}
