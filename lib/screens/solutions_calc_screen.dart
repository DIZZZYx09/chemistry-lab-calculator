import 'package:material_ui/material_ui.dart';
import '../services/appwrite_sync_service.dart';
import '../services/chemistry_engine.dart';

class SolutionsCalcScreen extends StatefulWidget {
  final AppwriteSyncService syncService;

  const SolutionsCalcScreen({super.key, required this.syncService});

  @override
  State<SolutionsCalcScreen> createState() => _SolutionsCalcScreenState();
}

class _SolutionsCalcScreenState extends State<SolutionsCalcScreen> {
  int _modeIndex = 0; // 0 = Molarity, 1 = Dilution
  bool _useMassAndFormula = true;
  bool _volumeInMl = true;

  final _molarityFormKey = GlobalKey<FormState>();
  final _massCtrl = TextEditingController(text: '5.844');
  final _formulaCtrl = TextEditingController(text: 'NaCl');
  final _molesCtrl = TextEditingController(text: '0.10');
  final _volumeCtrl = TextEditingController(text: '250');

  MolarityResult? _molarityResult;
  String? _molarityError;

  final _dilutionFormKey = GlobalKey<FormState>();
  final _m1Ctrl = TextEditingController(text: '2.0');
  final _v1Ctrl = TextEditingController();
  final _m2Ctrl = TextEditingController(text: '0.5');
  final _v2Ctrl = TextEditingController(text: '500');
  String _dilutionVolumeUnit = 'mL';

  DilutionResult? _dilutionResult;
  String? _dilutionError;

  @override
  void dispose() {
    _massCtrl.dispose();
    _formulaCtrl.dispose();
    _molesCtrl.dispose();
    _volumeCtrl.dispose();
    _m1Ctrl.dispose();
    _v1Ctrl.dispose();
    _m2Ctrl.dispose();
    _v2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _computeMolarity() async {
    if (!_molarityFormKey.currentState!.validate()) return;
    setState(() {
      _molarityError = null;
      _molarityResult = null;
    });

    try {
      final vol = double.parse(_volumeCtrl.text.trim());
      final unitLabel = _volumeInMl ? 'mL' : 'L';

      if (_useMassAndFormula) {
        final mass = double.parse(_massCtrl.text.trim());
        final formula = _formulaCtrl.text.trim();
        final res = ChemistryEngine.calculateMolarityFromMass(
          massGrams: mass,
          formula: formula,
          volume: vol,
          volumeInMilliliters: _volumeInMl,
        );
        setState(() => _molarityResult = res);

        await widget.syncService.addCalculation(
          calculatorType: 'Molarity Calculator',
          formulaLatex: r'M = \frac{m}{M_r \cdot V}',
          inputsSummary:
              'm = ${mass.toStringAsFixed(3)} g ($formula, Mr = ${res.molarMassUsed!.toStringAsFixed(2)} g/mol), V = $vol $unitLabel',
          resultSummary:
              'M = ${res.molarityM.toStringAsFixed(4)} mol/L (${res.moles.toStringAsFixed(4)} mol)',
        );
      } else {
        final moles = double.parse(_molesCtrl.text.trim());
        final res = ChemistryEngine.calculateMolarityFromMoles(
          moles: moles,
          volume: vol,
          volumeInMilliliters: _volumeInMl,
        );
        setState(() => _molarityResult = res);

        await widget.syncService.addCalculation(
          calculatorType: 'Molarity Calculator',
          formulaLatex: r'M = \frac{n}{V}',
          inputsSummary: 'n = $moles mol, V = $vol $unitLabel',
          resultSummary: 'M = ${res.molarityM.toStringAsFixed(4)} mol/L',
        );
      }
    } on FormatException catch (e) {
      setState(() => _molarityError = e.message);
    } catch (_) {
      setState(() => _molarityError = 'Invalid numeric input.');
    }
  }

  Future<void> _computeDilution() async {
    if (!_dilutionFormKey.currentState!.validate()) return;
    setState(() {
      _dilutionError = null;
      _dilutionResult = null;
    });

    double? parseOptional(TextEditingController ctrl) {
      final txt = ctrl.text.trim();
      if (txt.isEmpty) return null;
      return double.parse(txt);
    }

    try {
      final res = ChemistryEngine.solveDilution(
        m1: parseOptional(_m1Ctrl),
        v1: parseOptional(_v1Ctrl),
        m2: parseOptional(_m2Ctrl),
        v2: parseOptional(_v2Ctrl),
      );
      setState(() => _dilutionResult = res);

      final solvedValue = switch (res.solvedVariable) {
        'M1' => '${res.m1.toStringAsFixed(4)} M',
        'V1' => '${res.v1.toStringAsFixed(3)} $_dilutionVolumeUnit',
        'M2' => '${res.m2.toStringAsFixed(4)} M',
        _ => '${res.v2.toStringAsFixed(3)} $_dilutionVolumeUnit',
      };

      await widget.syncService.addCalculation(
        calculatorType: 'Dilution Calculator',
        formulaLatex: r'M_1 V_1 = M_2 V_2',
        inputsSummary:
            'M1=${res.m1.toStringAsFixed(3)}M, V1=${res.v1.toStringAsFixed(2)}$_dilutionVolumeUnit, M2=${res.m2.toStringAsFixed(3)}M, V2=${res.v2.toStringAsFixed(2)}$_dilutionVolumeUnit',
        resultSummary: '${res.solvedVariable} = $solvedValue',
      );
    } on FormatException catch (e) {
      setState(() => _dilutionError = e.message);
    } catch (_) {
      setState(() => _dilutionError = 'Check numeric inputs (leave 1 field blank).');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(
              value: 0,
              icon: Icon(Icons.science_outlined),
              label: Text('Molarity (M)'),
            ),
            ButtonSegment(
              value: 1,
              icon: Icon(Icons.water_drop_outlined),
              label: Text('Dilution (M₁V₁=M₂V₂)'),
            ),
          ],
          selected: {_modeIndex},
          onSelectionChanged: (sel) => setState(() => _modeIndex = sel.first),
        ),
        const SizedBox(height: 16),
        if (_modeIndex == 0) _buildMolarityCard(context) else _buildDilutionCard(context),
      ],
    );
  }

  Widget _buildMolarityCard(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _molarityFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Molar Concentration Calculator',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _useMassAndFormula
                        ? 'Formula: M = m / (Mr × V)'
                        : 'Formula: M = n / V',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('Mass + Formula'),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('Direct Moles'),
                      ),
                    ],
                    selected: {_useMassAndFormula},
                    onSelectionChanged: (s) {
                      setState(() {
                        _useMassAndFormula = s.first;
                        _molarityResult = null;
                        _molarityError = null;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_useMassAndFormula) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _massCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Solute Mass (g) *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter mass'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _formulaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Formula (e.g. NaCl) *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter formula'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ] else
                    TextFormField(
                      controller: _molesCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount of Solute (mol) *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter moles'
                          : null,
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _volumeCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText:
                                'Solution Volume (${_volumeInMl ? 'mL' : 'L'}) *',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter volume'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('mL'),
                        selected: _volumeInMl,
                        onSelected: (_) => setState(() => _volumeInMl = true),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('L'),
                        selected: !_volumeInMl,
                        onSelected: (_) => setState(() => _volumeInMl = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _computeMolarity,
                      icon: const Icon(Icons.calculate),
                      label: const Text('Calculate Molarity'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_molarityError != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _molarityError!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (_molarityResult != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Molarity Result (Saved to History)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_molarityResult!.molarityM.toStringAsFixed(4)} M (mol/L)',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      'Solute Moles: ${_molarityResult!.moles.toStringAsFixed(5)} mol',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      'Volume: ${_molarityResult!.volumeLiters.toStringAsFixed(4)} L',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    if (_molarityResult!.molarMassUsed != null)
                      Text(
                        'Parsed Molar Mass: ${_molarityResult!.molarMassUsed!.toStringAsFixed(3)} g/mol',
                        style: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDilutionCard(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _dilutionFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solution Dilution Solver',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Leave the unknown field blank (enter any 3 values):',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _m1Ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'M₁ Stock (M)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _v1Ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'V₁ Stock ($_dilutionVolumeUnit)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _m2Ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'M₂ Final (M)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _v2Ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'V₂ Final ($_dilutionVolumeUnit)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Volume Unit: '),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('mL'),
                        selected: _dilutionVolumeUnit == 'mL',
                        onSelected: (_) =>
                            setState(() => _dilutionVolumeUnit = 'mL'),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('L'),
                        selected: _dilutionVolumeUnit == 'L',
                        onSelected: (_) =>
                            setState(() => _dilutionVolumeUnit = 'L'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _computeDilution,
                      icon: const Icon(Icons.calculate),
                      label: const Text('Solve Dilution'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_dilutionError != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _dilutionError!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (_dilutionResult != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solved Variable: ${_dilutionResult!.solvedVariable}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      switch (_dilutionResult!.solvedVariable) {
                        'M1' =>
                          'M₁ = ${_dilutionResult!.m1.toStringAsFixed(4)} M',
                        'V1' =>
                          'V₁ = ${_dilutionResult!.v1.toStringAsFixed(3)} $_dilutionVolumeUnit',
                        'M2' =>
                          'M₂ = ${_dilutionResult!.m2.toStringAsFixed(4)} M',
                        _ =>
                          'V₂ = ${_dilutionResult!.v2.toStringAsFixed(3)} $_dilutionVolumeUnit',
                      },
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      'M₁ = ${_dilutionResult!.m1.toStringAsFixed(4)} M  •  V₁ = ${_dilutionResult!.v1.toStringAsFixed(2)} $_dilutionVolumeUnit',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      'M₂ = ${_dilutionResult!.m2.toStringAsFixed(4)} M  •  V₂ = ${_dilutionResult!.v2.toStringAsFixed(2)} $_dilutionVolumeUnit',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}