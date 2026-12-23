import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';

abstract interface class PileRepository {
  Stream<List<Pile>> watchPiles();

  Future<Pile> getDefaultPile([PileKind kind = PileKind.dong]);

  Stream<Map<String, int>> watchStackCounts();

  Future<Pile> createPile(String name, PileKind kind);

  Future<void> renamePile(String pileId, String name);

  Future<void> setSpineFinish(String pileId, SpineFinish? finish);

  Future<void> deletePile(String pileId);

  Future<void> reorderPiles(List<String> pileIds);

  Future<void> shuffle(String pileId);

  Future<void> resetOrder(String pileId);

  Future<void> reorder(String pileId, List<String> bookIdsTopFirst);

  Stream<List<ScatterPosition>> watchScatter(String pileId);

  Future<void> saveScatter(String pileId, List<ScatterPosition> positions);

  Future<void> clearScatter(String pileId);
}
