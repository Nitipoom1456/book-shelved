import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/new_pile_sheet.dart';
import 'package:book_shelved/features/piles/widgets/pile_dialogs.dart';
import 'package:book_shelved/features/piles/widgets/pile_kind_mark.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PilesPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PilesCubit(piles: context.read(), entitlements: context.read()),
      child: const _PilesView(),
    );
  }
}

class _PilesView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pilesTitle)),
      body: ListView(
        padding: EdgeInsets.all(spacing.screenMargin),
        children: [
          for (final (kind, title) in [
            (PileKind.dong, l10n.pilesGroupDong),
            (PileKind.wish, l10n.pilesGroupWish),
          ]) ...[
            _Heading(title),
            SizedBox(height: spacing.sm),
            _Group(kind: kind),
            SizedBox(height: spacing.xl),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => NewPileSheet.show(
                context,
                context.read<PilesCubit>(),
              ).ignore(),
              icon: const Icon(Icons.add),
              label: Text(l10n.pilesNewPile),
            ),
          ),
          SizedBox(height: spacing.lg),
          Text(
            l10n.pilesFootnote,
            style: typography.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const new({required this.kind});

  final PileKind kind;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PilesCubit>().state;
    final piles = state.ofKind(kind);
    return GlassSurface(
      child: Material(
        type: MaterialType.transparency,
        child: ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) {
            final ids = [for (final pile in piles) pile.id];
            ids.insert(to, ids.removeAt(from));
            context.read<PilesCubit>().reorder(kind, ids).ignore();
          },
          children: [
            for (final (index, pile) in piles.indexed)
              _Row(
                key: ValueKey(pile.id),
                pile: pile,
                index: index,
                count: state.countOf(pile.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const new({
    required this.pile,
    required this.index,
    required this.count,
    super.key,
  });

  final Pile pile;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final books = l10n.pilesBookCount(count);
    final label = pile.label(l10n);
    return ListTile(
      leading: PileKindMark(kind: pile.kind),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        pile.isDefault ? '$books · ${l10n.pilesDefaultTag}' : books,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.pilesMore(label),
            onPressed: () => showPileMenu(context, pile, manage: false),
            icon: const Icon(Icons.more_horiz),
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_handle),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: AppTypography.of(context)
            .labelCapsFor(Localizations.localeOf(context))
            .copyWith(color: AppColors.of(context).textSecondary),
      ),
    );
  }
}
