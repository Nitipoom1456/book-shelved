import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/paywall/more_piles_dialog.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_kind_mark.dart';
import 'package:material_ui/material_ui.dart';

class NewPileSheet extends StatefulWidget {
  const new({required this.cubit, super.key});

  final PilesCubit cubit;

  static Future<Pile?> show(BuildContext context, PilesCubit cubit) async {
    if (!cubit.canCreateAny) {
      await showMorePilesDialog(context);
      return null;
    }
    return await showModalBottomSheet<Pile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NewPileSheet(cubit: cubit),
    );
  }

  @override
  State<NewPileSheet> createState() => _NewPileSheetState();
}

class _NewPileSheetState extends State<NewPileSheet> {
  final _name = TextEditingController();
  PileKind _kind = PileKind.dong;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_name.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    final pile = await widget.cubit.create(_name.text, _kind);
    if (!mounted) return;
    if (pile == null) return setState(() => _saving = false);
    Navigator.of(context).pop(pile);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final radius = AppRadii.of(context).xl;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: GlassSurface(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.screenMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: spacing.lg,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.pilesNewPile,
                    style: typography.displayTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                TextField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.newPileName),
                  onSubmitted: (_) => _create(),
                ),
                Text(
                  l10n.newPileKind,
                  style: typography.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                for (final (kind, title, hint) in [
                  (PileKind.dong, l10n.newPileBought, l10n.newPileBoughtHint),
                  (PileKind.wish, l10n.newPileWanted, l10n.newPileWantedHint),
                ])
                  _KindOption(
                    kind: kind,
                    title: title,
                    hint: hint,
                    selected: _kind == kind,
                    onTap: () => setState(() => _kind = kind),
                  ),
                Text(
                  l10n.newPileKindNote,
                  style: typography.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                ListenableBuilder(
                  listenable: _name,
                  builder: (context, _) => FilledButton(
                    onPressed: _name.text.trim().isEmpty || _saving
                        ? null
                        : _create,
                    child: Text(l10n.newPileCreate),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KindOption extends StatelessWidget {
  const new({
    required this.kind,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final PileKind kind;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final radius = BorderRadius.circular(AppRadii.of(context).md);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.quick,
          curve: AppMotion.standardCurve,
          padding: EdgeInsets.all(spacing.md),
          decoration: BoxDecoration(
            color: selected ? colors.bgSurface : Colors.transparent,
            borderRadius: radius,
            border: Border.all(
              color: selected ? colors.accentPrimary : colors.borderSubtle,
              width: selected ? AppSizes.selectedRing : AppSizes.hairline,
            ),
          ),
          child: Row(
            spacing: spacing.md,
            children: [
              PileKindMark(kind: kind),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.body.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      hint,
                      style: typography.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
