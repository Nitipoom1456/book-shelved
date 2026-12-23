import 'dart:async';
import 'dart:typed_data';

import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/custom_theme_builder.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ThemeState extends Equatable {
  const new({
    required this.active,
    this.locked = const {},
    this.announce,
    this.custom,
  });

  final AppTheme active;
  final Set<AppTheme> locked;
  final AppTheme? announce;
  final AppTheme? custom;

  @override
  List<Object?> get props => [active, locked, announce, custom];
}

class ThemeCubit extends Cubit<ThemeState> {
  new(this._store, this._entitlements, {this._now = DateTime.now})
    : super(const ThemeState(active: AppTheme.paper)) {
    emit(_resolve());
    _subscriptions = [
      _store.watchThemeId().skip(1).listen((_) => emit(_resolve())),
      _entitlements.watch().skip(1).listen((_) {
        emit(_resolve());
        _saveWanted().ignore();
      }),
    ];
  }

  final ThemeStore _store;
  final EntitlementService _entitlements;
  final DateTime Function() _now;
  late final _customThemes = CustomThemeBuilder(_store.readPhoto);
  ({CustomTheme theme, Uint8List? photo})? _wanted;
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

  Future<bool> saveCustom(CustomTheme theme, {Uint8List? photo}) async {
    if (!_entitlements.canUseCustomTheme) {
      _wanted = (theme: theme, photo: photo);
      return false;
    }
    _wanted = null;
    await _store.saveCustomTheme(theme, photo: photo);
    return true;
  }

  void forgetWanted() {
    if (!_entitlements.canUseCustomTheme) _wanted = null;
  }

  Future<void> _saveWanted() async {
    if (_wanted case final wanted? when _entitlements.canUseCustomTheme) {
      await saveCustom(wanted.theme, photo: wanted.photo);
    }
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
    final custom = switch (_store.customTheme) {
      final theme? => _customThemes.build(theme),
      null => null,
    };
    final chosen = _store.themeId == CustomTheme.id && custom != null
        ? custom
        : AppTheme.byId(_store.themeId);
    final active = usable(chosen) ? chosen : AppTheme.paper;
    return ThemeState(
      active: active,
      locked: {
        for (final theme in [...AppTheme.all, ?custom])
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
      custom: custom,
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
