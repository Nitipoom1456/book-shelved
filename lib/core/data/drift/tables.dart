import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:drift/drift.dart';

@DataClassName('PileRow')
class Piles extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get kind =>
      textEnum<PileKind>().withDefault(Constant(PileKind.dong.name))();
  TextColumn get orderMode => textEnum<PileOrderMode>().withDefault(
    Constant(PileOrderMode.defaultOrder.name),
  )();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BookRow')
@TableIndex(
  name: 'books_pile_status_added_at',
  columns: {#pileId, #status, #addedAt},
)
class Books extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get authors => text().map(const StringListConverter())();
  IntColumn get pageCount => integer().nullable()();
  TextColumn get coverUrl => text().nullable()();
  TextColumn get coverPath => text().nullable()();
  TextColumn get isbn => text().nullable()();
  TextColumn get googleBooksId => text().nullable()();
  TextColumn get status => textEnum<BookStatus>()();
  TextColumn get pileId => text().references(Piles, #id)();
  RealColumn get pricePaid => real().nullable()();
  DateTimeColumn get purchasedAt => dateTime().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  IntColumn get rating => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get spineColor => integer().nullable()();
  IntColumn get sortOrder => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ScatterRow')
class PileScatter extends Table {
  TextColumn get pileId =>
      text().references(Piles, #id, onDelete: KeyAction.cascade)();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  RealColumn get x => real()();
  RealColumn get y => real()();
  RealColumn get angle => real()();

  @override
  Set<Column<Object>> get primaryKey => {pileId, bookId};
}

class StringListConverter extends TypeConverter<List<String>, String> {
  const new();

  @override
  List<String> fromSql(String fromDb) =>
      fromDb.isEmpty ? const [] : fromDb.split('\u001f');

  @override
  String toSql(List<String> value) => value.join('\u001f');
}
