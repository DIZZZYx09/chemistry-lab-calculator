import 'dart:math' as math;
import '../data/periodic_table_data.dart';

class MolarityResult {
  final double molarityM;
  final double moles;
  final double volumeLiters;
  final double? molarMassUsed;
  final double? soluteMassGrams;

  const MolarityResult({
    required this.molarityM,
    required this.moles,
    required this.volumeLiters,
    this.molarMassUsed,
    this.soluteMassGrams,
  });
}

class DilutionResult {
  final double m1;
  final double v1;
  final double m2;
  final double v2;
  final String solvedVariable;

  const DilutionResult({
    required this.m1,
    required this.v1,
    required this.m2,
    required this.v2,
    required this.solvedVariable,
  });
}

class ElementMassBreakdown {
  final String symbol;
  final String name;
  final int atomCount;
  final double atomicMass;
  final double subtotalMass;
  final double massPercent;

  const ElementMassBreakdown({
    required this.symbol,
    required this.name,
    required this.atomCount,
    required this.atomicMass,
    required this.subtotalMass,
    required this.massPercent,
  });
}

class MolarMassResult {
  final String formula;
  final double molarMass;
  final List<ElementMassBreakdown> breakdown;

  const MolarMassResult({
    required this.formula,
    required this.molarMass,
    required this.breakdown,
  });
}

class AcidBaseResult {
  final double pH;
  final double pOH;
  final double hPlusMolarity;
  final double ohMinusMolarity;
  final String classification;

  const AcidBaseResult({
    required this.pH,
    required this.pOH,
    required this.hPlusMolarity,
    required this.ohMinusMolarity,
    required this.classification,
  });
}

class NernstResult {
  final double cellPotentialE;
  final double standardPotentialE0;
  final int electronsN;
  final double reactionQuotientQ;
  final double temperatureKelvin;
  final double correctionTermVolts;
  final double deltaGKJPerMol;

  const NernstResult({
    required this.cellPotentialE,
    required this.standardPotentialE0,
    required this.electronsN,
    required this.reactionQuotientQ,
    required this.temperatureKelvin,
    required this.correctionTermVolts,
    required this.deltaGKJPerMol,
  });

  double get cellPotential => cellPotentialE;
}

class BalancedEquationResult {
  final List<String> reactants;
  final List<String> products;
  final List<int> reactantCoefficients;
  final List<int> productCoefficients;
  final String formattedEquation;
  final Map<String, int> atomCountsPerSide;

  const BalancedEquationResult({
    required this.reactants,
    required this.products,
    required this.reactantCoefficients,
    required this.productCoefficients,
    required this.formattedEquation,
    required this.atomCountsPerSide,
  });

  String get balancedEquation => formattedEquation;
}

class _Fraction {
  final BigInt num;
  final BigInt den;

  factory _Fraction(BigInt n, [BigInt? d]) {
    final denominator = d ?? BigInt.one;
    if (denominator == BigInt.zero) {
      throw const FormatException('Division by zero in matrix solver.');
    }
    if (n == BigInt.zero) {
      return _Fraction._raw(BigInt.zero, BigInt.one);
    }
    var signNum = n;
    var signDen = denominator;
    if (signDen < BigInt.zero) {
      signNum = -signNum;
      signDen = -signDen;
    }
    final g = signNum.abs().gcd(signDen);
    return _Fraction._raw(signNum ~/ g, signDen ~/ g);
  }

  const _Fraction._raw(this.num, this.den);

  static final zero = _Fraction._raw(BigInt.zero, BigInt.one);
  static final one = _Fraction._raw(BigInt.one, BigInt.one);

  bool get isZero => num == BigInt.zero;

  _Fraction operator -() => _Fraction._raw(-num, den);

  _Fraction operator +(_Fraction other) =>
      _Fraction(num * other.den + other.num * den, den * other.den);

  _Fraction operator -(_Fraction other) =>
      _Fraction(num * other.den - other.num * den, den * other.den);

  _Fraction operator *(_Fraction other) =>
      _Fraction(num * other.num, den * other.den);

  _Fraction operator /(_Fraction other) {
    if (other.isZero) {
      throw const FormatException('Division by zero in matrix solver.');
    }
    return _Fraction(num * other.den, den * other.num);
  }
}

class ChemistryEngine {
  static const double gasConstantR = 8.314462618; // J / (mol * K)
  static const double faradayConstantF = 96485.33212; // C / mol

  // --- 1. Molarity Calculator ---

  static MolarityResult calculateMolarityFromMoles({
    required double moles,
    required double volume,
    required bool volumeInMilliliters,
  }) {
    if (moles <= 0 || moles.isNaN || moles.isInfinite) {
      throw const FormatException('Amount of solute (moles) must be > 0.');
    }
    if (volume <= 0 || volume.isNaN || volume.isInfinite) {
      throw const FormatException('Solution volume must be > 0.');
    }
    final volumeLiters = volumeInMilliliters ? volume / 1000.0 : volume;
    return MolarityResult(
      molarityM: moles / volumeLiters,
      moles: moles,
      volumeLiters: volumeLiters,
    );
  }

  static MolarityResult calculateMolarityFromMass({
    required double massGrams,
    String? formula,
    required double volume,
    required bool volumeInMilliliters,
    double? molarMass,
  }) {
    if (massGrams <= 0 || massGrams.isNaN || massGrams.isInfinite) {
      throw const FormatException('Solute mass (g) must be > 0.');
    }
    if (volume <= 0 || volume.isNaN || volume.isInfinite) {
      throw const FormatException('Solution volume must be > 0.');
    }
    if (formula == null && molarMass == null) {
      throw const FormatException(
        'Provide a chemical formula or a molar mass.',
      );
    }
    if (molarMass != null &&
        (molarMass <= 0 || molarMass.isNaN || molarMass.isInfinite)) {
      throw const FormatException('Molar mass must be > 0 g/mol.');
    }

    final molarMassValue =
        molarMass ?? calculateMolarMass(formula!).molarMass;
    final moles = massGrams / molarMassValue;
    final volumeLiters = volumeInMilliliters ? volume / 1000.0 : volume;
    return MolarityResult(
      molarityM: moles / volumeLiters,
      moles: moles,
      volumeLiters: volumeLiters,
      molarMassUsed: molarMassValue,
      soluteMassGrams: massGrams,
    );
  }

  // --- 2. Dilution Calculator (M1 * V1 = M2 * V2) ---

  static DilutionResult solveDilution({
    double? m1,
    double? v1,
    double? m2,
    double? v2,
  }) {
    final values = [m1, v1, m2, v2];
    final nullCount = values.where((v) => v == null).length;
    if (nullCount != 1) {
      throw const FormatException(
        'Enter exactly 3 known values and leave 1 field blank to solve.',
      );
    }
    for (final v in values) {
      if (v != null && (v <= 0 || v.isNaN || v.isInfinite)) {
        throw const FormatException('All entered concentrations and volumes must be > 0.');
      }
    }

    if (m1 == null) {
      return DilutionResult(
        m1: (m2! * v2!) / v1!,
        v1: v1,
        m2: m2,
        v2: v2,
        solvedVariable: 'M1',
      );
    }
    if (v1 == null) {
      return DilutionResult(
        m1: m1,
        v1: (m2! * v2!) / m1,
        m2: m2,
        v2: v2,
        solvedVariable: 'V1',
      );
    }
    if (m2 == null) {
      return DilutionResult(
        m1: m1,
        v1: v1,
        m2: (m1 * v1) / v2!,
        v2: v2,
        solvedVariable: 'M2',
      );
    }
    return DilutionResult(
      m1: m1,
      v1: v1,
      m2: m2,
      v2: (m1 * v1) / m2,
      solvedVariable: 'V2',
    );
  }

  // --- 3. Chemical Formula Parser & Molar Mass Calculator ---

  static Map<String, int> parseFormulaAtomCounts(String rawFormula) {
    final cleaned = rawFormula.trim().replaceAll(' ', '');
    if (cleaned.isEmpty) {
      throw const FormatException('Enter a chemical formula (e.g., H2SO4 or Ca(OH)2).');
    }

    // Support hydrates separated by middle dot '·' or '.'
    final segments = cleaned.split(RegExp(r'[·\.]'));
    final totalCounts = <String, int>{};

    for (final segment in segments) {
      if (segment.isEmpty) {
        throw FormatException('Invalid hydrate syntax in "$rawFormula".');
      }
      int idx = 0;
      int leadingMultiplier = 0;
      while (idx < segment.length && _isDigit(segment[idx])) {
        leadingMultiplier = leadingMultiplier * 10 + int.parse(segment[idx]);
        idx++;
      }
      if (leadingMultiplier == 0) leadingMultiplier = 1;

      final subFormula = segment.substring(idx);
      if (subFormula.isEmpty) {
        throw FormatException('Missing chemical symbols in "$rawFormula".');
      }
      final subCounts = _parseGroup(subFormula, 0).counts;
      subCounts.forEach((symbol, count) {
        totalCounts[symbol] = (totalCounts[symbol] ?? 0) + count * leadingMultiplier;
      });
    }

    if (totalCounts.isEmpty) {
      throw FormatException('Could not parse formula "$rawFormula".');
    }
    return totalCounts;
  }

  static ({Map<String, int> counts, int nextIndex}) _parseGroup(
    String s,
    int startIndex, {
    String? expectedClose,
  }) {
    final counts = <String, int>{};
    int i = startIndex;

    while (i < s.length) {
      final ch = s[i];

      if (ch == '(' || ch == '[') {
        final closeChar = ch == '(' ? ')' : ']';
        final inner = _parseGroup(s, i + 1, expectedClose: closeChar);
        i = inner.nextIndex;
        int mult = 0;
        while (i < s.length && _isDigit(s[i])) {
          mult = mult * 10 + int.parse(s[i]);
          i++;
        }
        if (mult == 0) mult = 1;
        inner.counts.forEach((sym, cnt) {
          counts[sym] = (counts[sym] ?? 0) + cnt * mult;
        });
      } else if (ch == ')' || ch == ']') {
        if (expectedClose == null || ch != expectedClose) {
          throw FormatException('Unmatched closing bracket "$ch" in formula.');
        }
        return (counts: counts, nextIndex: i + 1);
      } else if (_isUpper(ch)) {
        final symBuf = StringBuffer(ch);
        i++;
        while (i < s.length && _isLower(s[i])) {
          symBuf.write(s[i]);
          i++;
        }
        final symbol = symBuf.toString();
        if (!PeriodicTableData.bySymbol.containsKey(symbol)) {
          throw FormatException('Unknown element symbol "$symbol".');
        }
        int count = 0;
        while (i < s.length && _isDigit(s[i])) {
          count = count * 10 + int.parse(s[i]);
          i++;
        }
        if (count == 0) count = 1;
        counts[symbol] = (counts[symbol] ?? 0) + count;
      } else {
        throw FormatException('Unexpected character "$ch" in formula.');
      }
    }

    if (expectedClose != null) {
      throw FormatException('Missing closing bracket "$expectedClose" in formula.');
    }
    return (counts: counts, nextIndex: i);
  }

  static bool _isUpper(String c) => c.codeUnitAt(0) >= 65 && c.codeUnitAt(0) <= 90;
  static bool _isLower(String c) => c.codeUnitAt(0) >= 97 && c.codeUnitAt(0) <= 122;
  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

  static MolarMassResult calculateMolarMass(String formula) {
    final atomCounts = parseFormulaAtomCounts(formula);
    double totalMass = 0.0;
    for (final entry in atomCounts.entries) {
      final el = PeriodicTableData.bySymbol[entry.key]!;
      totalMass += el.atomicMass * entry.value;
    }

    final breakdown = atomCounts.entries.map((entry) {
      final el = PeriodicTableData.bySymbol[entry.key]!;
      final sub = el.atomicMass * entry.value;
      final pct = totalMass > 0 ? (sub / totalMass) * 100.0 : 0.0;
      return ElementMassBreakdown(
        symbol: el.symbol,
        name: el.name,
        atomCount: entry.value,
        atomicMass: el.atomicMass,
        subtotalMass: sub,
        massPercent: pct,
      );
    }).toList();

    return MolarMassResult(
      formula: formula.trim(),
      molarMass: totalMass,
      breakdown: breakdown,
    );
  }

  // --- 4. pH and pOH Calculator (25 °C, Kw = 1.0e-14) ---

  static AcidBaseResult calculateAcidBase({
    double? pH,
    double? pOH,
    double? hPlusMolarity,
    double? ohMinusMolarity,
  }) {
    final provided = [pH, pOH, hPlusMolarity, ohMinusMolarity]
        .where((v) => v != null)
        .length;
    if (provided != 1) {
      throw const FormatException(
        'Provide exactly one value (pH, pOH, [H+], or [OH-]).',
      );
    }

    late double computedPh;
    if (pH != null) {
      if (pH.isNaN || pH.isInfinite) {
        throw const FormatException('Invalid pH value.');
      }
      computedPh = pH;
    } else if (pOH != null) {
      if (pOH.isNaN || pOH.isInfinite) {
        throw const FormatException('Invalid pOH value.');
      }
      computedPh = 14.0 - pOH;
    } else if (hPlusMolarity != null) {
      if (hPlusMolarity <= 0 || hPlusMolarity.isNaN || hPlusMolarity.isInfinite) {
        throw const FormatException('[H+] concentration must be > 0 M.');
      }
      computedPh = -math.log(hPlusMolarity) / math.ln10;
    } else {
      if (ohMinusMolarity! <= 0 ||
          ohMinusMolarity.isNaN ||
          ohMinusMolarity.isInfinite) {
        throw const FormatException('[OH-] concentration must be > 0 M.');
      }
      final computedPoh = -math.log(ohMinusMolarity) / math.ln10;
      computedPh = 14.0 - computedPoh;
    }

    final computedPoh = 14.0 - computedPh;
    final hPlus = math.pow(10, -computedPh).toDouble();
    final ohMinus = math.pow(10, -computedPoh).toDouble();

    final String classification;
    if ((computedPh - 7.0).abs() <= 0.005) {
      classification = 'Neutral (pH ≈ 7.00)';
    } else if (computedPh < 7.0) {
      classification = 'Acidic (pH < 7.00)';
    } else {
      classification = 'Basic / Alkaline (pH > 7.00)';
    }

    return AcidBaseResult(
      pH: computedPh,
      pOH: computedPoh,
      hPlusMolarity: hPlus,
      ohMinusMolarity: ohMinus,
      classification: classification,
    );
  }

  // --- 5. Nernst Equation Calculator ---

  static NernstResult calculateNernst({
    required double standardPotentialE0,
    required int electronsN,
    required double reactionQuotientQ,
    double temperatureKelvin = 298.15,
  }) {
    if (standardPotentialE0.isNaN || standardPotentialE0.isInfinite) {
      throw const FormatException('Invalid standard electrode potential E°.');
    }
    if (electronsN <= 0) {
      throw const FormatException('Electrons transferred (n) must be an integer >= 1.');
    }
    if (reactionQuotientQ <= 0 ||
        reactionQuotientQ.isNaN ||
        reactionQuotientQ.isInfinite) {
      throw const FormatException('Reaction quotient (Q) must be strictly > 0.');
    }
    final tempKelvin = temperatureKelvin;
    if (tempKelvin <= 0 || tempKelvin.isNaN || tempKelvin.isInfinite) {
      throw const FormatException('Absolute temperature must be > 0 K.');
    }

    final correction =
        ((gasConstantR * tempKelvin) / (electronsN * faradayConstantF)) *
            math.log(reactionQuotientQ);
    final cellE = standardPotentialE0 - correction;
    final deltaGKJ = (-electronsN * faradayConstantF * cellE) / 1000.0;

    return NernstResult(
      cellPotentialE: cellE,
      standardPotentialE0: standardPotentialE0,
      electronsN: electronsN,
      reactionQuotientQ: reactionQuotientQ,
      temperatureKelvin: tempKelvin,
      correctionTermVolts: correction,
      deltaGKJPerMol: deltaGKJ,
    );
  }

  // --- 6. Chemical Equation Balancer (Exact Rational Gaussian Elimination) ---

  static BalancedEquationResult balanceEquation(String rawEquation) {
    final normalized = rawEquation
        .replaceAll('→', '->')
        .replaceAll('=>', '->')
        .replaceAll('=', '->');
    final sides = normalized.split('->');
    if (sides.length != 2) {
      throw const FormatException(
        'Separate reactants and products with "->" (e.g., Fe + O2 -> Fe2O3).',
      );
    }

    final reactants = sides[0]
        .split('+')
        .map((s) => _stripLeadingCoeff(s.trim()))
        .where((s) => s.isNotEmpty)
        .toList();
    final products = sides[1]
        .split('+')
        .map((s) => _stripLeadingCoeff(s.trim()))
        .where((s) => s.isNotEmpty)
        .toList();

    if (reactants.isEmpty || products.isEmpty) {
      throw const FormatException('Both reactants and products must contain at least one species.');
    }

    final species = [...reactants, ...products];
    final speciesCounts = species.map(parseFormulaAtomCounts).toList();
    final elementsSet = <String>{};
    for (final map in speciesCounts) {
      elementsSet.addAll(map.keys);
    }
    final elements = elementsSet.toList();

    final numRows = elements.length;
    final numCols = species.length;

    // Build conservation matrix: reactants positive, products negative
    final matrix = List.generate(numRows, (r) {
      final el = elements[r];
      return List.generate(numCols, (c) {
        final cnt = speciesCounts[c][el] ?? 0;
        final signed = c < reactants.length ? cnt : -cnt;
        return _Fraction(BigInt.from(signed));
      });
    });

    // Reduced Row Echelon Form (RREF)
    int pivotRow = 0;
    final pivotCols = <int>[];
    for (int col = 0; col < numCols && pivotRow < numRows; col++) {
      int sel = -1;
      for (int r = pivotRow; r < numRows; r++) {
        if (!matrix[r][col].isZero) {
          sel = r;
          break;
        }
      }
      if (sel == -1) continue;

      final tmp = matrix[pivotRow];
      matrix[pivotRow] = matrix[sel];
      matrix[sel] = tmp;

      final pivotVal = matrix[pivotRow][col];
      for (int c = col; c < numCols; c++) {
        matrix[pivotRow][c] = matrix[pivotRow][c] / pivotVal;
      }

      for (int r = 0; r < numRows; r++) {
        if (r != pivotRow && !matrix[r][col].isZero) {
          final factor = matrix[r][col];
          for (int c = col; c < numCols; c++) {
            matrix[r][c] = matrix[r][c] - (factor * matrix[pivotRow][c]);
          }
        }
      }

      pivotCols.add(col);
      pivotRow++;
    }

    final freeCols = <int>[];
    for (int c = 0; c < numCols; c++) {
      if (!pivotCols.contains(c)) freeCols.add(c);
    }

    if (freeCols.length != 1) {
      throw const FormatException(
        'Equation cannot be uniquely balanced with positive integers.',
      );
    }

    final freeCol = freeCols.first;
    final nullVec = List<_Fraction>.filled(numCols, _Fraction.zero);
    nullVec[freeCol] = _Fraction.one;

    for (int r = 0; r < pivotCols.length; r++) {
      final pCol = pivotCols[r];
      nullVec[pCol] = -matrix[r][freeCol];
    }

    // Scale rational vector to smallest positive integers
    BigInt lcmDen = BigInt.one;
    for (final f in nullVec) {
      lcmDen = (lcmDen * f.den) ~/ lcmDen.gcd(f.den);
    }

    final intCoeffs = nullVec.map((f) {
      final scaled = (f.num * (lcmDen ~/ f.den));
      return scaled.toInt();
    }).toList();

    if (intCoeffs.any((c) => c <= 0)) {
      throw const FormatException(
        'Equation yields zero or negative coefficients—check chemical formulas.',
      );
    }

    int gcdAll = intCoeffs.first;
    for (final c in intCoeffs.skip(1)) {
      gcdAll = gcdAll.gcd(c);
    }
    final reduced = intCoeffs.map((c) => c ~/ gcdAll).toList();

    final rCoeffs = reduced.sublist(0, reactants.length);
    final pCoeffs = reduced.sublist(reactants.length);

    final atomTotals = <String, int>{};
    for (int i = 0; i < reactants.length; i++) {
      speciesCounts[i].forEach((el, cnt) {
        atomTotals[el] = (atomTotals[el] ?? 0) + cnt * rCoeffs[i];
      });
    }

    String formatSide(List<String> terms, List<int> coeffs) {
      return List.generate(terms.length, (i) {
        final c = coeffs[i];
        return c == 1 ? terms[i] : '$c${terms[i]}';
      }).join(' + ');
    }

    final formatted =
        '${formatSide(reactants, rCoeffs)} → ${formatSide(products, pCoeffs)}';

    return BalancedEquationResult(
      reactants: reactants,
      products: products,
      reactantCoefficients: rCoeffs,
      productCoefficients: pCoeffs,
      formattedEquation: formatted,
      atomCountsPerSide: atomTotals,
    );
  }

  static String _stripLeadingCoeff(String term) {
    return term.replaceFirst(RegExp(r'^\d+\s*'), '');
  }

  static AcidBaseResult solveAcidBase({required double hPlus}) {
    return calculateAcidBase(hPlusMolarity: hPlus);
  }
}