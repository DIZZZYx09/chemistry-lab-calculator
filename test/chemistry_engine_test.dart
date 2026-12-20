import 'package:chemistry_lab_calculator/data/periodic_table_data.dart';
import 'package:chemistry_lab_calculator/services/chemistry_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PeriodicTableData', () {
    test('contains all 118 unique IUPAC elements', () {
      expect(PeriodicTableData.elements.length, 118);
      final numbers =
          PeriodicTableData.elements.map((e) => e.atomicNumber).toSet();
      expect(numbers.length, 118);
    });
  });

  group('Molarity & Dilution Calculators', () {
    test('calculates molarity from moles and mL', () {
      final MolarityResult m = ChemistryEngine.calculateMolarityFromMoles(
        moles: 0.5,
        volume: 250.0,
        volumeInMilliliters: true,
      );
      expect(m.molarityM, closeTo(2.0, 1e-6));
    });

    test('calculates molarity from mass and molar mass', () {
      final MolarityResult m = ChemistryEngine.calculateMolarityFromMass(
        massGrams: 58.44,
        molarMass: 58.44,
        volume: 1000.0,
        volumeInMilliliters: true,
      );
      expect(m.molarityM, closeTo(1.0, 1e-6));
    });

    test('solves M1V1 = M2V2 for missing V1', () {
      final res = ChemistryEngine.solveDilution(
        m1: 2.0,
        v1: null,
        m2: 0.5,
        v2: 100.0,
      );
      expect(res.solvedVariable, 'V1');
      expect(res.v1, closeTo(25.0, 1e-6));
    });

    test('rejects zero volume and invalid dilution inputs', () {
      expect(
        () => ChemistryEngine.calculateMolarityFromMoles(
          moles: 1,
          volume: 0,
          volumeInMilliliters: false,
        ),
        throwsFormatException,
      );
      expect(
        () => ChemistryEngine.solveDilution(m1: 1, v1: 10, m2: null, v2: null),
        throwsFormatException,
      );
    });
  });

  group('Molar Mass Calculator', () {
    test('parses nested parentheses and hydrates accurately', () {
      final h2o = ChemistryEngine.calculateMolarMass('H2O');
      expect(h2o.molarMass, closeTo(18.015, 1e-3));

      final al2so4 = ChemistryEngine.calculateMolarMass('Al2(SO4)3');
      expect(al2so4.molarMass, closeTo(342.14, 0.05));

      final hydrate = ChemistryEngine.calculateMolarMass('CuSO4.5H2O');
      expect(hydrate.molarMass, closeTo(249.68, 0.05));
    });

    test('rejects unknown element symbols and unmatched brackets', () {
      expect(
        () => ChemistryEngine.calculateMolarMass('Xx2O3'),
        throwsFormatException,
      );
      expect(
        () => ChemistryEngine.calculateMolarMass('Ca(OH2'),
        throwsFormatException,
      );
    });
  });

  group('pH / pOH & Nernst Calculators', () {
    test('solves equilibrium from [H+] concentration', () {
      final res = ChemistryEngine.solveAcidBase(hPlus: 1e-3);
      expect(res.pH, closeTo(3.0, 1e-4));
      expect(res.pOH, closeTo(11.0, 1e-4));
      expect(res.classification, 'Acidic (pH < 7.00)');
    });

    test('calculates Nernst cell potential at 298.15 K', () {
      final res = ChemistryEngine.calculateNernst(
        standardPotentialE0: 1.10,
        electronsN: 2,
        reactionQuotientQ: 0.01,
        temperatureKelvin: 298.15,
      );
      expect(res.cellPotential, closeTo(1.1592, 1e-3));
    });

    test('rejects non-positive Q and n <= 0 in Nernst', () {
      expect(
        () => ChemistryEngine.calculateNernst(
          standardPotentialE0: 1.10,
          electronsN: 0,
          reactionQuotientQ: 1.0,
          temperatureKelvin: 298.15,
        ),
        throwsFormatException,
      );
      expect(
        () => ChemistryEngine.calculateNernst(
          standardPotentialE0: 1.10,
          electronsN: 2,
          reactionQuotientQ: 0,
          temperatureKelvin: 298.15,
        ),
        throwsFormatException,
      );
    });
  });

  group('Chemical Equation Balancer', () {
    test('balances combustion and redox reactions', () {
      final ironOxide = ChemistryEngine.balanceEquation('Fe + O2 -> Fe2O3');
      expect(ironOxide.balancedEquation, '4Fe + 3O2 → 2Fe2O3');

      final permanganate = ChemistryEngine.balanceEquation(
        'KMnO4 + HCl -> KCl + MnCl2 + H2O + Cl2',
      );
      expect(
        permanganate.balancedEquation,
        '2KMnO4 + 16HCl → 2KCl + 2MnCl2 + 8H2O + 5Cl2',
      );
    });
  });
}