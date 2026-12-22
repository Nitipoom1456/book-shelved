import 'dart:convert';

import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_repository.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/features/explore/explore_card.dart';
import 'package:book_shelved/features/explore/explore_recommender.dart';
import 'package:flutter/services.dart';

typedef Deal = ({List<ExploreCard> cards, bool offline, int next});

class ExploreDealer {
  new(this._catalog, this._explore, {AssetBundle? assets})
    : _assets = assets ?? rootBundle;

  static const favouritesAsset = 'assets/explore/thai_favourites.json';
  static const prefetched = 20;
  static const offlineCards = 12;
  static const _enough = 12;
  static const _rounds = 3;

  final BookCatalog _catalog;
  final ExploreRepository _explore;
  final AssetBundle _assets;

  late final Future<List<CatalogBook>> _favourites = _loadFavourites();

  Future<List<CatalogBook>> _loadFavourites() async {
    final list =
        jsonDecode(await _assets.loadString(favouritesAsset)) as List<Object?>;
    return [
      for (final json in list.cast<Map<String, Object?>>())
        CatalogBook.fromJson({...json, 'language': ExploreRecommender.thai}),
    ];
  }

  Future<List<ExploreCard>> saved(ExploreRecommender recommender) async {
    final known = {
      for (final book in await _favourites) ExploreSwipe.keyOf(book),
    };
    final cards = await _explore.savedCards();
    return recommender.rank(
      [
        for (final book in cards)
          if (!known.contains(ExploreSwipe.keyOf(book))) book,
      ],
      favourites: [
        for (final book in cards)
          if (known.contains(ExploreSwipe.keyOf(book))) book,
      ],
    );
  }

  Future<Deal> deal(ExploreRecommender recommender, {int from = 0}) async {
    final favourites = await _favourites;
    final found = await _explore.savedCards();
    var answered = false;
    var asked = false;
    var cards = <ExploreCard>[];
    var round = from;
    while (round < from + _rounds) {
      final queries = recommender.queries(round: round++);
      asked = asked || queries.isNotEmpty;
      final answers = await Future.wait(queries.map(_browse));
      answered = answered || answers.any((answer) => answer != null);
      for (final answer in answers) {
        found.addAll(answer ?? const []);
      }
      cards = recommender.rank(found, favourites: favourites);
      final fetched = cards.where((card) => card.reason is! FavouriteReason);
      if (!answered || fetched.length >= _enough) break;
    }
    final offline = asked && !answered;
    if (offline) {
      return (
        cards: cards.take(offlineCards).toList(),
        offline: true,
        next: from,
      );
    }
    await _explore.saveCards([
      for (final card in cards.take(prefetched)) card.book,
    ]);
    return (cards: cards, offline: false, next: round);
  }

  Future<List<CatalogBook>?> _browse(BrowseQuery query) async {
    try {
      final books = await _catalog.browse(query);
      final subject = query.subject;
      if (subject == null) return books;
      final genre = query.word == null ? null : ExploreGenre.ofSubject(subject);
      return [
        for (final book in books)
          if (genre?.fitsThai(book) ?? true)
            book.copyWith(categories: {...book.categories, subject}.toList())
          else
            book,
      ];
    } on CatalogException {
      return null;
    }
  }
}
