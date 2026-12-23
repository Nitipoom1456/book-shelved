import 'dart:convert';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart';

mixin Synced on Table {
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();
  BoolColumn get unsent => boolean().withDefault(const Constant(true))();
  BoolColumn get aside => boolean().withDefault(const Constant(false))();
}

@DataClassName('PileRow')
class Piles extends Table with Synced {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get kind =>
      textEnum<PileKind>().withDefault(Constant(PileKind.dong.name))();
  TextColumn get orderMode => textEnum<PileOrderMode>().withDefault(
    Constant(PileOrderMode.defaultOrder.name),
  )();
  TextColumn get spineFinish => textEnum<SpineFinish>().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BookRow')
@TableIndex(
  name: 'books_pile_status_added_at',
  columns: {#pileId, #status, #addedAt},
)
@TableIndex(name: 'books_isbn', columns: {#isbn})
class Books extends Table with Synced {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get authors => text().map(const StringListConverter())();
  IntColumn get pageCount => integer().nullable()();
  TextColumn get coverUrl => text().nullable()();
  TextColumn get coverPath => text().nullable()();
  TextColumn get isbn => text().nullable()();
  TextColumn get googleBooksId => text().nullable()();
  TextColumn get status => textEnum<BookStatus>()();
  TextColumn get pileId => text()();
  RealColumn get pricePaid => real().nullable()();
  DateTimeColumn get purchasedAt => dateTime().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  IntColumn get rating => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get spineColor => integer().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  TextColumn get pastReads => text()
      .map(const BookReadsConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get categories =>
      text().map(const StringListConverter()).withDefault(const Constant(''))();
  RealColumn get heightMm => real().nullable()();
  RealColumn get widthMm => real().nullable()();
  RealColumn get thicknessMm => real().nullable()();
  TextColumn get sizeClass => textEnum<SizeClass>().nullable()();
  TextColumn get spinePhoto => text().nullable()();
  TextColumn get spinePhotoKey => text().nullable()();
  TextColumn get coverPhotoKey => text().nullable()();
  TextColumn get spineFinish => textEnum<SpineFinish>().nullable()();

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

@DataClassName('SwipeRow')
class ExploreSwipes extends Table {
  TextColumn get id => text()();
  TextColumn get bookKey => text()();
  TextColumn get title => text()();
  TextColumn get authors => text().map(const StringListConverter())();
  TextColumn get direction => textEnum<SwipeDirection>()();
  DateTimeColumn get at => dateTime()();
  TextColumn get reason => text().nullable()();
  IntColumn get deletedAt => integer().nullable()();
  BoolColumn get unsent => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('StatusEventRow')
@TableIndex(name: 'status_events_book_at', columns: {#bookId, #at})
class StatusEvents extends Table {
  TextColumn get id => text()();
  TextColumn get bookId => text()();
  TextColumn get fromStatus => textEnum<BookStatus>().nullable()();
  TextColumn get toStatus => textEnum<BookStatus>()();
  DateTimeColumn get at => dateTime()();
  BoolColumn get unsent => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('GoalRow')
class Goals extends Table with Synced {
  TextColumn get id => text()();
  TextColumn get targetKind => textEnum<GoalKind>()();
  RealColumn get targetValue => real()();
  TextColumn get dueOn => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PileSnapshotRow')
class PileSnapshots extends Table {
  TextColumn get day => text()();
  IntColumn get books => integer()();
  RealColumn get centimeters => real()();

  @override
  Set<Column<Object>> get primaryKey => {day};
}

@DataClassName('SyncStateRow')
class SyncState extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

@DataClassName('StashRow')
class ExploreStash extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

class StringListConverter extends TypeConverter<List<String>, String> {
  const new();

  @override
  List<String> fromSql(String fromDb) =>
      fromDb.isEmpty ? const [] : fromDb.split('\u001f');

  @override
  String toSql(List<String> value) => value.join('\u001f');
}

class BookReadsConverter extends TypeConverter<List<BookRead>, String> {
  const new();

  @override
  List<BookRead> fromSql(String fromDb) => [
    for (final read in jsonDecode(fromDb) as List<Object?>)
      if (read case {
        'startedAt': final String? started,
        'finishedAt': final String finished,
        'returnedAt': final String? returned,
      })
        BookRead(
          startedAt: started == null ? null : DateTime.parse(started),
          finishedAt: DateTime.parse(finished),
          returnedAt: returned == null ? null : DateTime.parse(returned),
        ),
  ];

  @override
  String toSql(List<BookRead> value) => jsonEncode([
    for (final read in value)
      {
        'startedAt': read.startedAt?.toUtc().toIso8601String(),
        'finishedAt': read.finishedAt.toUtc().toIso8601String(),
        'returnedAt': read.returnedAt?.toUtc().toIso8601String(),
      },
  ]);
}
