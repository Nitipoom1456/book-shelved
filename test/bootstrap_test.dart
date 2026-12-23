import 'dart:io';

import 'package:book_shelved/app.dart';
import 'package:book_shelved/bootstrap.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/google_books_catalog.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/covers/file_cover_cache.dart';
import 'package:book_shelved/core/data/covers/image_picker_cover_photo_store.dart';
import 'package:book_shelved/core/data/demo/demo_library.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/notifications/notification_scheduler.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/sound/audio_gong.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    for (final channel in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
    }
    for (final events in [
      'xyz.luan/audioplayers/events/gong',
      'xyz.luan/audioplayers/events/thud',
      'xyz.luan/audioplayers.global/events',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            EventChannel(events),
            MockStreamHandler.inline(onListen: (_, _) {}),
          );
    }
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => switch (call.method) {
            'initialize' => true,
            'areNotificationsEnabled' => false,
            _ => null,
          },
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_timezone'),
          (_) async => {'identifier': 'Asia/Bangkok'},
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('home_widget'),
        (_) async => null,
      )
      ..setMockStreamHandler(
        const EventChannel('home_widget/updates'),
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
  });

  tearDown(() => database.close());

  void bootstrapTest(String description, WidgetTesterCallback body) {
    testWidgets(description, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
    });
  }

  Future<BookRepository> bootstrapAndReadBooks(
    WidgetTester tester, {
    required bool seedDemoData,
    Directory? documents,
  }) async {
    await tester.runAsync(
      () => bootstrap(
        database: database,
        seedDemoData: seedDemoData,
        client: MockClient((_) async => http.Response('', 404)),
        coverFolder: Directory.systemTemp.createTempSync('covers'),
        spineFolder: Directory.systemTemp.createTempSync('spines'),
        documents:
            documents ?? Directory.systemTemp.createTempSync('documents'),
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.byType(PilePage)).read<BookRepository>();
  }

  bootstrapTest('bootstrap runs the App', (tester) async {
    await bootstrapAndReadBooks(tester, seedDemoData: false);

    expect(find.byType(App), findsOneWidget);
  });

  bootstrapTest(
    'bootstrap provides the repositories, entitlements, gong and notifications',
    (tester) async {
      await bootstrapAndReadBooks(tester, seedDemoData: false);

      final context = tester.element(find.byType(PilePage));
      expect(context.read<BookRepository>(), isNotNull);
      expect(context.read<PileRepository>(), isNotNull);
      expect(context.read<BookCatalog>(), isA<GoogleBooksCatalog>());
      expect(context.read<SpineColorService>(), isNotNull);
      expect(context.read<CoverCache>(), isA<FileCoverCache>());
      expect(
        context.read<CoverPhotoStore>(),
        isA<ImagePickerCoverPhotoStore>(),
      );
      expect(
        context.read<EntitlementService>(),
        isA<LocalEntitlementService>(),
      );
      expect(context.read<EntitlementService>().current, Entitlement.free);
      expect(context.read<Gong>(), isA<AudioGong>());
      expect(context.read<Gong>().soundOn, isTrue);
      expect(context.read<Notifications>(), isA<NotificationScheduler>());
    },
  );

  bootstrapTest('bootstrap reads cover photos from the app documents', (
    tester,
  ) async {
    final documents = Directory.systemTemp.createTempSync('documents');
    final books = await bootstrapAndReadBooks(
      tester,
      seedDemoData: false,
      documents: documents,
    );

    final book = await tester.runAsync(
      () => books.addBook(
        const NewBook(title: 'Zine', coverPath: '/old/covers/a.jpg'),
      ),
    );

    expect(book!.coverPath, '${documents.path}/covers/a.jpg');
  });

  bootstrapTest('bootstrap seeds demo data when asked', (tester) async {
    final books = await bootstrapAndReadBooks(tester, seedDemoData: true);

    final count = await tester.runAsync(books.countBooks);
    expect(count, demoLibrary.length);
  });

  bootstrapTest('bootstrap leaves the library empty otherwise', (tester) async {
    final books = await bootstrapAndReadBooks(tester, seedDemoData: false);

    final count = await tester.runAsync(books.countBooks);
    expect(count, 0);
  });
}
