import 'package:book_shelved/core/l10n/gen/app_localizations.dart';
import 'package:book_shelved/core/stores/book_store.dart';

extension StoreRegionLabel on StoreRegion {
  String label(AppLocalizations l10n) => switch (this) {
    StoreRegion.thailand => l10n.storeRegionThailand,
    StoreRegion.global => l10n.storeRegionGlobal,
  };
}
