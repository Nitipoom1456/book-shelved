import 'dart:async';
import 'dart:typed_data';

import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/auth/auth_repository.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/book_repository.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/covers/cover_cache.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/pile_repository.dart';
import 'package:book_shelved/core/data/reading_goal.dart';
import 'package:book_shelved/core/data/reading_goal_repository.dart';
import 'package:book_shelved/core/data/spine/spine_color_service.dart';
import 'package:book_shelved/core/data/spine/spine_photo_store.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:book_shelved/core/motion/shake.dart';
import 'package:book_shelved/core/motion/tilt.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/share/image_share.dart';
import 'package:book_shelved/core/sound/gong.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/stores/bookstores.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'fake_explore_repository.dart';

class MockBookRepository extends Mock implements BookRepository;

class MockPileRepository extends Mock implements PileRepository;

class MockBookCatalog extends Mock implements BookCatalog;

class MockCoverPhotoStore extends Mock implements CoverPhotoStore;

class MockSpineColorService extends Mock implements SpineColorService;

class FakeSpinePhotoStore implements SpinePhotoStore {
  final saved = <String, Uint8List>{};

  @override
  Future<String> save(Uint8List png) async {
    final name = 'spine-${saved.length}.png';
    saved[name] = png;
    return name;
  }

  @override
  Future<Uint8List?> read(String name) async => saved[name];
}

class FakeCoverCache implements CoverCache {
  final kept = <String>{};

  @override
  ImageProvider imageOf(String url) => NetworkImage(url);

  @override
  bool isKept(String url) => kept.contains(url);

  @override
  Future<void> keepOnly(Set<String> urls) async {}
}

final class FakeGong extends Gong {
  @override
  bool soundOn = true;

  int plays = 0;

  final thuds = <double>[];

  final _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> watchSoundOn() => watchValue(() => soundOn, _changes.stream);

  @override
  Future<void> setSoundOn({required bool on}) async {
    soundOn = on;
    _changes.add(on);
  }

  @override
  Future<void> play() async => plays++;

  @override
  Future<void> playThud({required double loudness}) async =>
      thuds.add(loudness);
}

final class FakeTilt extends Tilt {
  @override
  bool tiltOn = true;

  int listeners = 0;
  final _changes = StreamController<bool>.broadcast();
  late final _samples = StreamController<TiltSample>.broadcast(
    onListen: () => listeners++,
    onCancel: () => listeners--,
  );

  void send(TiltSample sample) => _samples.add(sample);

  @override
  Stream<bool> watchTiltOn() => watchValue(() => tiltOn, _changes.stream);

  @override
  Future<void> setTiltOn({required bool on}) async {
    tiltOn = on;
    _changes.add(on);
  }

  @override
  Stream<TiltSample> samples() => _samples.stream;
}

class FakeHomeWidgets implements HomeWidgets {
  String? launchRoute;
  final shown = <Map<String, Object?>>[];
  final pictures = <Uint8List?>[];
  bool fails = false;
  final _taps = StreamController<String>.broadcast();

  void tap(String route) => _taps.add(route);

  @override
  Future<void> show(Map<String, Object?> card, {Uint8List? picture}) async {
    if (fails) throw StateError('no widgets');
    shown.add(card);
    pictures.add(picture);
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> takeLaunchRoute() async {
    final route = launchRoute;
    launchRoute = null;
    return route;
  }
}

final class FakeShake extends Shake {
  @override
  bool smashOn = true;

  int listeners = 0;
  final _changes = StreamController<bool>.broadcast();
  late final _samples = StreamController<ShakeSample>.broadcast(
    onListen: () => listeners++,
    onCancel: () => listeners--,
  );

  void send(ShakeSample sample) => _samples.add(sample);

  @override
  Stream<bool> watchSmashOn() => watchValue(() => smashOn, _changes.stream);

  @override
  Future<void> setSmashOn({required bool on}) async {
    smashOn = on;
    _changes.add(on);
  }

  @override
  Stream<ShakeSample> samples() => _samples.stream;
}

final class FakeBookstores extends Bookstores {
  @override
  List<BookStore> stores = defaultBookStores;

  @override
  StoreRegion region = StoreRegion.global;

  bool opens = true;
  final opened = <Uri>[];
  final _changes = StreamController<StoreRegion>.broadcast();

  @override
  Stream<StoreRegion> watchRegion() =>
      watchValue(() => region, _changes.stream);

  @override
  Future<void> setRegion(StoreRegion region) async {
    this.region = region;
    _changes.add(region);
  }

  @override
  Future<bool> open(Uri link) async {
    opened.add(link);
    return opens;
  }
}

final class FakeThemeStore extends ThemeStore {
  @override
  String? themeId;

  final seen = <String>{};
  bool announceSeasons = false;
  final _changes = StreamController<String?>.broadcast();

  @override
  Stream<String?> watchThemeId() => watchValue(() => themeId, _changes.stream);

  @override
  Future<void> setThemeId(String id) async {
    themeId = id;
    _changes.add(id);
  }

  @override
  CustomTheme? customTheme;

  final photos = <String, Uint8List>{};
  Exception? saveError;

  @override
  Future<void> saveCustomTheme(CustomTheme theme, {Uint8List? photo}) async {
    if (saveError case final error?) throw error;
    if (photo != null) photos[theme.photo!.file] = photo;
    customTheme = theme;
    await setThemeId(CustomTheme.id);
  }

  @override
  Future<Uint8List?> readPhoto(String file) async => photos[file];

  @override
  bool announced(String key) => !announceSeasons || seen.contains(key);

  @override
  Future<void> markAnnounced(String key) async => seen.add(key);
}

final class FakeImageShare extends ImageShare {
  final shared = <({Uint8List png, String name, Rect? origin})>[];
  Exception? error;

  @override
  Future<void> shareImage(
    Uint8List png, {
    required String name,
    Rect? origin,
  }) async {
    if (error case final error?) throw error;
    shared.add((png: png, name: name, origin: origin));
  }
}

final mainPile = Pile(
  id: Pile.defaultId,
  name: 'Main',
  sortOrder: 0,
  createdAt: DateTime.utc(2026),
);

final wishlistPile = Pile(
  id: Pile.defaultWishId,
  name: 'Wishlist',
  sortOrder: 1,
  createdAt: DateTime.utc(2026),
  kind: PileKind.wish,
);

Book storedBook(NewBook book, {String id = 'new-id'}) => Book(
  id: id,
  title: book.title,
  authors: book.authors,
  status: BookStatus.dong,
  pileId: book.pileId ?? Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
  pageCount: book.pageCount,
  coverUrl: book.coverUrl,
  coverPath: book.coverPath,
  isbn: book.isbn,
  googleBooksId: book.googleBooksId,
  pricePaid: book.pricePaid,
  purchasedAt: book.purchasedAt,
  dimensions: book.dimensions,
  sizeClass: book.sizeClass,
  spinePhoto: book.spinePhoto,
);

class FakeReadingGoals implements ReadingGoalRepository {
  ReadingGoal? goal;
  Exception? error;
  List<PileSnapshot> snapshots = [];
  DateTime now = DateTime.utc(2026, 12, 23, 9);
  final _changes = StreamController<ReadingGoal?>.broadcast();

  @override
  Stream<ReadingGoal?> watchGoal() => watchValue(() => goal, _changes.stream);

  @override
  Future<void> setGoal(GoalPlan plan) async =>
      _keep(ReadingGoal(id: 'goal-$now', plan: plan, createdAt: now));

  @override
  Future<void> changeGoal(String id, GoalPlan plan) async =>
      _keep(ReadingGoal(id: id, plan: plan, createdAt: goal!.createdAt));

  @override
  Future<void> removeGoal() async => _keep(null);

  @override
  Stream<List<PileSnapshot>> watchSnapshots() => Stream.value(snapshots);

  @override
  Future<void> recordSnapshot(PileSnapshot snapshot) async {
    if (error case final error?) throw error;
    snapshots.add(snapshot);
  }

  void _keep(ReadingGoal? next) {
    if (error case final error?) throw error;
    goal = next;
    _changes.add(next);
  }
}

final class FakeNotifications extends Notifications {
  @override
  NotificationSettings settings = const NotificationSettings(
    access: NotificationAccess.allowed,
  );

  bool ask = false;
  String? launchRoute;
  int permissionRequests = 0;
  int settingsOpened = 0;
  final _settings = StreamController<NotificationSettings>.broadcast();
  final tapped = StreamController<String>.broadcast();

  @override
  Stream<NotificationSettings> watchSettings() =>
      watchValue(() => settings, _settings.stream);

  @override
  Future<bool> shouldAsk() async => ask;

  @override
  Future<void> allow() async {
    permissionRequests++;
    _set(NotificationAccess.allowed);
  }

  @override
  Future<void> notNow() async => _set(NotificationAccess.later);

  @override
  Future<void> openPhoneSettings() async => settingsOpened++;

  @override
  Future<void> setEnabled(ReminderKind kind, {required bool on}) async {
    settings = NotificationSettings(
      access: settings.access,
      enabled: on ? {...settings.enabled, kind} : {...settings.enabled}
        ..remove(kind),
    );
    _settings.add(settings);
  }

  @override
  Stream<String> get taps => tapped.stream;

  @override
  Future<String?> takeLaunchRoute() async {
    final route = launchRoute;
    launchRoute = null;
    return route;
  }

  @override
  Future<void> refresh() async {}

  void _set(NotificationAccess access) {
    settings = NotificationSettings(access: access, enabled: settings.enabled);
    _settings.add(settings);
  }
}

final class FakeAuth implements AuthRepository {
  @override
  Set<SignInProvider> providers = {};

  @override
  Account? user;

  Exception? error;
  final signIns = <SignInProvider>[];
  final links = <SignInProvider>[];
  Account? linkedElsewhere;
  final _changes = StreamController<Account?>.broadcast();

  void show(Account? account) {
    user = account;
    _changes.add(account);
  }

  @override
  Stream<Account?> watchUser() => watchValue(() => user, _changes.stream);

  @override
  Future<bool> signIn(SignInProvider provider) async {
    signIns.add(provider);
    if (error case final error?) throw error;
    show(Account(id: 'u1', providers: {provider}));
    return true;
  }

  @override
  Future<bool> link(SignInProvider provider) async {
    links.add(provider);
    if (linkedElsewhere case final account?) show(account);
    if (error case final error?) throw error;
    show(Account(id: user!.id, providers: {...user!.providers, provider}));
    return true;
  }

  @override
  Future<void> signOut() async => show(null);

  @override
  Future<void> deleteAccount() async {
    if (error case final error?) throw error;
    show(null);
  }
}

class FakeShop implements LifetimeShop {
  new(this._entitlements);

  final LocalEntitlementService _entitlements;
  String? priceText = '฿399.00';
  PurchaseOutcome outcome = PurchaseOutcome.owned;
  Future<void>? working;
  int buys = 0;
  int restores = 0;

  @override
  bool isOpen = false;

  @override
  Future<String?> price() async => priceText;

  @override
  Future<PurchaseOutcome> buy() {
    buys++;
    return _answer();
  }

  @override
  Future<PurchaseOutcome> restore() {
    restores++;
    return _answer();
  }

  Future<PurchaseOutcome> _answer() async {
    await working;
    if (outcome == PurchaseOutcome.owned) {
      _entitlements.setForDevelopment(Entitlement.lifetime);
    }
    return outcome;
  }
}

final class FakeSync implements SyncService {
  @override
  SyncStatus status = SyncStatus.off;

  SyncStatus after = SyncStatus.synced;
  int asked = 0;
  Future<void>? working;
  final answers = <bool>[];
  int aside = 0;
  final _changes = StreamController<SyncStatus>.broadcast();
  final _moves = StreamController<MoveIn?>.broadcast();
  final _asides = StreamController<int>.broadcast();

  @override
  MoveIn? moveIn;

  void move(MoveIn? next) {
    moveIn = next;
    _moves.add(next);
  }

  @override
  Stream<MoveIn?> watchMoveIn() => watchValue(() => moveIn, _moves.stream);

  @override
  Future<void> answer({required bool merge}) async => answers.add(merge);

  @override
  Stream<int> watchAside() => watchValue(() => aside, _asides.stream);

  @override
  Future<void> bringBack() async => _asides.add(aside = 0);

  void show(SyncStatus next) {
    status = next;
    _changes.add(next);
  }

  @override
  Stream<SyncStatus> watchStatus() => watchValue(() => status, _changes.stream);

  @override
  Future<void> syncNow() async {
    asked++;
    show(SyncStatus.syncing);
    await working;
    show(after);
  }
}

class AppDependencies {
  new() {
    registerFallbackValue(const NewBook(title: 'fallback'));
    registerFallbackValue(storedBook(const NewBook(title: 'fallback')));
    registerFallbackValue(const BrowseQuery.subject('fallback'));
    registerFallbackValue(const NetworkImage('https://covers.example'));
    registerFallbackValue(CoverPhotoSource.camera);
    registerFallbackValue(<BookStatus>{});
    when(piles.watchPiles).thenAnswer((_) => Stream.value([mainPile]));
    when(piles.watchStackCounts).thenAnswer((_) => Stream.value({}));
    when(() => piles.watchScatter(any())).thenAnswer((_) => Stream.value([]));
    when(() => books.watchPile(any())).thenAnswer((_) => Stream.value([]));
    when(books.watchDesk).thenAnswer((_) => Stream.value([]));
    when(books.watchShelf).thenAnswer((_) => Stream.value([]));
    when(() => books.watchBook(any())).thenAnswer((_) => Stream.value(null));
    when(books.watchLibrary).thenAnswer((_) => const Stream.empty());
    when(() => books.watchUnread(at: any(named: 'at')))
        .thenAnswer((_) => Stream.value([]));
    when(
      () => books.findDuplicate(
        isbn: any(named: 'isbn'),
        title: any(named: 'title'),
        authors: any(named: 'authors'),
      ),
    ).thenAnswer((_) async => null);
    when(books.watchCoverUrls).thenAnswer((_) => const Stream.empty());
    when(() => books.booksWithStatus(any())).thenAnswer((_) async => []);
    when(() => catalog.search(any())).thenAnswer((_) async => []);
    when(() => catalog.browse(any())).thenAnswer((_) async => []);
    when(() => catalog.volume(any())).thenAnswer((_) async => null);
    when(() => catalog.lookupIsbn(any())).thenAnswer((_) async => []);
    when(() => books.addBook(any())).thenAnswer(
      (call) async => storedBook(call.positionalArguments.single as NewBook),
    );
    when(() => spineColors.extractDominantColor(any()))
        .thenAnswer((_) async => null);
    when(() => spineColors.ensureSpineColor(any()))
        .thenAnswer((call) async => call.positionalArguments.single as Book);
  }

  final books = MockBookRepository();
  final piles = MockPileRepository();
  final catalog = MockBookCatalog();
  final covers = MockCoverPhotoStore();
  final explore = FakeExploreRepository();
  final goals = FakeReadingGoals();
  final spineColors = MockSpineColorService();
  final coverCache = FakeCoverCache();
  final spinePhotos = FakeSpinePhotoStore();
  final entitlements = LocalEntitlementService();
  late final shop = FakeShop(entitlements);
  final auth = FakeAuth();
  final sync = FakeSync();
  final gong = FakeGong();
  final notifications = FakeNotifications();
  final homeWidgets = FakeHomeWidgets();
  final themes = FakeThemeStore();
  final tilt = FakeTilt();
  final shake = FakeShake();
  final stores = FakeBookstores();
  final share = FakeImageShare();
  WrappedSeason season = WrappedSeason(now: () => DateTime(2026, 11, 20));

  List<RepositoryProvider<Object>> get providers => [
    RepositoryProvider<BookRepository>.value(value: books),
    RepositoryProvider<PileRepository>.value(value: piles),
    RepositoryProvider<ExploreRepository>.value(value: explore),
    RepositoryProvider<ReadingGoalRepository>.value(value: goals),
    RepositoryProvider<BookCatalog>.value(value: catalog),
    RepositoryProvider<CoverPhotoStore>.value(value: covers),
    RepositoryProvider<CoverCache>.value(value: coverCache),
    RepositoryProvider<SpineColorService>.value(value: spineColors),
    RepositoryProvider<SpinePhotoStore>.value(value: spinePhotos),
    RepositoryProvider<EntitlementService>.value(value: entitlements),
    RepositoryProvider<LifetimeShop>.value(value: shop),
    RepositoryProvider<AuthRepository>.value(value: auth),
    RepositoryProvider<SyncService>.value(value: sync),
    RepositoryProvider<Gong>.value(value: gong),
    RepositoryProvider<Notifications>.value(value: notifications),
    RepositoryProvider<HomeWidgets>.value(value: homeWidgets),
    RepositoryProvider<ThemeStore>.value(value: themes),
    RepositoryProvider<Tilt>.value(value: tilt),
    RepositoryProvider<Shake>.value(value: shake),
    RepositoryProvider<Bookstores>.value(value: stores),
    RepositoryProvider<ImageShare>.value(value: share),
    RepositoryProvider<WrappedSeason>.value(value: season),
  ];

  NewBook get savedBook =>
      verify(() => books.addBook(captureAny())).captured.single as NewBook;
}
