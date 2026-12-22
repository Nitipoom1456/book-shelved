import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:material_ui/material_ui.dart';

typedef Purchase = ({double? price, DateTime purchasedAt, String pileId});

Future<Purchase?> showBoughtSheet(
  BuildContext context, {
  required List<Pile> piles,
  required DateTime today,
  Purchase? initial,
}) => showModalBottomSheet<Purchase>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => BoughtSheet(piles: piles, today: today, initial: initial),
);

class BoughtSheet extends StatefulWidget {
  const new({
    required this.piles,
    required this.today,
    this.initial,
    super.key,
  });

  static const confirmKey = Key('bought-sheet-confirm');

  final List<Pile> piles;
  final DateTime today;
  final Purchase? initial;

  @override
  State<BoughtSheet> createState() => _BoughtSheetState();
}

class _BoughtSheetState extends State<BoughtSheet> {
  late double? _price = widget.initial?.price;
  late DateTime _purchasedAt = DateUtils.dateOnly(
    widget.initial?.purchasedAt ?? widget.today,
  );
  late String _pileId = [widget.initial?.pileId, Pile.defaultId].nonNulls
      .firstWhere(
        (id) => widget.piles.any((p) => p.id == id),
        orElse: () => widget.piles.first.id,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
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
                    l10n.boughtSheetTitle,
                    style: AppTypography.of(context).displayTitle
                        .copyWith(color: colors.textPrimary),
                  ),
                ),
                PurchaseFields(
                  price: _price,
                  onPriceChanged: (text) => _price = parsePrice(text),
                  purchasedAt: _purchasedAt,
                  onDateChanged: (date) =>
                      setState(() => _purchasedAt = DateUtils.dateOnly(date)),
                  pile: widget.piles.where((p) => p.id == _pileId).firstOrNull,
                  piles: widget.piles,
                  onPileChanged: (id) => setState(() => _pileId = id),
                ),
                FilledButton(
                  key: BoughtSheet.confirmKey,
                  onPressed: () => Navigator.of(context).pop<Purchase>((
                    price: _price,
                    purchasedAt: _purchasedAt,
                    pileId: _pileId,
                  )),
                  child: Text(l10n.addBookSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
