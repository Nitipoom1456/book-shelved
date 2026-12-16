import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_cover_shuttle.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/features/book_detail/book_detail_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class CoverHero extends StatelessWidget {
  const new({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final age = context.select<BookDetailCubit, double>(
      (c) => c.state.spineAge,
    );
    final purchased = context.select<BookDetailCubit, bool>(
      (c) => c.state.purchased,
    );
    return HeroMode(
      enabled: !purchased && !AppMotion.reduceMotion(context),
      child: Hero(
        tag: BookSpine.heroTag(book.id),
        transitionOnUserGestures: true,
        curve: AppMotion.heroCurve,
        flightShuttleBuilder: SpineCoverShuttle.builder(book: book, age: age),
        child: BookCover(book: book, width: AppSizes.coverDetail),
      ),
    );
  }
}
