import 'dart:math' as math;

import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/reading_goal/goal_copy.dart';
import 'package:book_shelved/features/reading_goal/goal_progress.dart';
import 'package:book_shelved/features/reading_goal/pile_history.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

class GoalChart extends StatefulWidget {
  const new({required this.progress, required this.points, super.key});

  static const plotKey = Key('goal-chart');

  final GoalProgress progress;
  final List<PilePoint> points;

  @override
  State<GoalChart> createState() => _GoalChartState();
}

class _GoalChartState extends State<GoalChart> {
  DateTime? _picked;

  List<PilePoint> get _points => widget.points;

  int get _index {
    final picked = _picked;
    if (picked == null) return _points.length - 1;
    var nearest = 0;
    for (var i = 1; i < _points.length; i++) {
      if (_away(i, picked) <= _away(nearest, picked)) nearest = i;
    }
    return nearest;
  }

  int _away(int index, DateTime day) =>
      CalendarDay.between(_points[index].day, day).abs();

  void _pick(int index) =>
      setState(() => _picked = _points[index.clamp(0, _points.length - 1)].day);

  void _pickAt(double x, ChartScale scale) =>
      setState(() => _picked = scale.dayAt(x));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final typography = AppTypography.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progress = widget.progress;
    final plan = progress.goal.plan;
    final short = DateFormat.MMMd(locale);
    String amount(int value) => l10n.goalAmount(plan.kind, value);
    String when(DateTime day) {
      if (day == progress.today) return l10n.goalChartToday;
      final date = short.format(day);
      return day == CalendarDay.of(progress.goal.createdAt)
          ? l10n.goalChartStart(date)
          : l10n.goalChartWeek(date);
    }

    String say(int index) =>
        '${when(_points[index].day)}, ${amount(_points[index].amount)}';

    final index = _index;
    final summary = l10n.goalChartSummary(
      amount(_points.first.amount),
      short.format(_points.first.day),
      amount(progress.now),
      amount(progress.target),
      DateFormat.yMMMd(locale).format(plan.dueOn),
    );
    final label = typography.labelMedium.copyWith(color: colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.sm,
      children: [
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                when(_points[index].day),
                style: typography.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              Text(
                amount(_points[index].amount),
                style: typography.bookTitle.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final scale = ChartScale(
              width: box.maxWidth,
              first: _points.first.day,
              last: plan.dueOn.isAfter(progress.today)
                  ? plan.dueOn
                  : progress.today,
              highest: [
                progress.target,
                for (final point in _points) point.amount,
              ].reduce(math.max),
            );
            return Semantics(
              container: true,
              label: '${l10n.goalChart}. $summary',
              value: say(index),
              increasedValue: index < _points.length - 1
                  ? say(index + 1)
                  : null,
              decreasedValue: index > 0 ? say(index - 1) : null,
              onIncrease: index < _points.length - 1
                  ? () => _pick(index + 1)
                  : null,
              onDecrease: index > 0 ? () => _pick(index - 1) : null,
              child: GestureDetector(
                key: GoalChart.plotKey,
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapDown: (touch) => _pickAt(touch.localPosition.dx, scale),
                onHorizontalDragUpdate: (touch) =>
                    _pickAt(touch.localPosition.dx, scale),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: AppMotion.reduceMotion(context) ? 1 : 0,
                    end: 1,
                  ),
                  duration: AppMotion.goalChart,
                  curve: AppMotion.goalChartCurve,
                  builder: (context, drawn, _) => CustomPaint(
                    size: const Size(double.infinity, AppSizes.goalChart),
                    painter: _ChartPainter(
                      points: _points,
                      scale: scale,
                      picked: index,
                      target: progress.target,
                      due: plan.dueOn,
                      drawn: drawn,
                      targetLabel: l10n.goalChartTarget(
                        amount(progress.target),
                      ),
                      firstLabel: short.format(_points.first.day),
                      dueLabel: short.format(plan.dueOn),
                      label: label,
                      gap: spacing.xs,
                      textScaler: MediaQuery.textScalerOf(context),
                      line: colors.textPrimary,
                      dot: colors.accentPrimary,
                      surface: colors.bgCanvas,
                      grid: colors.borderSubtle,
                      reference: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class ChartScale {
  const new({
    required this.width,
    required this.first,
    required this.last,
    required this.highest,
  });

  static const double _inset = AppSizes.goalChartDot + AppSizes.goalChartLine;

  final double width;
  final DateTime first;
  final DateTime last;
  final int highest;

  int get _days => math.max(1, CalendarDay.between(first, last));

  double x(DateTime day) =>
      _inset + (width - _inset * 2) * CalendarDay.between(first, day) / _days;

  DateTime dayAt(double x) {
    final share = ((x - _inset) / (width - _inset * 2)).clamp(0.0, 1.0);
    return CalendarDay.add(first, (share * _days).round());
  }

  double y(num amount, double height) =>
      height - (height - _inset) * amount / math.max(1, highest);
}

class _ChartPainter extends CustomPainter {
  const new({
    required this.points,
    required this.scale,
    required this.picked,
    required this.target,
    required this.due,
    required this.drawn,
    required this.targetLabel,
    required this.firstLabel,
    required this.dueLabel,
    required this.label,
    required this.gap,
    required this.textScaler,
    required this.line,
    required this.dot,
    required this.surface,
    required this.grid,
    required this.reference,
  });

  final List<PilePoint> points;
  final ChartScale scale;
  final int picked;
  final int target;
  final DateTime due;
  final double drawn;
  final String targetLabel;
  final String firstLabel;
  final String dueLabel;
  final TextStyle label;
  final double gap;
  final TextScaler textScaler;
  final Color line;
  final Color dot;
  final Color surface;
  final Color grid;
  final Color reference;

  TextPainter _text(String text, double width) => TextPainter(
    text: TextSpan(text: text, style: label),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: width);

  @override
  void paint(Canvas canvas, Size size) {
    final dueText = _text(dueLabel, size.width);
    final height = size.height - dueText.height - gap;
    final hairline = Paint()
      ..color = grid
      ..strokeWidth = AppSizes.hairline;
    final dueX = scale.x(due);
    canvas
      ..drawLine(Offset(0, height), Offset(size.width, height), hairline)
      ..drawLine(Offset(dueX, 0), Offset(dueX, height), hairline);

    final spots = [
      for (final point in points)
        Offset(scale.x(point.day), scale.y(point.amount, height)),
    ];
    _paintTarget(canvas, size, height);
    _paintPile(canvas, size, spots, height);
    _paintPicked(canvas, spots, height);

    final top = height + gap;
    final dueLeft = (dueX - dueText.width / 2)
        .clamp(0, math.max(0, size.width - dueText.width))
        .toDouble();
    dueText.paint(canvas, Offset(dueLeft, top));
    final firstText = _text(firstLabel, size.width);
    if (firstText.width + gap * 2 < dueLeft) {
      firstText.paint(canvas, Offset(0, top));
    }
    dueText.dispose();
    firstText.dispose();
  }

  void _paintTarget(Canvas canvas, Size size, double height) {
    final y = scale.y(target, height);
    final dash = Paint()
      ..color = reference
      ..strokeWidth = AppSizes.goalChartTarget;
    for (
      var x = 0.0;
      x < size.width;
      x += AppSizes.dashLength + AppSizes.dashGap
    ) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + AppSizes.dashLength, size.width), y),
        dash,
      );
    }
    final text = _text(targetLabel, size.width);
    final below = y + gap;
    text
      ..paint(
        canvas,
        Offset(
          0,
          below + text.height <= height ? below : y - gap - text.height,
        ),
      )
      ..dispose();
  }

  void _paintPile(Canvas canvas, Size size, List<Offset> spots, double height) {
    if (spots.length < 2) return;
    final path = Path()..addPolygon(spots, false);
    final area = Path.from(path)
      ..lineTo(spots.last.dx, height)
      ..lineTo(spots.first.dx, height)
      ..close();
    final reach = spots.first.dx + (spots.last.dx - spots.first.dx) * drawn;
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          0,
          -AppSizes.goalChartDot,
          drawn < 1 ? reach : size.width,
          size.height,
        ),
      )
      ..drawPath(
        area,
        Paint()..color = dot.withValues(alpha: AppColors.goalChartFill),
      )
      ..drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.goalChartLine
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  void _paintPicked(Canvas canvas, List<Offset> spots, double height) {
    if (drawn < 1) return;
    final spot = spots[picked];
    if (picked != spots.length - 1) {
      canvas.drawLine(
        Offset(spot.dx, 0),
        Offset(spot.dx, height),
        Paint()
          ..color = reference
          ..strokeWidth = AppSizes.hairline,
      );
    }
    canvas
      ..drawCircle(
        spot,
        AppSizes.goalChartDot + AppSizes.goalChartLine,
        Paint()..color = surface,
      )
      ..drawCircle(spot, AppSizes.goalChartDot, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
