import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/api/generated/exports.dart' as api;
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/local_edits.dart';
import 'package:book_shelved/core/data/drift/pile_queries.dart';
import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/data/photos/photo_shrinker.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

class PhotoSync {
  new({
    required this._database,
    required this._api,
    required this._storage,
    required PhotoFolder covers,
    required PhotoFolder spines,
  }) : _kinds = [
         _PhotoKind(
           folder: covers,
           file: _database.books.coverPath,
           key: _database.books.coverPhotoKey,
           change: ({
             file = const Value.absent(),
             key = const Value.absent(),
           }) => BooksCompanion(coverPath: file, coverPhotoKey: key),
         ),
         _PhotoKind(
           folder: spines,
           file: _database.books.spinePhoto,
           key: _database.books.spinePhotoKey,
           change: ({
             file = const Value.absent(),
             key = const Value.absent(),
           }) => BooksCompanion(spinePhoto: file, spinePhotoKey: key),
         ),
       ];

  static const path = '/v1/uploads/covers';
  static const timeout = Duration(seconds: 60);

  final AppDatabase _database;
  final ApiClient _api;
  final http.Client _storage;
  final List<_PhotoKind> _kinds;
  final _unusable = <String>{};

  $BooksTable get _books => _database.books;

  Future<void> forgetKeys({required bool aside}) =>
      (_database.update(_books)..where((b) => b.aside.equals(aside))).write(
        const BooksCompanion(
          coverPhotoKey: Value(null),
          spinePhotoKey: Value(null),
        ),
      );

  Future<bool> upload({
    required void Function() stillAllowed,
    required bool Function() pausing,
  }) async {
    var uploaded = false;
    for (final kind in _kinds) {
      for (final (book, file) in await _having(kind.file, without: kind.key)) {
        if (pausing()) return uploaded;
        final original = await kind.folder.read(file);
        final photo = original == null
            ? null
            : await PhotoShrinker.shrink(original);
        if (photo == null) {
          _unusable.add(file);
          continue;
        }
        stillAllowed();
        final key = await _send(photo);
        await _database.transaction(() async {
          stillAllowed();
          await _database.derive(
            _books,
            _books.id.equals(book) & kind.file.equals(file) & kind.key.isNull(),
            kind.change(key: Value(key)),
          );
        });
        uploaded = true;
      }
    }
    return uploaded;
  }

  Future<void> download({
    required void Function() stillAllowed,
    required bool Function() pausing,
  }) async {
    for (final kind in _kinds) {
      for (final (book, key) in await _having(kind.key, without: kind.file)) {
        if (pausing()) return;
        stillAllowed();
        final photo = await _receive(key);
        if (photo == null) {
          _unusable.add(key);
          continue;
        }
        final file = await kind.folder.save(photo);
        await _database.transaction(() async {
          stillAllowed();
          await (_database.update(_books)..where(
                (b) =>
                    b.id.equals(book) &
                    kind.key.equals(key) &
                    kind.file.isNull(),
              ))
              .write(kind.change(file: Value(file)));
        });
      }
    }
  }

  Future<List<(String book, String value)>> _having(
    GeneratedColumn<String> column, {
    required GeneratedColumn<String> without,
  }) async {
    final query = _database.selectOnly(_books)
      ..addColumns([_books.id, column])
      ..where(_database.isLiveBook & column.isNotNull() & without.isNull());
    return [
      for (final row in await query.get())
        if (!_unusable.contains(row.read(column)))
          (row.read(_books.id)!, row.read(column)!),
    ];
  }

  Future<String> _send(Uint8List photo) async {
    const type = api.PhotoType.imageJpeg;
    final link = await _api.post(
      path,
      api.Photo(contentType: type, size: photo.length).toJson(),
      read: api.UploadLink.fromJson,
    );
    await _reach(
      () => _storage.put(
        Uri.parse(link.url),
        headers: {'content-type': type.value},
        body: photo,
      ),
    );
    return link.key;
  }

  Future<Uint8List?> _receive(String key) async {
    try {
      final link = await _api.get(
        '$path?key=${Uri.encodeQueryComponent(key)}',
        read: api.DownloadLink.fromJson,
      );
      final answer = await _reach(() => _storage.get(Uri.parse(link.url)));
      return answer.bodyBytes;
    } on ApiProblem catch (problem) {
      if (problem.status == 404) return null;
      rethrow;
    }
  }

  static Future<http.Response> _reach(
    Future<http.Response> Function() ask,
  ) async {
    final http.Response answer;
    try {
      answer = await ask().timeout(timeout);
    } on Exception {
      throw const ApiProblem(status: ApiProblem.unreachable);
    }
    if (answer.statusCode != 200) throw ApiProblem(status: answer.statusCode);
    return answer;
  }
}

class _PhotoKind {
  const new({
    required this.folder,
    required this.file,
    required this.key,
    required this.change,
  });

  final PhotoFolder folder;
  final GeneratedColumn<String> file;
  final GeneratedColumn<String> key;
  final BooksCompanion Function({Value<String?> file, Value<String?> key})
  change;
}
