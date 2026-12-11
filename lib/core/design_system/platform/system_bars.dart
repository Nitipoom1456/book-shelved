import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SystemBars {
  static const _lightIcons = SystemUiOverlayStyle(
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );
  static const _darkIcons = SystemUiOverlayStyle(
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static SystemUiOverlayStyle onBrand(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => onCanvas(context),
        _ => _lightIcons,
      };

  static SystemUiOverlayStyle onCanvas(BuildContext context) =>
      switch (Theme.of(context).brightness) {
        Brightness.dark => _lightIcons,
        Brightness.light => _darkIcons,
      };
}
