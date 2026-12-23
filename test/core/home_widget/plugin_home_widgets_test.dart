import 'dart:convert';
import 'dart:io';

import 'package:book_shelved/core/home_widget/plugin_home_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('home_widget');
const _clicks = EventChannel('home_widget/updates');
const _paths = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late Directory support;
  String? launch;

  setUp(() {
    calls = [];
    launch = null;
    support = Directory.systemTemp.createTempSync('support');
    messenger
      ..setMockMethodCallHandler(_paths, (_) async => support.path)
      ..setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return call.method == 'initiallyLaunchedFromHomeWidget' ? launch : true;
      });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(_paths, null)
      ..setMockMethodCallHandler(_channel, null)
      ..setMockStreamHandler(_clicks, null);
    support.deleteSync(recursive: true);
  });

  Object? argument(MethodCall call, String name) =>
      (call.arguments as Map<Object?, Object?>)[name];

  test('saves the picture and the card before asking for a redraw', () async {
    await PluginHomeWidgets().show({
      'unlocked': true,
    }, picture: Uint8List.fromList([1, 2, 3]));

    expect(
      [
        for (final call in calls)
          if (call.method == 'saveWidgetData')
            argument(call, 'id')
          else
            call.method,
      ],
      [
        'setAppGroupId',
        'pile_picture',
        'pile_card',
        'updateWidget',
        'updateWidget',
      ],
    );
    expect(argument(calls.first, 'groupId'), 'group.com.filloft.gongbook');
    expect(jsonDecode(argument(calls[2], 'data')! as String), {
      'unlocked': true,
    });
    final file = File(argument(calls[1], 'data')! as String);
    expect(file.path, endsWith('/home_widget/pile_picture.png'));
    expect(file.readAsBytesSync(), [1, 2, 3]);
  });

  test('redraws both Android widgets and the iOS one', () async {
    await PluginHomeWidgets().show({});

    final updates = calls.where((call) => call.method == 'updateWidget');
    expect(updates.map((call) => argument(call, 'qualifiedAndroidName')), [
      'com.filloft.gongbook.LongestBookWidget',
      'com.filloft.gongbook.PileWidget',
    ]);
    expect(updates.map((call) => argument(call, 'ios')).toSet(), {
      'PileWidget',
    });
  });

  test('the launch route is taken once', () async {
    launch = 'gongbook://widget/book/dune?homeWidget';
    final widgets = PluginHomeWidgets();

    expect(await widgets.takeLaunchRoute(), '/book/dune');
    expect(await widgets.takeLaunchRoute(), isNull);
  });

  test('a failing launch is no launch', () async {
    messenger.setMockMethodCallHandler(
      _channel,
      (_) async => throw PlatformException(code: 'x'),
    );

    expect(await PluginHomeWidgets().takeLaunchRoute(), isNull);
  });

  test('taps carry the routes the app knows', () async {
    late MockStreamHandlerEventSink sink;
    messenger.setMockStreamHandler(
      _clicks,
      MockStreamHandler.inline(onListen: (_, events) => sink = events),
    );
    final routes = <String>[];
    final taps = PluginHomeWidgets().taps.listen(routes.add);
    await pumpEventQueue();

    sink
      ..success('gongbook://widget/?homeWidget')
      ..success('gongbook://widget/dev/gallery?homeWidget')
      ..success(true)
      ..success('gongbook://widget/paywall?homeWidget');
    await pumpEventQueue();
    await taps.cancel();

    expect(routes, ['/', '/paywall']);
  });
}
