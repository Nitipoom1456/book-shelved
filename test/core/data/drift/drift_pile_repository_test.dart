import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_pile_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftPileRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftPileRepository(database);
  });

  tearDown(() => database.close());

  test('a fresh database has the default pile named Main', () async {
    final pile = await repository.getDefaultPile();

    expect(pile.id, Pile.defaultId);
    expect(pile.name, 'Main');
  });

  test('watchPiles emits the default pile', () async {
    final piles = await repository.watchPiles().first;

    expect(piles.map((pile) => pile.name), ['Main']);
  });
}
