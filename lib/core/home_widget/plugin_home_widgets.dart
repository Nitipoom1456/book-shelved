import 'dart:convert';
import 'dart:typed_data';

import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:home_widget/home_widget.dart';

final class PluginHomeWidgets implements HomeWidgets {
  static const _group = 'group.com.filloft.gongbook';
  static const _cardKey = 'pile_card';
  static const _pictureKey = 'pile_picture';
  static const _iosName = 'PileWidget';
  static const _androidNames = [
    'com.filloft.gongbook.LongestBookWidget',
    'com.filloft.gongbook.PileWidget',
  ];

  bool _launchTaken = false;

  @override
  Future<void> show(Map<String, Object?> card, {Uint8List? picture}) async {
    await HomeWidget.setAppGroupId(_group);
    if (picture != null) {
      await HomeWidget.saveFile(_pictureKey, picture, extension: 'png');
    }
    await HomeWidget.saveWidgetData(_cardKey, jsonEncode(card));
    for (final name in _androidNames) {
      await HomeWidget.updateWidget(
        iOSName: _iosName,
        qualifiedAndroidName: name,
      );
    }
  }

  @override
  late final Stream<String> taps = HomeWidget.widgetClicked
      .map((uri) => uri == null ? null : WidgetLink.routeOf(uri))
      .where((route) => route != null)
      .cast<String>();

  @override
  Future<String?> takeLaunchRoute() async {
    if (_launchTaken) return null;
    _launchTaken = true;
    try {
      return await HomeWidget.initialLaunch(WidgetLink.routeOf);
    } on Exception {
      return null;
    }
  }
}
