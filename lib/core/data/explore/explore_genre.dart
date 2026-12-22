enum ExploreGenre {
  fiction('Fiction'),
  fantasy('Fantasy'),
  mystery('Detective and mystery stories'),
  scienceFiction('Science fiction'),
  history('History'),
  psychology('Psychology'),
  selfHelp('Self-Help'),
  business('Business & Economics'),
  comics('Comics & Graphic Novels'),
  travel('Travel'),
  food('Cooking'),
  poetry('Poetry');

  new(this.subject);

  final String subject;
}
