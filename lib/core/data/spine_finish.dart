enum SpineFinish {
  plain,
  cloth,
  leather,
  foil,
  hardcover;

  static SpineFinish? named(String? name) => values.asNameMap()[name];
}
