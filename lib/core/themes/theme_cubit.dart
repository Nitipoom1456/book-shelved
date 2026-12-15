import 'dart:async';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ThemeState extends Equatable {
  const new({required this.active, this.locked = const {}, this.announce});

  final AppTheme active;
  final Set<AppTheme> locked;
  final AppTheme? announce;

  @override
  List<Object?> get props => [active, locked, announce];
}

class ThemeCubit extends Cubit<ThemeState> {
  new(this._store, this._entitlements, {this._now = DateTime.now})
    : super(const ThemeState(active: AppTheme.paper)) {
    emit(_resolve());
    _subscriptions = [
      _store.watchThemeId().skip(1).listen((_) => emit(_resolve())),
      _entitlements.watch().skip(1).listen((_) => emit(_resolve())),
    ];
  }

  final ThemeStore _store;
  final EntitlementService _entitlements;
  final DateTime Function() _now;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<bool> choose(AppTheme theme) async {
    if (state.locked.contains(theme)) return false;
    final now = _now();
    if (theme.season?.contains(now) ?? false) {
      await _store.markAnnounced(_announcementKey(theme, now));
    }
    await _store.setThemeId(theme.id);
    return true;
  }

  Future<void> useAnnounced() async {
    final theme = state.announce;
    if (theme == null) return;
    await dismissAnnouncement();
    await choose(theme);
  }

  Future<void> dismissAnnouncement() async {
    final theme = state.announce;
    if (theme == null) return;
    await _store.markAnnounced(_announcementKey(theme, _now()));
    emit(_resolve());
  }

  ThemeState _resolve() {
    final now = _now();
    bool usable(AppTheme theme) => _entitlements.canUseTheme(theme.kind, now);
    final chosen = AppTheme.byId(_store.themeId);
    final active = usable(chosen) ? chosen : AppTheme.paper;
    return ThemeState(
      active: active,
      locked: {
        for (final theme in AppTheme.all)
          if (!usable(theme)) theme,
      },
      announce: AppTheme.all
          .where(
            (theme) =>
                theme != active &&
                (theme.season?.contains(now) ?? false) &&
                !_store.announced(_announcementKey(theme, now)),
          )
          .firstOrNull,
    );
  }

  static String _announcementKey(AppTheme theme, DateTime now) =>
      '${theme.id}-${now.toLocal().year}';

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    await super.close();
  }
}
