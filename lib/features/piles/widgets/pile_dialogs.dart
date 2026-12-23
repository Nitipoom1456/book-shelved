import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/pile_label.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

enum _PileAction { rename, finish, delete, manage }

Future<void> showPileMenu(
  BuildContext context,
  Pile pile, {
  bool manage = true,
}) async {
  final l10n = context.l10n;
  final cubit = context.read<PilesCubit>();
  final action = await showAppActionSheet<_PileAction>(
    context,
    title: pile.label(l10n),
    actions: [
      AppSheetAction(label: l10n.pilesRename, value: _PileAction.rename),
      if (pile.kind == PileKind.dong)
        AppSheetAction(label: l10n.finishTitle, value: _PileAction.finish),
      if (!pile.isDefault)
        AppSheetAction(label: l10n.pilesDelete, value: _PileAction.delete),
      if (manage)
        AppSheetAction(label: l10n.pilesManage, value: _PileAction.manage),
    ],
  );
  if (!context.mounted) return;
  switch (action) {
    case _PileAction.rename:
      await renamePile(context, cubit, pile);
    case _PileAction.finish:
      await showPileFinishSheet(context, pile);
    case _PileAction.delete:
      await deletePile(context, cubit, pile);
    case _PileAction.manage:
      await context.push<void>('/piles');
    case null:
      return;
  }
}

Future<void> renamePile(
  BuildContext context,
  PilesCubit cubit,
  Pile pile,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (context) => _RenameDialog(initial: pile.label(context.l10n)),
  );
  if (!context.mounted || name == null) return;
  final trimmed = name.trim();
  if (trimmed.isEmpty || trimmed == pile.label(context.l10n)) return;
  await cubit.rename(pile.id, name);
}

Future<void> deletePile(
  BuildContext context,
  PilesCubit cubit,
  Pile pile,
) async {
  final l10n = context.l10n;
  final target = cubit.state.piles.firstWhere(
    (other) => other.id == pile.kind.defaultPileId,
    orElse: () => pile,
  );
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => _DeleteDialog(
      title: l10n.deletePileTitle(pile.label(l10n)),
      body: l10n.deletePileBody(
        cubit.state.countOf(pile.id),
        target.label(l10n),
      ),
    ),
  );
  if (confirmed ?? false) await cubit.delete(pile.id);
}

class _RenameDialog extends StatefulWidget {
  const new({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_name.text);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.renamePileTitle),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l10n.newPileName),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) => FilledButton(
            onPressed: _name.text.trim().isEmpty ? null : _save,
            child: Text(l10n.renamePileSave),
          ),
        ),
      ],
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  const new({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return AlertDialog(
      title: Text(title),
      content: Text(body),
      actionsPadding: EdgeInsets.all(spacing.lg),
      actions: [
        Row(
          spacing: spacing.md,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.deletePileKeep),
              ),
            ),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.stateDanger,
                  foregroundColor: colors.bgCanvas,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.deletePileConfirm),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
