import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/widgets/purchase_fields.dart';
import 'package:book_shelved/features/reading_goal/goal_copy.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _monthsAhead = 3;
const _yearsAhead = 5;
const _longestTarget = 5;

class GoalForm extends StatefulWidget {
  const new({
    required this.now,
    required this.today,
    required this.plan,
    required this.locked,
    required this.onSave,
    super.key,
  });

  static const targetKey = Key('goal-target');
  static const dueKey = Key('goal-due');

  final PileMeasure now;
  final DateTime today;
  final GoalPlan? plan;
  final bool locked;
  final ValueChanged<GoalPlan>? onSave;

  @override
  State<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<GoalForm> {
  late GoalKind _kind = widget.plan?.kind ?? GoalKind.books;
  late DateTime _due = _firstDue();
  late final _target = TextEditingController(text: _suggested());

  int get _now => widget.now.amount(_kind);

  int? get _typed => int.tryParse(_target.text);

  bool get _tooHigh => switch (_typed) {
    final typed? => typed >= _now,
    null => false,
  };

  DateTime _firstDue() {
    final planned = widget.plan?.dueOn;
    final today = widget.today;
    return planned != null && !planned.isBefore(today)
        ? planned
        : DateTime(today.year, today.month + _monthsAhead, today.day);
  }

  String _suggested() {
    final plan = widget.plan;
    return plan != null && plan.kind == _kind && plan.target < _now
        ? '${plan.target}'
        : '${_now * 3 ~/ 4}';
  }

  void _pickKind(GoalKind kind) => setState(() {
    _kind = kind;
    _target.text = _suggested();
  });

  Future<void> _pickDue() async {
    final today = widget.today;
    final last = DateTime(today.year + _yearsAhead, today.month, today.day);
    final picked = await showAppDatePicker(
      context,
      initialDate: _due.isAfter(last) ? last : _due,
      firstDate: today,
      lastDate: last,
    );
    if (picked != null && mounted) setState(() => _due = picked);
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final now = l10n.goalAmount(_kind, _now);
    final typed = _typed;
    final onSave = widget.onSave;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.of(context).lg,
      children: [
        SegmentedButton<GoalKind>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            foregroundColor: colors.textPrimary,
            selectedBackgroundColor: colors.accentPrimary,
            selectedForegroundColor: colors.textOnAccent,
            side: BorderSide(color: colors.textTertiary),
          ),
          segments: [
            ButtonSegment(value: GoalKind.books, label: Text(l10n.goalByBooks)),
            ButtonSegment(
              value: GoalKind.height,
              label: Text(l10n.goalByHeight),
            ),
          ],
          selected: {_kind},
          onSelectionChanged: (kinds) => _pickKind(kinds.single),
        ),
        TextField(
          key: GoalForm.targetKey,
          controller: _target,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_longestTarget),
          ],
          decoration: InputDecoration(
            labelText: l10n.goalTarget,
            suffixText: switch (_kind) {
              GoalKind.books => l10n.goalUnitBooks,
              GoalKind.height => l10n.goalUnitCentimeters,
            },
            helperText: l10n.goalNow(now),
            errorText: _tooHigh ? l10n.goalTooHigh(now) : null,
            errorMaxLines: 2,
          ),
          onChanged: (_) => setState(() {}),
        ),
        PickerRow(
          key: GoalForm.dueKey,
          label: l10n.goalDue,
          value: DateFormat.yMMMd(
            Localizations.localeOf(context).toLanguageTag(),
          ).format(_due),
          onTap: _pickDue,
        ),
        FilledButton(
          onPressed: onSave == null || typed == null || _tooHigh
              ? null
              : () => onSave(GoalPlan(kind: _kind, target: typed, dueOn: _due)),
          child: Text(
            widget.locked ? l10n.goalSaveLocked : l10n.goalSave,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
