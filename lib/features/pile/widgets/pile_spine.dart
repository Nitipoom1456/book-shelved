import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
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
  });

  final Book book;
  final double baseLength;
  final SpineRestPose? pose;
  final double age;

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
    final pose = widget.pose ?? SpineRestPose.of(book.id);
    return Center(
      child: Transform.translate(
        offset: Offset(pose.offsetX, 0),
        child: Transform.rotate(
          angle: pose.rotation,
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
        ),
      ),
    );
  }
}
