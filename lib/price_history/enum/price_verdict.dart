/// Le prix d'aujourd'hui face à ceux que la station pratique d'habitude.
enum PriceVerdict {
  cheaper('Moins cher que d\'habitude'),
  usual('Dans la moyenne'),
  dearer('Plus cher que d\'habitude');

  const PriceVerdict(this.label);

  final String label;
}
