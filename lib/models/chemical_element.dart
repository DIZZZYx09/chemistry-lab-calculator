class ChemicalElement {
  final int atomicNumber;
  final String symbol;
  final String name;
  final double atomicMass;
  final String category;
  final int group;
  final int period;
  final String electronConfig;
  final double? electronegativity;

  const ChemicalElement({
    required this.atomicNumber,
    required this.symbol,
    required this.name,
    required this.atomicMass,
    required this.category,
    required this.group,
    required this.period,
    required this.electronConfig,
    this.electronegativity,
  });
}