import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/pile_sway.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PileSpine extends StatefulWidget {
  const new({
    required this.book,
    required this.baseLength,
    super.key,
    this.pose,
    this.age = 0,
    this.sway,
    this.row = 0,
    this.count = 1,
  });

  final Book book;
  final double baseLength;
  final SpineRestPose? pose;
  final double age;
  final PileSway? sway;
  final int row;
  final int count;

  @override
  State<PileSpine> createState() => _PileSpineState();
}

class _PileSpineState extends State<PileSpine> {
  @override
  void initState() {
    super.initState();
    context.read<PileCubit>().spineShown(widget.book);
  }

  @override
  void didUpdateWidget(PileSpine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book != widget.book) {
      context.read<PileCubit>().spineShown(widget.book);
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final rest = widget.pose ?? SpineRestPose.of(book.id);
    final spine = RepaintBoundary(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: GestureDetector(
            onTap: () => context.push('/book/${book.id}', extra: book),
            child: BookSpine(
              book: book,
              baseLength: widget.baseLength,
              age: widget.age,
            ),
          ),
        ),
      ),
    );
    final sway = widget.sway;
    return Center(
      child: sway == null
          ? _Posed(pose: rest, child: spine)
          : ListenableBuilder(
              listenable: sway,
              builder: (context, child) => _Posed(
                pose: sway.poseFor(rest, row: widget.row, count: widget.count),
                child: child!,
              ),
              child: spine,
            ),
    );
  }
}

class _Posed extends StatelessWidget {
  const new({required this.pose, required this.child});

  final SpineRestPose pose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(pose.offsetX, 0),
      child: Transform.rotate(angle: pose.rotation, child: child),
    );
  }
}
