import 'package:book_shelved/core/design_system/covers/cover_thumbnail.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_elevation.dart';
import 'package:book_shelved/core/design_system/tokens/app_radii.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/pile/drag/desk_drag.dart';
import 'package:material_ui/material_ui.dart';

class DragLayer extends StatelessWidget {
  const new({required this.drag, super.key});

  static const feedbackKey = Key('drag-feedback');

  final DeskDrag drag;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: HeroMode(
          enabled: false,
          child: ListenableBuilder(
            listenable: drag,
            builder: (context, _) {
              final frame = drag.frame;
              if (frame == null) return const SizedBox.shrink();
              final overlay = Overlay.maybeOf(context)?.context
                  .findRenderObject();
              final center = overlay is RenderBox && overlay.hasSize
                  ? overlay.globalToLocal(frame.center)
                  : frame.center;
              return Stack(
                children: [
                  Positioned(
                    left: center.dx - frame.size.width / 2,
                    top: center.dy - frame.size.height / 2,
                    width: frame.size.width,
                    height: frame.size.height,
                    child: _Feedback(key: feedbackKey, frame: frame),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const new({required this.frame, super.key});

  final DragFrame frame;

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.of(context);
    final radius = switch (frame.source) {
      DragSource.pile => radii.xs,
      DragSource.desk => radii.sm,
    };
    final book = frame.book;
    return Opacity(
      opacity: frame.opacity,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: frame.scale,
            child: Transform.rotate(
              angle: frame.rotation,
              child: Opacity(
                opacity: 1 - frame.cover,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: BoxShadow.lerpList(
                      const [],
                      AppElevation.of(context).high,
                      frame.shadow,
                    ),
                  ),
                  child: frame.child,
                ),
              ),
            ),
          ),
          if (frame.cover > 0)
            OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: Opacity(
                opacity: frame.cover,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: SpineColors.of(book),
                    borderRadius: BorderRadius.circular(radii.sm),
                  ),
                  child: CoverThumbnail(
                    seed: book.id,
                    width: AppSizes.deskCover,
                    coverUrl: book.coverUrl,
                    coverPath: book.coverPath,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
