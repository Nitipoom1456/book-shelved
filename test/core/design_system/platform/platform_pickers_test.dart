import 'package:book_shelved/core/design_system/platform/platform_pickers.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _initial = DateTime(2025, 6, 15);

class _Opener<T> {
  T? result;
  bool closed = false;

  Future<void> open(
    WidgetTester tester,
    Future<T?> Function(BuildContext context) show,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await show(context);
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
}

Future<DateTime?> _datePicker(BuildContext context) => showAppDatePicker(
  context,
  initialDate: _initial,
  firstDate: DateTime(2000),
  lastDate: DateTime(2030),
);

Future<String?> _actionSheet(BuildContext context) => showAppActionSheet(
  context,
  title: 'Book',
  actions: const [
    AppSheetAction(label: 'Start reading', value: 'start'),
    AppSheetAction(label: 'Delete', value: 'delete'),
  ],
);

void main() {
  group('showAppDatePicker', () {
    testWidgets('uses the Cupertino wheel on iOS and returns the date', (
      tester,
    ) async {
      final opener = _Opener<DateTime>();
      await opener.open(tester, _datePicker);

      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      expect(find.byType(DatePickerDialog), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(opener.result, _initial);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('returns null when cancelled on iOS', (tester) async {
      final opener = _Opener<DateTime>();
      await opener.open(tester, _datePicker);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(opener.closed, isTrue);
      expect(opener.result, isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('uses the Material dialog on Android and returns the date', (
      tester,
    ) async {
      final opener = _Opener<DateTime>();
      await opener.open(tester, _datePicker);

      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(opener.result, _initial);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  group('showAppActionSheet', () {
    testWidgets(
      'uses a Cupertino action sheet on iOS and returns the tapped value',
      (tester) async {
        final opener = _Opener<String>();
        await opener.open(tester, _actionSheet);

        expect(find.byType(CupertinoActionSheet), findsOneWidget);
        expect(find.text('Book'), findsOneWidget);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(opener.result, 'delete');
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('returns null when cancelled on iOS', (tester) async {
      final opener = _Opener<String>();
      await opener.open(tester, _actionSheet);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(opener.closed, isTrue);
      expect(opener.result, isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets(
      'uses a Material bottom sheet on Android and returns the tapped value',
      (tester) async {
        final opener = _Opener<String>();
        await opener.open(tester, _actionSheet);

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(CupertinoActionSheet), findsNothing);
        expect(find.text('Book'), findsOneWidget);

        await tester.tap(find.text('Start reading'));
        await tester.pumpAndSettle();
        expect(opener.result, 'start');
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}
