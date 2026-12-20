import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../services/appwrite_sync_service.dart';
import '../services/chemistry_engine.dart';

class AnalysisCalcScreen extends StatefulWidget {
  final AppwriteSyncService syncService;

  const AnalysisCalcScreen({super.key, required this.syncService});

  @override
  State<AnalysisCalcScreen> createState() => _AnalysisCalcScreenState();
}

class _AnalysisCalcScreenState extends State<AnalysisCalcScreen> {
  int _selectedMode = 0; // 0 = Molar Mass, 1 = pH/pOH, 2 = Nernst

  // Molar Mass state
  final _formulaCtrl = TextEditingController();
  MolarMassResult? _molarMassResult;
  String? _molarMassError;

  // pH / pOH state
  final _phCtrl = TextEditingController();
  final _pohCtrl = TextEditingController();
  final _hPlusCtrl = TextEditingController();
  final _ohMinusCtrl = TextEditingController();
  AcidBaseResult? _acidBaseResult;
  String? _acidBaseError;

  // Nernst state
  final _eStandardCtrl = TextEditingController(text: '1.10');
  final _electronsCtrl = TextEditingController(text: '2');
  final _qCtrl = TextEditingController(text: '1.0');
  final _tempCtrl = TextEditingController(text: '298.15');
  bool _isCelsius = false;
  NernstResult? _nernstResult;
  String? _nernstError;

  static const List<String> _sampleFormulas = [
    'H2O',
    'NaCl',
    'Ca(OH)2',
    'H2SO4',
    'Al2(SO4)3',
    'CuSO4.5H2O',
  ];

  double _pow10(double exponent) => math.pow(10, exponent).toDouble();
  double _ln(double value) => math.log(value);

  static const double _ln10 = math.ln10;

  @override
  void dispose() {
    _formulaCtrl.dispose();
    _phCtrl.dispose();
    _pohCtrl.dispose();
    _hPlusCtrl.dispose();
    _ohMinusCtrl.dispose();
    _eStandardCtrl.dispose();
    _electronsCtrl.dispose();
    _qCtrl.dispose();
    _tempCtrl.dispose();
    super.dispose();
  }

  Future<void> _computeMolarMass() async {
    setState(() {
      _molarMassError = null;
      _molarMassResult = null;
    });

    try {
      final result = ChemistryEngine.calculateMolarMass(_formulaCtrl.text);
      setState(() => _molarMassResult = result);

      final normalizedFormula = _formulaCtrl.text.trim();
      await widget.syncService.addCalculation(
        calculatorType: 'Molar Mass Calculator',
        formulaLatex: normalizedFormula,
        inputsSummary: 'Formula: $normalizedFormula',
        resultSummary: '${result.molarMass.toStringAsFixed(4)} g/mol',
      );
    } on FormatException catch (e) {
      setState(() => _molarMassError = e.message);
    }
  }

  Future<void> _computeAcidBase() async {
    setState(() {
      _acidBaseError = null;
      _acidBaseResult = null;
    });

    double? parseOptional(TextEditingController ctrl) {
      final raw = ctrl.text.trim();
      if (raw.isEmpty) return null;
      final val = double.tryParse(raw);
      if (val == null) {
        throw FormatException('"$raw" is not a valid number.');
      }
      return val;
    }

    try {
      final pH = parseOptional(_phCtrl);
      final pOH = parseOptional(_pohCtrl);
      final hPlus = parseOptional(_hPlusCtrl);
      final ohMinus = parseOptional(_ohMinusCtrl);

      final providedValues = [pH, pOH, hPlus, ohMinus]
          .where((value) => value != null)
          .length;
      if (providedValues != 1) {
        throw const FormatException(
          'Enter exactly 1 value and leave the other 3 fields blank.',
        );
      }

      final double resolvedPH;
      final double resolvedPOH;
      final double resolvedHPlus;
      final double resolvedOHMinus;

      if (pH != null) {
        resolvedPH = pH;
        resolvedPOH = 14.0 - pH;
        resolvedHPlus = _pow10(-pH);
        resolvedOHMinus = _pow10(-(14.0 - pH));
      } else if (pOH != null) {
        resolvedPOH = pOH;
        resolvedPH = 14.0 - pOH;
        resolvedOHMinus = _pow10(-pOH);
        resolvedHPlus = _pow10(-(14.0 - pOH));
      } else if (hPlus != null) {
        if (hPlus <= 0) {
          throw const FormatException('[H⁺] must be greater than 0 M.');
        }
        resolvedHPlus = hPlus;
        resolvedPH = -(_ln(hPlus) / _ln10);
        resolvedPOH = 14.0 - resolvedPH;
        resolvedOHMinus = _pow10(-resolvedPOH);
      } else {
        if (ohMinus == null || ohMinus <= 0) {
          throw const FormatException('[OH⁻] must be greater than 0 M.');
        }
        resolvedOHMinus = ohMinus;
        resolvedPOH = -(_ln(ohMinus) / _ln10);
        resolvedPH = 14.0 - resolvedPOH;
        resolvedHPlus = _pow10(-resolvedPH);
      }

      final classification = resolvedPH < 7
          ? 'Acidic'
          : (resolvedPH > 7 ? 'Basic' : 'Neutral');

      final result = AcidBaseResult(
        pH: resolvedPH,
        pOH: resolvedPOH,
        hPlusMolarity: resolvedHPlus,
        ohMinusMolarity: resolvedOHMinus,
        classification: classification,
      );

      setState(() => _acidBaseResult = result);

      final summary =
          'pH ${result.pH.toStringAsFixed(2)} • pOH ${result.pOH.toStringAsFixed(2)} (${result.classification})';

      await widget.syncService.addCalculation(
        calculatorType: 'pH / pOH Calculator',
        formulaLatex: r'\text{pH} + \text{pOH} = 14',
        inputsSummary:
            '[H⁺]=${result.hPlusMolarity.toStringAsExponential(2)} M, '
            '[OH⁻]=${result.ohMinusMolarity.toStringAsExponential(2)} M',
        resultSummary: summary,
      );
    } on FormatException catch (e) {
      setState(() => _acidBaseError = e.message);
    }
  }

  Future<void> _computeNernst() async {
    setState(() {
      _nernstError = null;
      _nernstResult = null;
    });

    try {
      final e0 = double.tryParse(_eStandardCtrl.text.trim());
      final n = int.tryParse(_electronsCtrl.text.trim());
      final q = double.tryParse(_qCtrl.text.trim());
      final temp = double.tryParse(_tempCtrl.text.trim());

      if (e0 == null || n == null || q == null || temp == null) {
        throw const FormatException(
          'Enter valid numbers for E°, n (whole integer), Q, and T.',
        );
      }

      final temperatureKelvin = _isCelsius ? temp + 273.15 : temp;
      final result = ChemistryEngine.calculateNernst(
        standardPotentialE0: e0,
        electronsN: n,
        reactionQuotientQ: q,
        temperatureKelvin: temperatureKelvin,
      );

      setState(() => _nernstResult = result);

      final tempUnit = _isCelsius ? '°C' : 'K';
      await widget.syncService.addCalculation(
        calculatorType: 'Nernst Equation',
        formulaLatex: r'E = E^\circ - \frac{RT}{nF}\ln Q',
        inputsSummary: 'E°=$e0 V, n=$n, Q=$q, T=$temp $tempUnit',
        resultSummary: 'E = ${result.cellPotentialE.toStringAsFixed(4)} V',
      );
    } on FormatException catch (e) {
      setState(() => _nernstError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Molar Mass')),
            ButtonSegment(value: 1, label: Text('pH / pOH')),
            ButtonSegment(value: 2, label: Text('Nernst')),
          ],
          selected: {_selectedMode},
          onSelectionChanged: (set) =>
              setState(() => _selectedMode = set.first),
        ),
        const SizedBox(height: 16),
        if (_selectedMode == 0)
          _buildMolarMassCard(theme)
        else if (_selectedMode == 1)
          _buildAcidBaseCard(theme)
        else
          _buildNernstCard(theme),
      ],
    );
  }

  Widget _buildMolarMassCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Molar Mass & Composition',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Supports parentheses and hydrates (e.g. Al2(SO4)3, CuSO4.5H2O).',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _formulaCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Chemical Formula',
                hintText: 'e.g. Ca(OH)2',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _computeMolarMass(),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _sampleFormulas
                  .map(
                    (f) => ActionChip(
                      label: Text(f),
                      onPressed: () {
                        _formulaCtrl.text = f;
                        _computeMolarMass();
                      },
                    ),
                  )
                  .toList(),
            ),
            if (_molarMassError != null) ...[
              const SizedBox(height: 12),
              Text(
                _molarMassError!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _computeMolarMass,
              icon: const Icon(Icons.calculate),
              label: const Text('Calculate Molar Mass'),
            ),
            if (_molarMassResult != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Molar Mass of ${_formulaCtrl.text.trim()}',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_molarMassResult!.molarMass.toStringAsFixed(4)} g/mol',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Elemental Mass Breakdown',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ..._molarMassResult!.breakdown.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.symbol} (${item.name}) × ${item.atomCount}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${item.subtotalMass.toStringAsFixed(3)} g • ${item.massPercent.toStringAsFixed(1)}%',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: (item.massPercent / 100.0).clamp(0.0, 1.0),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAcidBaseCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'pH / pOH Equilibrium (25°C)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Enter exactly 1 value and leave the other 3 blank (Kw = 1.0 × 10⁻¹⁴).',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _phCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'pH',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _pohCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'pOH',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hPlusCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '[H⁺] (M)',
                      hintText: 'e.g. 1e-3',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _ohMinusCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '[OH⁻] (M)',
                      hintText: 'e.g. 1e-11',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_acidBaseError != null) ...[
              const SizedBox(height: 12),
              Text(
                _acidBaseError!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _computeAcidBase,
                    icon: const Icon(Icons.calculate),
                    label: const Text('Solve Equilibrium'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () {
                    _phCtrl.clear();
                    _pohCtrl.clear();
                    _hPlusCtrl.clear();
                    _ohMinusCtrl.clear();
                    setState(() {
                      _acidBaseResult = null;
                      _acidBaseError = null;
                    });
                  },
                  child: const Text('Clear'),
                ),
              ],
            ),
            if (_acidBaseResult != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _acidBaseResult!.classification,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 16),
                    _kv('pH', _acidBaseResult!.pH.toStringAsFixed(3)),
                    _kv('pOH', _acidBaseResult!.pOH.toStringAsFixed(3)),
                    _kv(
                      '[H⁺]',
                      '${_acidBaseResult!.hPlusMolarity.toStringAsExponential(3)} M',
                    ),
                    _kv(
                      '[OH⁻]',
                      '${_acidBaseResult!.ohMinusMolarity.toStringAsExponential(3)} M',
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNernstCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nernst Equation Calculator',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'E = E° − (RT / nF) ln(Q)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _eStandardCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Standard E° (V)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _electronsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Electrons (n)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _qCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Reaction Quotient (Q)',
                hintText: 'Must be > 0 (e.g. 0.01)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _tempCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Temperature (T)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<bool>(
                    initialValue: _isCelsius,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('K')),
                      DropdownMenuItem(value: true, child: Text('°C')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _isCelsius = v);
                    },
                  ),
                ),
              ],
            ),
            if (_nernstError != null) ...[
              const SizedBox(height: 12),
              Text(
                _nernstError!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _computeNernst,
              icon: const Icon(Icons.electric_bolt),
              label: const Text('Calculate Cell Potential (E)'),
            ),
            if (_nernstResult != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Non-Standard Cell Potential (E)',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_nernstResult!.cellPotentialE.toStringAsFixed(4)} V',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'T = ${_nernstResult!.temperatureKelvin.toStringAsFixed(2)} K • '
                      '(RT/nF)ln(Q) = ${_nernstResult!.correctionTermVolts.toStringAsFixed(4)} V',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}