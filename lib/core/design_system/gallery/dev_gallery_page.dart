import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

const _longThaiTitle =
    'ฆาตกรรมกลางกรุง · The Midnight Library ฉบับพิมพ์ครั้งที่สอง '
    'พร้อมบทส่งท้ายที่ยาวมากจนต้องตัดบรรทัด';

class DevGalleryPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design system')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(label: 'Light', theme: AppTheme.light()),
            _Section(label: 'Dark', theme: AppTheme.dark()),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const new({required this.label, required this.theme});

  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final colors = AppColors.of(context);
          final type = AppTypography.of(context);
          final spacing = AppSpacing.of(context);
          return ColoredBox(
            color: colors.bgCanvas,
            child: DefaultTextStyle(
              style: type.body.copyWith(color: colors.textPrimary),
              child: Padding(
                padding: EdgeInsets.all(spacing.screenMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: spacing.lg,
                  children: [
                    Text(label, style: type.displayTitle),
                    const _Heading('Color'),
                    const _Colors(),
                    const _Heading('Typography'),
                    const _Typography(),
                    const _Heading('Spacing'),
                    const _Spacing(),
                    const _Heading('Radii'),
                    const _Radii(),
                    const _Heading('Elevation'),
                    const _Elevation(),
                    const _Heading('Motion'),
                    const _Motion(),
                    const _Heading('Glass'),
                    const _Glass(),
                    const _Heading('Spine'),
                    _Spines(idPrefix: label),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.of(context);
    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.of(context).lg),
      child: Text(
        text.toUpperCase(),
        style: type
            .labelCapsFor(Localizations.localeOf(context))
            .copyWith(color: AppColors.of(context).textSecondary),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTypography.of(context).bodySecondary
          .copyWith(color: AppColors.of(context).textSecondary),
    );
  }
}

class _Name extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppTypography.of(context).labelMedium);
  }
}

class _TokenRow extends StatelessWidget {
  const new(this.name, this.children);

  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Wrap(
      spacing: spacing.md,
      runSpacing: spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 120),
          child: _Name(name),
        ),
        ...children,
      ],
    );
  }
}

String _hex(Color color) {
  final argb = color.toARGB32();
  final rgb = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final alpha = (color.a * 100).round();
  return alpha == 100
      ? '#${rgb.toUpperCase()}'
      : '#${rgb.toUpperCase()} $alpha%';
}

class _Colors extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radii = AppRadii.of(context);
    final spacing = AppSpacing.of(context);
    final swatches = {
      'color/bg/canvas': c.bgCanvas,
      'color/bg/surface': c.bgSurface,
      'color/bg/glass': c.bgGlass,
      'color/bg/glass-solid': c.bgGlassSolid,
      'color/bg/scrim': c.bgScrim,
      'color/border/subtle': c.borderSubtle,
      'color/border/glass': c.borderGlass,
      'color/text/primary': c.textPrimary,
      'color/text/secondary': c.textSecondary,
      'color/text/tertiary': c.textTertiary,
      'color/text/on-accent': c.textOnAccent,
      'color/accent/primary': c.accentPrimary,
      'color/accent/pickle': c.accentPickle,
      'color/state/danger': c.stateDanger,
      'color/brand/ci': c.brandCi,
      'color/brand/on-ci': c.brandOnCi,
    };
    return Wrap(
      spacing: spacing.md,
      runSpacing: spacing.md,
      children: [
        for (final MapEntry(key: name, value: color) in swatches.entries)
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.xs,
              children: [
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(radii.sm),
                    border: Border.all(color: c.borderSubtle),
                  ),
                ),
                _Name(name),
                _Caption(_hex(color)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Typography extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    final spacing = AppSpacing.of(context);
    final samples = [
      ('Display/Hero number', t.heroNumber, '214 days', 1),
      ('Display/Title', t.displayTitle, 'Dong Wrapped 2026', 1),
      ('Heading/Book title', t.bookTitle, _longThaiTitle, 2),
      (
        'Body/Regular',
        t.body,
        'ดองมาแล้ว 214 วัน — bought at the book fair, never opened.',
        3,
      ),
      ('Body/Secondary', t.bodySecondary, '432 pages · ฿395 · Oct 2026', 2),
      ('Label/Medium', t.labelMedium, 'Start reading · เริ่มอ่าน', 1),
      (
        'Label/Caps',
        t.labelCapsFor(Localizations.localeOf(context)),
        'ON YOUR DESK',
        1,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing.md,
      children: [
        for (final (name, style, sample, maxLines) in samples)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing.xs,
            children: [
              _Caption(name),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  sample,
                  style: style,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Spacing extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final s = AppSpacing.of(context);
    final accent = AppColors.of(context).accentPrimary;
    final steps = {
      'spacing/xs': s.xs,
      'spacing/sm': s.sm,
      'spacing/md': s.md,
      'spacing/lg': s.lg,
      'spacing/xl': s.xl,
      'spacing/2xl': s.xxl,
      'spacing/3xl': s.xxxl,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: s.sm,
      children: [
        for (final MapEntry(key: name, :value) in steps.entries)
          _TokenRow(name, [
            Container(width: value, height: s.sm, color: accent),
            _Caption('${value.round()}'),
          ]),
      ],
    );
  }
}

class _Radii extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final r = AppRadii.of(context);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final steps = {
      'radius/xs': r.xs,
      'radius/sm': r.sm,
      'radius/md': r.md,
      'radius/lg': r.lg,
      'radius/xl': r.xl,
      'radius/full': r.full,
    };
    return Wrap(
      spacing: spacing.md,
      runSpacing: spacing.md,
      children: [
        for (final MapEntry(key: name, :value) in steps.entries)
          Column(
            spacing: spacing.xs,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: BorderRadius.circular(value),
                  border: Border.all(color: colors.borderSubtle),
                ),
              ),
              _Name(name),
            ],
          ),
      ],
    );
  }
}

class _Elevation extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final e = AppElevation.of(context);
    final colors = AppColors.of(context);
    final radii = AppRadii.of(context);
    final spacing = AppSpacing.of(context);
    final levels = {
      'elevation/low': e.low,
      'elevation/mid': e.mid,
      'elevation/high': e.high,
    };
    return Wrap(
      spacing: spacing.xl,
      runSpacing: spacing.xl,
      children: [
        for (final MapEntry(key: name, value: shadows) in levels.entries)
          Container(
            width: 120,
            constraints: const BoxConstraints(minHeight: 72),
            padding: EdgeInsets.all(spacing.sm),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(radii.md),
              boxShadow: shadows,
            ),
            child: _Name(name),
          ),
      ],
    );
  }
}

class _Motion extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final accent = AppColors.of(context).accentPrimary;
    const durations = {
      'instant': AppMotion.instant,
      'quick': AppMotion.quick,
      'standard': AppMotion.standard,
      'emphasized': AppMotion.emphasized,
      'slow': AppMotion.slow,
    };
    const curves = {
      'standardCurve': AppMotion.standardCurve,
      'emphasizedCurve': AppMotion.emphasizedCurve,
      'enterCurve': AppMotion.enterCurve,
      'exitCurve': AppMotion.exitCurve,
      'fallCurve': AppMotion.fallCurve,
    };
    const springs = {
      'springSoft': AppMotion.springSoft,
      'springBouncy': AppMotion.springBouncy,
      'springSnappy': AppMotion.springSnappy,
      'springWobble': AppMotion.springWobble,
      'springCalm': AppMotion.springCalm,
    };
    String ratio(SpringDescription s) =>
        (s.damping / (2 * math.sqrt(s.stiffness * s.mass))).toStringAsFixed(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing.sm,
      children: [
        for (final MapEntry(key: name, value: duration) in durations.entries)
          _TokenRow(name, [
            Container(
              width: duration.inMilliseconds / 4,
              height: spacing.sm,
              color: accent,
            ),
            _Caption('${duration.inMilliseconds} ms'),
          ]),
        for (final MapEntry(key: name, value: curve) in curves.entries)
          _TokenRow(name, [
            _Caption('${curve.a}, ${curve.b}, ${curve.c}, ${curve.d}'),
          ]),
        for (final MapEntry(key: name, value: spring) in springs.entries)
          _TokenRow(name, [
            _Caption(
              'k ${spring.stiffness.round()} · d ${spring.damping.round()}'
              ' · ζ ${ratio(spring)}',
            ),
          ]),
      ],
    );
  }
}

class _Glass extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final radii = AppRadii.of(context);
    final type = AppTypography.of(context);
    final colors = AppColors.of(context);
    Widget label(GlassQuality quality) => GlassQualityScope(
      quality: quality,
      child: GlassSurface(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The Midnight Library',
                style: type.bookTitle.copyWith(color: colors.textPrimary),
              ),
              Text(
                'GlassQuality.${quality.name}',
                style: type.bodySecondary.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
    return ClipRRect(
      key: const Key('glass-demo'),
      borderRadius: BorderRadius.circular(radii.lg),
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 12; i++)
                  Expanded(
                    flex: 18 + (i * 7) % 20,
                    child: ColoredBox(
                      color: SpineColors
                          .coverless[i % SpineColors.coverless.length],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.lg,
              vertical: spacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.xxl,
              children: [label(GlassQuality.blur), label(GlassQuality.solid)],
            ),
          ),
        ],
      ),
    );
  }
}

class _Spines extends StatelessWidget {
  const new({required this.idPrefix});

  final String idPrefix;

  static const List<(String, int?, int?)> _samples = [
    ('1 page', 1, 0xFFD6A93F),
    ('120 pages', 120, 0xFFC0623E),
    ('320 pages', 320, null),
    ('No page count', null, 0xFF8E5A7A),
    ('560 pages', 560, 0xFF3F4A6B),
    ('4800 pages', 4800, 0xFF4E6E58),
  ];

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing.sm,
      children: [
        for (final (name, pages, color) in _samples) ...[
          BookSpine(
            book: Book(
              id: '$idPrefix/$name',
              title: _longThaiTitle,
              authors: const ['Gallery'],
              status: BookStatus.dong,
              pileId: 'gallery',
              addedAt: DateTime.utc(2026),
              pageCount: pages,
              spineColor: color,
            ),
          ),
          _Caption(color == null ? '$name · cover-less palette' : name),
        ],
      ],
    );
  }
}
