import 'dart:async';

import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/features/notifications/notification_sheet.dart';
import 'package:book_shelved/features/splash/splash_scope.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class NotificationGate extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<NotificationGate> createState() => _NotificationGateState();
}

class _NotificationGateState extends State<NotificationGate> {
  List<StreamSubscription<String>> _taps = const [];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final notifications = context.read<Notifications>();
    final widgets = context.read<HomeWidgets>();
    _taps = [
      for (final taps in [notifications.taps, widgets.taps]) taps.listen(_open),
    ];
    unawaited(_afterSplash(notifications, widgets));
  }

  Future<void> _afterSplash(
    Notifications notifications,
    HomeWidgets widgets,
  ) async {
    await SplashScope.over(context);
    final route =
        await widgets.takeLaunchRoute() ??
        await notifications.takeLaunchRoute();
    if (!mounted) return;
    if (route != null) return _open(route);
    if (!await notifications.shouldAsk() || !mounted) return;
    final answered = await NotificationSheet.show(context);
    if (answered != true) await notifications.notNow();
  }

  void _open(String route) {
    if (mounted) GoRouter.of(context).go(route);
  }

  @override
  void dispose() {
    for (final taps in _taps) {
      unawaited(taps.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
