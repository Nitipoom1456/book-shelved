import 'dart:async';

import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class CoverKeeper extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<CoverKeeper> createState() => _CoverKeeperState();
}

class _CoverKeeperState extends State<CoverKeeper> {
  late final StreamSubscription<void> _sync;

  @override
  void initState() {
    super.initState();
    final covers = context.read<CoverCache>();
    _sync = context
        .read<BookRepository>()
        .watchCoverUrls()
        .asyncMap(covers.keepOnly)
        .listen(null);
  }

  @override
  void dispose() {
    unawaited(_sync.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
