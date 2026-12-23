import 'dart:async';
import 'dart:typed_data';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/custom_theme_builder.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_photo_maker.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ThemeEditorMode { mix, photo }

enum ThemeEditorProblem { denied, unreadable, notSaved }

enum ThemeEditorOutcome { saved, needsLifetime, failed }

class ThemeEditorState extends Equatable {
  const new({
    required this.mode,
    required this.draft,
    this.books = const [],
    this.busy = false,
    this.problem,
  });

  final ThemeEditorMode mode;
  final CustomTheme draft;
  final List<Book> books;
  final bool busy;
  final ThemeEditorProblem? problem;

  CustomTheme get theme => switch (mode) {
    ThemeEditorMode.mix => draft.copyWith(photo: () => null, accentShift: 0),
    ThemeEditorMode.photo => draft,
  };

  bool get canSave =>
      !busy && (mode == ThemeEditorMode.mix || draft.photo != null);

  ThemeEditorState copyWith({
    ThemeEditorMode? mode,
    CustomTheme? draft,
    List<Book>? books,
    bool? busy,
    ThemeEditorProblem? Function()? problem,
  }) => ThemeEditorState(
    mode: mode ?? this.mode,
    draft: draft ?? this.draft,
    books: books ?? this.books,
    busy: busy ?? this.busy,
    problem: problem == null ? this.problem : problem(),
  );

  @override
  List<Object?> get props => [mode, draft, books, busy, problem];
}

class ThemeEditorCubit extends Cubit<ThemeEditorState> {
  new({
    required this._themes,
    required this._store,
    required this._photos,
    required this._books,
    this._makePhoto = ThemePhotoMaker.fromFile,
  }) : super(_opening(_store.customTheme)) {
    _loadBooks().ignore();
  }

  static const mostBooks = 4;

  final ThemeCubit _themes;
  final ThemeStore _store;
  final CoverPhotoStore _photos;
  final BookRepository _books;
  final Future<MadeThemePhoto?> Function(String path) _makePhoto;

  late final _builder = CustomThemeBuilder(
    (file) async => _bytesOf(file) ?? await _store.readPhoto(file),
  );
  MadeThemePhoto? _picked;

  static ThemeEditorState _opening(CustomTheme? saved) => ThemeEditorState(
    mode: saved?.photo == null ? ThemeEditorMode.mix : ThemeEditorMode.photo,
    draft: saved ?? const CustomTheme(),
  );

  AppTheme get preview => _builder.build(state.theme);

  Uint8List? _bytesOf(String? file) =>
      file != null && _picked?.photo.file == file ? _picked!.png : null;

  Future<void> _loadBooks() async {
    final waiting = await _books.booksWithStatus({BookStatus.dong});
    if (isClosed) return;
    emit(state.copyWith(books: waiting.take(mostBooks).toList()));
  }

  void setMode(ThemeEditorMode mode) =>
      emit(state.copyWith(mode: mode, problem: () => null));

  void setScene(ThemeScene scene) =>
      emit(state.copyWith(draft: state.draft.copyWith(scene: scene)));

  void setPalette(String id) =>
      emit(state.copyWith(draft: state.draft.copyWith(paletteId: id)));

  void nudgeAccent(double shift) =>
      emit(state.copyWith(draft: state.draft.copyWith(accentShift: shift)));

  Future<void> pickPhoto() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, problem: () => null));
    ThemeEditorProblem? problem;
    MadeThemePhoto? made;
    try {
      final path = await _photos.pick(CoverPhotoSource.gallery);
      if (path != null) {
        made = await _makePhoto(path);
        if (made == null) problem = ThemeEditorProblem.unreadable;
      }
    } on CoverPhotoAccessDenied {
      problem = ThemeEditorProblem.denied;
    } on Exception {
      problem = ThemeEditorProblem.unreadable;
    }
    if (isClosed) return;
    _picked = made ?? _picked;
    emit(
      state.copyWith(
        busy: false,
        problem: () => problem,
        draft: made == null
            ? null
            : state.draft.copyWith(photo: () => made!.photo, accentShift: 0),
      ),
    );
  }

  Future<ThemeEditorOutcome?> save() async {
    if (!state.canSave) return null;
    final theme = state.theme;
    emit(state.copyWith(busy: true, problem: () => null));
    ThemeEditorOutcome outcome;
    try {
      final saved = await _themes.saveCustom(
        theme,
        photo: _bytesOf(theme.photo?.file),
      );
      outcome = saved
          ? ThemeEditorOutcome.saved
          : ThemeEditorOutcome.needsLifetime;
    } on Exception {
      outcome = ThemeEditorOutcome.failed;
    }
    if (isClosed) return outcome;
    emit(
      state.copyWith(
        busy: false,
        problem: () => outcome == ThemeEditorOutcome.failed
            ? ThemeEditorProblem.notSaved
            : null,
      ),
    );
    return outcome;
  }
}
