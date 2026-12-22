import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/tables.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

String newId() => const Uuid().v7();

extension LocalEdits on AppDatabase {
  Future<void> edit<T extends Synced, D>(
    TableInfo<T, D> table,
    Expression<bool> which,
    UpdateCompanion<D> change, {
    required DateTime at,
  }) => _stamp(
    table,
    which,
    change,
    (next) => FunctionCallExpression('max', [
      Constant(at.millisecondsSinceEpoch),
      next,
    ]),
  );

  Future<void> derive<T extends Synced, D>(
    TableInfo<T, D> table,
    Expression<bool> which,
    UpdateCompanion<D> change,
  ) => _stamp(table, which, change, (next) => next);

  Future<void> recordStatus(
    String bookId, {
    required BookStatus? from,
    required BookStatus to,
    required DateTime at,
  }) => into(statusEvents).insert(
    StatusEventsCompanion.insert(
      id: newId(),
      bookId: bookId,
      fromStatus: Value(from),
      toStatus: to,
      at: at,
    ),
  );

  Future<void> _stamp<T extends Synced, D>(
    TableInfo<T, D> table,
    Expression<bool> which,
    UpdateCompanion<D> change,
    Expression<int> Function(Expression<int> next) updatedAt,
  ) async {
    final values = change.toColumns(true);
    final differs = [
      for (final MapEntry(:key, :value) in values.entries)
        table.columnsByName[key]!.isNotExp(value),
    ].reduce((a, b) => a | b);
    final next = table.asDslTable.updatedAt + const Constant(1);
    await (update(table)..where((_) => which & differs)).write(
      RawValuesInsertable({
        ...values,
        'updated_at': updatedAt(next),
        'unsent': const Constant(true),
      }),
    );
  }
}
