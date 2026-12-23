import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/l10n/l10n.dart';

extension SpineFinishLabel on SpineFinish {
  String label(AppLocalizations l10n) => switch (this) {
    SpineFinish.plain => l10n.finishPlain,
    SpineFinish.cloth => l10n.finishCloth,
    SpineFinish.leather => l10n.finishLeather,
    SpineFinish.foil => l10n.finishFoil,
    SpineFinish.hardcover => l10n.finishHardcover,
  };
}
