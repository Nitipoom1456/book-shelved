import 'package:book_shelved/core/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:book_shelved/core/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
