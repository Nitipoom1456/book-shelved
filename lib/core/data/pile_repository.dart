import 'package:book_shelved/core/data/pile.dart';

abstract interface class PileRepository {
  Stream<List<Pile>> watchPiles();

  Future<Pile> getDefaultPile([PileKind kind = PileKind.dong]);

  Future<void> shuffle(String pileId);

  Future<void> resetOrder(String pileId);

  Future<void> reorder(String pileId, List<String> bookIdsTopFirst);

  Stream<List<ScatterPosition>> watchScatter(String pileId);

  Future<void> saveScatter(String pileId, List<ScatterPosition> positions);

  Future<void> clearScatter(String pileId);
}
