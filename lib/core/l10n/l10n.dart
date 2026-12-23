import 'dart:ui';

import 'package:book_shelved/core/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:book_shelved/core/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

Locale deviceLocale() {
  final device = PlatformDispatcher.instance.locale;
  return AppLocalizations.supportedLocales.firstWhere(
    (supported) => supported.languageCode == device.languageCode,
    orElse: () => const Locale('en'),
  );
}
