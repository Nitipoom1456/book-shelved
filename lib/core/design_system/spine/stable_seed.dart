abstract final class StableSeed {
  static const _offsetBasis = 0x811c9dc5;
  static const _prime = 0x01000193;
  static const _mask = 0xFFFFFFFF;
  static const _range = 0x100000000;

  static int hash(String value, {int salt = 0}) {
    var hash = (_offsetBasis ^ salt) & _mask;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * _prime) & _mask;
    }
    return hash;
  }

  static double unit(String value, {int salt = 0}) =>
      hash(value, salt: salt) / _range;
}
