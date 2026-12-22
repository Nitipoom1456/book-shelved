import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/features/add_book/add_book_cubit.dart';
import 'package:book_shelved/features/add_book/scan/camera_isbn_scanner.dart';
import 'package:book_shelved/features/add_book/search/book_search_bloc.dart';
import 'package:book_shelved/features/add_book/widgets/confirm_step.dart';
import 'package:book_shelved/features/add_book/widgets/duplicate_sheet.dart';
import 'package:book_shelved/features/add_book/widgets/manual_step.dart';
import 'package:book_shelved/features/add_book/widgets/scan_step.dart';
import 'package:book_shelved/features/add_book/widgets/search_step.dart';
import 'package:book_shelved/features/book_detail/widgets/bought_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AddBookPage extends StatelessWidget {
  const new({
    super.key,
    this.scanner = cameraIsbnScanner,
    this.pileId = Pile.defaultId,
  });

  final IsbnScannerBuilder scanner;
  final String pileId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => BookSearchBloc(context.read<BookCatalog>()),
        ),
        BlocProvider(
          create: (context) => AddBookCubit(
            books: context.read<BookRepository>(),
            piles: context.read<PileRepository>(),
            catalog: context.read<BookCatalog>(),
            covers: context.read<CoverPhotoStore>(),
            spineColors: context.read<SpineColorService>(),
            pileId: pileId,
          ),
        ),
      ],
      child: _AddBookSheet(scanner: scanner),
    );
  }
}

class _AddBookSheet extends StatelessWidget {
  const new({required this.scanner});

  final IsbnScannerBuilder scanner;

  static Future<void> _askAbout(BuildContext context, Book book) async {
    final cubit = context.read<AddBookCubit>();
    var failed = false;
    while (true) {
      final choice = await showDuplicateSheet(
        context,
        book: book,
        piles: cubit.state.allPiles,
        failed: failed,
      );
      if (!context.mounted) return;
      switch (choice) {
        case null:
          return cubit.keepDuplicate();
        case DuplicateChoice.anotherCopy:
          return await cubit.addAnotherCopy();
        case DuplicateChoice.goTo:
          return cubit.goToDuplicate();
        case DuplicateChoice.backToPile:
          if (await cubit.returnDuplicateToPile()) return;
        case DuplicateChoice.bought:
          final purchase = await showBoughtSheet(
            context,
            piles: [
              for (final pile in cubit.state.allPiles)
                if (pile.kind == PileKind.dong) pile,
            ],
            today: DateTime.now(),
            initial: (
              price: cubit.state.pricePaid,
              purchasedAt: cubit.state.purchasedAt,
              pileId: cubit.state.pileId,
            ),
          );
          if (purchase == null) return cubit.keepDuplicate();
          final moved = await cubit.buyDuplicate(
            price: purchase.price,
            purchasedAt: purchase.purchasedAt,
            pileId: purchase.pileId,
          );
          if (moved) return;
      }
      if (!context.mounted) return;
      failed = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final media = MediaQuery.of(context);
    final step = context.select<AddBookCubit, AddBookStep>((c) => c.state.step);
    return MultiBlocListener(
      listeners: [
        BlocListener<AddBookCubit, AddBookState>(
          listenWhen: (previous, current) =>
              previous.saveStatus != current.saveStatus &&
              current.saveStatus == SaveStatus.saved,
          listener: (context, state) => Navigator.of(context).pop(state.result),
        ),
        BlocListener<AddBookCubit, AddBookState>(
          listenWhen: (previous, current) =>
              previous.duplicate == null && current.duplicate != null,
          listener: (context, state) =>
              _askAbout(context, state.duplicate!).ignore(),
        ),
      ],
      child: PopScope(
        canPop: step == AddBookStep.search,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.read<AddBookCubit>().backToSearch();
        },
        child: SizedBox(
          height: media.size.height * AppSizes.sheetHeightFactor,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.screenMargin,
              0,
              spacing.screenMargin,
              media.viewInsets.bottom + media.padding.bottom + spacing.lg,
            ),
            child: AnimatedSwitcher(
              duration: AppMotion.standard,
              switchInCurve: AppMotion.enterCurve,
              switchOutCurve: AppMotion.exitCurve,
              child: KeyedSubtree(
                key: ValueKey(step),
                child: switch (step) {
                  AddBookStep.search => const SearchStep(),
                  AddBookStep.scan => ScanStep(scanner: scanner),
                  AddBookStep.confirm => const ConfirmStep(),
                  AddBookStep.manual => const ManualStep(),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
