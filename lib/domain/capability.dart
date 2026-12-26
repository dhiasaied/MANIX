/// What MANIX can hand back. [hue] places the capability's tag on the colour
/// wheel; the theme turns the whole set with the main colour.
enum Capability {
  slides('Slides', 'a slide deck', 84),
  website('Website', 'a one-page website', 214),
  docs('Docs', 'a document', 36),
  sheet('Sheet', 'a spreadsheet', 158),
  design('Design', 'a poster', 334),
  game('Game', 'a small game', 266),
  research('Research', 'a research brief', 186);

  const Capability(this.label, this.article, this.hue);
  final String label;
  final String article;
  final double hue;
}

/// How far a task is taken: the number of parts and of closing checks.
enum Depth {
  quick('Quick', 'A short first draft', 4, 1),
  standard('Standard', 'A complete draft', 6, 2),
  deep('Deep', 'A longer draft that goes further', 9, 3);

  const Depth(this.label, this.about, this.parts, this.passes);
  final String label;
  final String about;
  final int parts;
  final int passes;
}
