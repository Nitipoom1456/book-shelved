import 'dart:convert';

import 'package:book_shelved/core/api/generated/exports.dart' as api;
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_size.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:drift/drift.dart';

typedef UnsentRow = ({String id, int version, Map<String, Object?> json});

abstract class SyncTable {
  const new(this.database);

  static List<SyncTable> of(AppDatabase database) => [
    PilesSync(database),
    BooksSync(database),
    StatusEventsSync(database),
    ExploreSwipesSync(database),
    GoalsSync(database),
  ];

  final AppDatabase database;

  String get name;

  Future<List<UnsentRow>> unsent();

  Future<void> markSent(UnsentRow row);

  Future<void> markAllUnsent();

  Future<void> setAside();

  Future<void> dropSentExcept(Set<String> ids);

  Future<void> Function() read(Map<String, Object?> json);
}

class PilesSync extends SyncTable {
  const new(super.database);

  $PilesTable get _piles => database.piles;

  static final List<String> _defaults = [
    for (final kind in PileKind.values) kind.defaultPileId,
  ];

  @override
  String get name => 'piles';

  @override
  Future<List<UnsentRow>> unsent() async {
    final query = database.select(_piles)
      ..where((p) => p.unsent & p.aside.not());
    return [
      for (final row in await query.get())
        (id: row.id, version: row.updatedAt, json: _json(row)),
    ];
  }

  @override
  Future<void> markSent(UnsentRow row) =>
      (database.update(_piles)..where(
            (p) => p.id.equals(row.id) & p.updatedAt.equals(row.version),
          ))
          .write(const PilesCompanion(unsent: Value(false)));

  @override
  Future<void> markAllUnsent() =>
      database.update(_piles).write(const PilesCompanion(unsent: Value(true)));

  @override
  Future<void> setAside() async {
    await (database.update(_piles)..where((p) => p.id.isNotIn(_defaults)))
        .write(const PilesCompanion(aside: Value(true)));
    await (database.update(_piles)..where((p) => p.id.isIn(_defaults))).write(
      const PilesCompanion(unsent: Value(false)),
    );
  }

  @override
  Future<void> dropSentExcept(Set<String> ids) async {
    final sent = database.select(_piles)
      ..where(
        (p) => p.unsent.not() & p.deletedAt.isNull() & p.id.isNotIn(_defaults),
      );
    for (final row in await sent.get()) {
      if (ids.contains(row.id)) continue;
      await (database.update(_piles)..where((p) => p.id.equals(row.id))).write(
        PilesCompanion(deletedAt: Value(row.updatedAt)),
      );
    }
  }

  @override
  Future<void> Function() read(Map<String, Object?> json) {
    final item = api.Pile.fromJson(json);
    return () => _apply(item);
  }

  Future<void> _apply(api.Pile item) async {
    final query = database.select(_piles)..where((p) => p.id.equals(item.id));
    final local = await query.getSingleOrNull();
    if (local != null) {
      if (local.unsent && local.updatedAt > item.updatedAt.ms) {
        await (database.update(_piles)
              ..where((p) => p.id.equals(item.id) & p.aside))
            .write(const PilesCompanion(aside: Value(false)));
        return;
      }
      if (!local.unsent && _alike(_json(local), item.toJson())) return;
    }
    await database
        .into(_piles)
        .insertOnConflictUpdate(
          PilesCompanion.insert(
            id: item.id,
            name: item.name,
            sortOrder: item.sortOrder,
            createdAt: item.createdAt.value,
            kind: Value(PileKind.values.byName(item.kind.value)),
            orderMode: Value(switch (item.orderMode) {
              api.PileOrderMode.default2 => PileOrderMode.defaultOrder,
              api.PileOrderMode.custom => PileOrderMode.custom,
            }),
            spineFinish: Value(SpineFinish.named(item.spineFinish)),
            updatedAt: Value(item.updatedAt.ms),
            deletedAt: Value(item.deletedAt?.ms),
            unsent: const Value(false),
            aside: const Value(false),
          ),
        );
  }

  static Map<String, Object?> _json(PileRow row) => api.Pile(
    id: row.id,
    updatedAt: _stamp(row.updatedAt),
    deletedAt: _stampOrNull(row.deletedAt),
    name: row.name,
    kind: api.PileKind.fromJson(row.kind.name),
    orderMode: switch (row.orderMode) {
      PileOrderMode.defaultOrder => api.PileOrderMode.default2,
      PileOrderMode.custom => api.PileOrderMode.custom,
    },
    sortOrder: row.sortOrder,
    spineFinish: row.spineFinish?.name,
    createdAt: _time(row.createdAt),
  ).toJson();
}

class BooksSync extends SyncTable {
  const new(super.database);

  $BooksTable get _books => database.books;

  @override
  String get name => 'books';

  @override
  Future<List<UnsentRow>> unsent() async {
    final query = database.select(_books)
      ..where((b) => b.unsent & b.aside.not());
    return [
      for (final row in await query.get())
        (id: row.id, version: row.updatedAt, json: _json(row)),
    ];
  }

  @override
  Future<void> markSent(UnsentRow row) =>
      (database.update(_books)..where(
            (b) => b.id.equals(row.id) & b.updatedAt.equals(row.version),
          ))
          .write(const BooksCompanion(unsent: Value(false)));

  @override
  Future<void> markAllUnsent() =>
      database.update(_books).write(const BooksCompanion(unsent: Value(true)));

  @override
  Future<void> setAside() =>
      database.update(_books).write(const BooksCompanion(aside: Value(true)));

  @override
  Future<void> dropSentExcept(Set<String> ids) async {
    final sent = database.select(_books)
      ..where((b) => b.unsent.not() & b.deletedAt.isNull());
    for (final row in await sent.get()) {
      if (ids.contains(row.id)) continue;
      await (database.update(_books)..where((b) => b.id.equals(row.id))).write(
        BooksCompanion(deletedAt: Value(row.updatedAt)),
      );
    }
  }

  @override
  Future<void> Function() read(Map<String, Object?> json) {
    final item = api.Book.fromJson(json);
    return () => _apply(item);
  }

  Future<void> _apply(api.Book item) async {
    final query = database.select(_books)..where((b) => b.id.equals(item.id));
    final local = await query.getSingleOrNull();
    if (local != null) {
      if (local.unsent && local.updatedAt > item.updatedAt.ms) {
        await (database.update(_books)
              ..where((b) => b.id.equals(item.id) & b.aside))
            .write(const BooksCompanion(aside: Value(false)));
        return;
      }
      if (!local.unsent && _alike(_json(local), item.toJson())) return;
    }
    await database
        .into(_books)
        .insertOnConflictUpdate(
          BooksCompanion.insert(
            id: item.id,
            title: item.title,
            authors: item.authors,
            status: BookStatus.values.byName(item.status.value),
            pileId: item.pileId,
            addedAt: item.addedAt.value,
            pageCount: Value(item.pageCount),
            coverUrl: Value(item.coverUrl),
            isbn: Value(item.isbn),
            googleBooksId: Value(item.googleBooksId),
            pricePaid: Value(item.pricePaid?.toDouble()),
            purchasedAt: Value(item.purchasedAt?.value),
            startedAt: Value(item.startedAt?.value),
            finishedAt: Value(item.finishedAt?.value),
            pastReads: Value([
              for (final read in item.pastReads)
                BookRead(
                  startedAt: read.startedAt?.value,
                  finishedAt: read.finishedAt.value,
                  returnedAt: read.returnedAt?.value,
                ),
            ]),
            rating: Value(item.rating),
            notes: Value(item.note),
            sortOrder: Value(item.sortOrder),
            categories: Value(item.categories),
            heightMm: Value(item.heightMm?.toDouble()),
            widthMm: Value(item.widthMm?.toDouble()),
            thicknessMm: Value(item.thicknessMm?.toDouble()),
            sizeClass: Value(SizeClass.values.asNameMap()[item.sizeClass]),
            spineColor: Value(item.spineColor ?? local?.spineColor),
            spinePhoto: item.spinePhotoKey == local?.spinePhotoKey
                ? const Value.absent()
                : const Value(null),
            spinePhotoKey: Value(item.spinePhotoKey),
            coverPath:
                item.coverPhotoKey == local?.coverPhotoKey ||
                    item.coverPhotoKey == null
                ? const Value.absent()
                : const Value(null),
            coverPhotoKey: Value(item.coverPhotoKey),
            spineFinish: Value(SpineFinish.named(item.spineFinish)),
            updatedAt: Value(item.updatedAt.ms),
            deletedAt: Value(item.deletedAt?.ms),
            unsent: const Value(false),
            aside: const Value(false),
          ),
        );
  }

  static Map<String, Object?> _json(BookRow row) => api.Book(
    id: row.id,
    updatedAt: _stamp(row.updatedAt),
    deletedAt: _stampOrNull(row.deletedAt),
    pileId: row.pileId,
    title: row.title,
    authors: row.authors,
    categories: row.categories,
    status: api.BookStatus.fromJson(row.status.name),
    isbn: row.isbn,
    googleBooksId: row.googleBooksId,
    pageCount: row.pageCount,
    coverUrl: row.coverUrl,
    pricePaid: row.pricePaid,
    purchasedAt: _timeOrNull(row.purchasedAt),
    addedAt: _time(row.addedAt),
    startedAt: _timeOrNull(row.startedAt),
    finishedAt: _timeOrNull(row.finishedAt),
    pastReads: [
      for (final read in row.pastReads)
        api.BookRead(
          startedAt: _timeOrNull(read.startedAt),
          finishedAt: _time(read.finishedAt),
          returnedAt: _timeOrNull(read.returnedAt),
        ),
    ],
    rating: row.rating,
    note: row.notes,
    sortOrder: row.sortOrder,
    heightMm: row.heightMm,
    widthMm: row.widthMm,
    thicknessMm: row.thicknessMm,
    sizeClass: row.sizeClass?.name,
    spineColor: row.spineColor,
    spinePhotoKey: row.spinePhotoKey,
    coverPhotoKey: row.coverPhotoKey,
    spineFinish: row.spineFinish?.name,
  ).toJson();
}

class StatusEventsSync extends SyncTable {
  const new(super.database);

  $StatusEventsTable get _events => database.statusEvents;

  @override
  String get name => 'status-events';

  @override
  Future<List<UnsentRow>> unsent() async {
    final aside = database.selectOnly(database.books)
      ..addColumns([database.books.id])
      ..where(database.books.aside);
    final query = database.select(_events)
      ..where((e) => e.unsent & e.bookId.isNotInQuery(aside));
    return [
      for (final row in await query.get())
        (
          id: row.id,
          version: 0,
          json: api.StatusEvent(
            id: row.id,
            bookId: row.bookId,
            fromStatus: switch (row.fromStatus) {
              null => null,
              final from => api.BookStatus.fromJson(from.name),
            },
            toStatus: api.BookStatus.fromJson(row.toStatus.name),
            occurredAt: _time(row.at),
          ).toJson(),
        ),
    ];
  }

  @override
  Future<void> markSent(UnsentRow row) =>
      (database.update(_events)..where((e) => e.id.equals(row.id))).write(
        const StatusEventsCompanion(unsent: Value(false)),
      );

  @override
  Future<void> markAllUnsent() => database
      .update(_events)
      .write(const StatusEventsCompanion(unsent: Value(true)));

  @override
  Future<void> setAside() async {}

  @override
  Future<void> dropSentExcept(Set<String> ids) async {}

  @override
  Future<void> Function() read(Map<String, Object?> json) {
    final item = api.StatusEvent.fromJson(json);
    return () => database
        .into(_events)
        .insert(
          StatusEventsCompanion.insert(
            id: item.id,
            bookId: item.bookId,
            fromStatus: Value(switch (item.fromStatus) {
              null => null,
              final from => BookStatus.values.byName(from.value),
            }),
            toStatus: BookStatus.values.byName(item.toStatus.value),
            at: item.occurredAt.value,
            unsent: const Value(false),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
}

class ExploreSwipesSync extends SyncTable {
  const new(super.database);

  static const Map<SwipeDirection, api.SwipeDirection> _directions = {
    SwipeDirection.want: api.SwipeDirection.right,
    SwipeDirection.skip: api.SwipeDirection.left,
    SwipeDirection.have: api.SwipeDirection.up,
  };

  $ExploreSwipesTable get _swipes => database.exploreSwipes;

  @override
  String get name => 'explore-swipes';

  @override
  Future<List<UnsentRow>> unsent() async {
    final query = database.select(_swipes)..where((s) => s.unsent);
    return [
      for (final row in await query.get())
        (
          id: row.id,
          version: row.deletedAt ?? 0,
          json: api.ExploreSwipe(
            id: row.id,
            bookKey: row.bookKey,
            title: row.title,
            authors: row.authors,
            direction: _directions[row.direction]!,
            reason: row.reason,
            swipedAt: _time(row.at),
            deletedAt: _stampOrNull(row.deletedAt),
          ).toJson(),
        ),
    ];
  }

  @override
  Future<void> markSent(UnsentRow row) =>
      (database.update(_swipes)..where(
            (s) =>
                s.id.equals(row.id) &
                coalesce([s.deletedAt, const Constant(0)]).equals(row.version),
          ))
          .write(const ExploreSwipesCompanion(unsent: Value(false)));

  @override
  Future<void> markAllUnsent() => database
      .update(_swipes)
      .write(const ExploreSwipesCompanion(unsent: Value(true)));

  @override
  Future<void> setAside() => database
      .update(_swipes)
      .write(const ExploreSwipesCompanion(unsent: Value(false)));

  @override
  Future<void> dropSentExcept(Set<String> ids) async {
    final sent = database.select(_swipes)
      ..where((s) => s.unsent.not() & s.deletedAt.isNull());
    for (final row in await sent.get()) {
      if (ids.contains(row.id)) continue;
      await (database.update(_swipes)..where((s) => s.id.equals(row.id))).write(
        ExploreSwipesCompanion(deletedAt: Value(row.at.millisecondsSinceEpoch)),
      );
    }
  }

  @override
  Future<void> Function() read(Map<String, Object?> json) {
    final item = api.ExploreSwipe.fromJson(json);
    return () => _apply(item);
  }

  Future<void> _apply(api.ExploreSwipe item) async {
    final deletedAt = Value(item.deletedAt?.ms);
    await database
        .into(_swipes)
        .insert(
          ExploreSwipesCompanion.insert(
            id: item.id,
            bookKey: item.bookKey,
            title: item.title,
            authors: item.authors,
            direction: _directions.entries
                .firstWhere((entry) => entry.value == item.direction)
                .key,
            at: item.swipedAt.value,
            reason: Value(item.reason),
            deletedAt: deletedAt,
            unsent: const Value(false),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    if (item.deletedAt == null) return;
    await (database.update(
      _swipes,
    )..where((s) => s.id.equals(item.id) & s.deletedAt.isNull())).write(
      ExploreSwipesCompanion(deletedAt: deletedAt, unsent: const Value(false)),
    );
  }
}

class GoalsSync extends SyncTable {
  const new(super.database);

  $GoalsTable get _goals => database.goals;

  @override
  String get name => 'goals';

  @override
  Future<List<UnsentRow>> unsent() async {
    final query = database.select(_goals)
      ..where((g) => g.unsent & g.aside.not());
    return [
      for (final row in await query.get())
        (id: row.id, version: row.updatedAt, json: _json(row)),
    ];
  }

  @override
  Future<void> markSent(UnsentRow row) =>
      (database.update(_goals)..where(
            (g) => g.id.equals(row.id) & g.updatedAt.equals(row.version),
          ))
          .write(const GoalsCompanion(unsent: Value(false)));

  @override
  Future<void> markAllUnsent() =>
      database.update(_goals).write(const GoalsCompanion(unsent: Value(true)));

  @override
  Future<void> setAside() =>
      database.update(_goals).write(const GoalsCompanion(aside: Value(true)));

  @override
  Future<void> dropSentExcept(Set<String> ids) =>
      (database.update(_goals)..where(
            (g) => g.unsent.not() & g.deletedAt.isNull() & g.id.isNotIn(ids),
          ))
          .write(GoalsCompanion.custom(deletedAt: _goals.updatedAt));

  @override
  Future<void> Function() read(Map<String, Object?> json) {
    final item = api.Goal.fromJson(json);
    return () => _apply(item);
  }

  Future<void> _apply(api.Goal item) async {
    final query = database.select(_goals)..where((g) => g.id.equals(item.id));
    final local = await query.getSingleOrNull();
    if (local != null) {
      if (local.unsent && local.updatedAt > item.updatedAt.ms) {
        await (database.update(_goals)
              ..where((g) => g.id.equals(item.id) & g.aside))
            .write(const GoalsCompanion(aside: Value(false)));
        return;
      }
      if (!local.unsent && _alike(_json(local), item.toJson())) return;
    }
    await database
        .into(_goals)
        .insertOnConflictUpdate(
          GoalsCompanion.insert(
            id: item.id,
            targetKind: switch (item.targetKind) {
              api.GoalTargetKind.books => GoalKind.books,
              api.GoalTargetKind.heightCm => GoalKind.height,
            },
            targetValue: item.targetValue.toDouble(),
            dueOn: item.dueOn,
            createdAt: item.createdAt.value,
            updatedAt: Value(item.updatedAt.ms),
            deletedAt: Value(item.deletedAt?.ms),
            unsent: const Value(false),
            aside: const Value(false),
          ),
        );
  }

  static Map<String, Object?> _json(GoalRow row) => api.Goal(
    id: row.id,
    updatedAt: _stamp(row.updatedAt),
    deletedAt: _stampOrNull(row.deletedAt),
    targetKind: switch (row.targetKind) {
      GoalKind.books => api.GoalTargetKind.books,
      GoalKind.height => api.GoalTargetKind.heightCm,
    },
    targetValue: row.targetValue,
    dueOn: row.dueOn,
    createdAt: _time(row.createdAt),
  ).toJson();
}

bool _alike(Map<String, Object?> local, Map<String, Object?> item) =>
    jsonEncode(local) == jsonEncode(item);

api.Timestamp _stamp(int ms) =>
    api.Timestamp(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));

api.Timestamp? _stampOrNull(int? ms) => ms == null ? null : _stamp(ms);

api.Timestamp _time(DateTime time) => _stamp(time.millisecondsSinceEpoch);

api.Timestamp? _timeOrNull(DateTime? time) => time == null ? null : _time(time);

extension on api.Timestamp {
  int get ms => value.millisecondsSinceEpoch;
}
