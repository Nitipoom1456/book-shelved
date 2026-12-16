import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/data_exceptions.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/features/desk/desk_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBookRepository extends Mock implements BookRepository;

Book _book(String id, {BookStatus status = BookStatus.dong}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
);

void main() {
  late _MockBookRepository books;
  late StreamController<List<Book>> desk;

  setUpAll(() => registerFallbackValue(BookStatus.dong));

  setUp(() {
    books = _MockBookRepository();
    desk = StreamController<List<Book>>();
    when(books.watchDesk).thenAnswer((_) => desk.stream);
  });

  tearDown(() => desk.close());

  DeskCubit build() => DeskCubit(books: books);

  void changesTo(BookStatus status) =>
      when(() => books.changeStatus(any(), status)).thenAnswer(
        (call) async =>
            _book(call.positionalArguments.first as String, status: status),
      );

  test('starts empty and not loaded', () {
    expect(build().state, const DeskState());
  });

  blocTest<DeskCubit, DeskState>(
    'follows the desk',
    build: build,
    act: (_) => desk.add([_book('a', status: BookStatus.reading)]),
    expect: () => [
      DeskState(books: [_book('a', status: BookStatus.reading)], loaded: true),
    ],
  );

  blocTest<DeskCubit, DeskState>(
    'counts as loaded when the desk stream errors',
    build: build,
    act: (_) => desk.addError(StateError('db closed')),
    expect: () => [const DeskState(loaded: true, failed: true)],
  );

  test('stops listening when closed', () async {
    await build().close();

    expect(desk.hasListener, isFalse);
  });

  blocTest<DeskCubit, DeskState>(
    'startReading moves the book to the desk through the repository',
    setUp: () => changesTo(BookStatus.reading),
    build: build,
    act: (cubit) async =>
        expect(await cubit.startReading(_book('a')), DeskMove.moved),
    verify: (_) =>
        verify(() => books.changeStatus('a', BookStatus.reading)).called(1),
  );

  blocTest<DeskCubit, DeskState>(
    'startReading refuses a wish without asking the repository',
    build: build,
    act: (cubit) async => expect(
      await cubit.startReading(_book('w', status: BookStatus.wish)),
      DeskMove.notBought,
    ),
    verify: (_) => verifyNever(() => books.changeStatus(any(), any())),
  );

  blocTest<DeskCubit, DeskState>(
    'startReading on a full desk is refused without asking the repository',
    build: build,
    act: (cubit) async {
      desk.add([
        for (final id in ['r1', 'r2', 'r3'])
          _book(id, status: BookStatus.reading),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(await cubit.startReading(_book('a')), DeskMove.deskFull);
    },
    verify: (_) => verifyNever(() => books.changeStatus(any(), any())),
  );

  blocTest<DeskCubit, DeskState>(
    'startReading reports a desk that filled up in the meantime',
    setUp: () =>
        when(() => books.changeStatus(any(), any()))
            .thenAnswer((_) async => throw const DeskFull()),
    build: build,
    act: (cubit) async =>
        expect(await cubit.startReading(_book('a')), DeskMove.deskFull),
  );

  blocTest<DeskCubit, DeskState>(
    'startReading reports any other refusal as failed',
    setUp: () => when(() => books.changeStatus(any(), any())).thenAnswer(
      (_) async => throw const InvalidStatusTransition(
        BookStatus.finished,
        BookStatus.reading,
      ),
    ),
    build: build,
    act: (cubit) async =>
        expect(await cubit.startReading(_book('a')), DeskMove.failed),
  );

  blocTest<DeskCubit, DeskState>(
    'putBack returns a desk book to its pile',
    setUp: () => changesTo(BookStatus.dong),
    build: build,
    act: (cubit) async => expect(await cubit.putBack('r1'), DeskMove.moved),
    verify: (_) =>
        verify(() => books.changeStatus('r1', BookStatus.dong)).called(1),
  );

  blocTest<DeskCubit, DeskState>(
    'putBack reports a missing book as failed',
    setUp: () =>
        when(() => books.changeStatus(any(), any()))
            .thenAnswer((_) async => throw const BookNotFound('r1')),
    build: build,
    act: (cubit) async => expect(await cubit.putBack('r1'), DeskMove.failed),
  );
}
