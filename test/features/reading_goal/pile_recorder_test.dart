import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/features/reading_goal/pile_recorder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies deps;
  late StreamController<List<Book>> unread;
  late DateTime clock;

  List<Book> pile(int count) => [
    for (var i = 0; i < count; i++)
      storedBook(const NewBook(title: 'Book'), id: '$i'),
  ];

  List<(DateTime, int)> recorded() => [
    for (final PileSnapshot(:day, :books) in deps.goals.snapshots) (day, books),
  ];

  void resume() => [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(binding.handleAppLifecycleStateChanged);

  setUp(() {
    deps = AppDependencies();
    unread = StreamController<List<Book>>();
    clock = DateTime(2026, 12, 23, 23, 30);
    when(() => deps.books.watchUnread()).thenAnswer((_) => unread.stream);
    final recorder = PileRecorder(deps.books, deps.goals, now: () => clock)
      ..start();
    addTearDown(recorder.close);
  });

  test('records the pile at the start and whenever it changes', () async {
    unread.add(pile(3));
    await pumpEventQueue();
    unread.add(pile(2));
    await pumpEventQueue();

    expect(recorded(), [
      (DateTime(2026, 12, 23), 3),
      (DateTime(2026, 12, 23), 2),
    ]);
  });

  test('writes nothing when nothing changed', () async {
    unread
      ..add(pile(3))
      ..add(pile(3));
    await pumpEventQueue();
    resume();
    await pumpEventQueue();

    expect(recorded(), hasLength(1));
  });

  test('coming back on another day records that day', () async {
    unread.add(pile(3));
    await pumpEventQueue();
    clock = DateTime(2026, 12, 25, 8);
    resume();
    await pumpEventQueue();

    expect(recorded(), [
      (DateTime(2026, 12, 23), 3),
      (DateTime(2026, 12, 25), 3),
    ]);
  });

  test('waits for the library before the first record', () async {
    resume();
    await pumpEventQueue();
    expect(recorded(), isEmpty);
  });

  test('a write that failed is tried again', () async {
    deps.goals.error = Exception('disk full');
    unread.add(pile(3));
    await pumpEventQueue();
    deps.goals.error = null;
    resume();
    await pumpEventQueue();

    expect(recorded(), [(DateTime(2026, 12, 23), 3)]);
  });
}
