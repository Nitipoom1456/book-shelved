import 'package:book_shelved/core/data/pile.dart';

abstract interface class PileRepository {
  Stream<List<Pile>> watchPiles();

  Future<Pile> getDefaultPile();
}
