import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';

extension ThemeNames on AppLocalizations {
  String themeName(AppTheme theme) => switch (theme.id) {
    'dusk' => themeDusk,
    'rain' => themeRain,
    'cozy_library' => themeCozyLibrary,
    'christmas' => themeChristmas,
    _ => themePaper,
  };
}
