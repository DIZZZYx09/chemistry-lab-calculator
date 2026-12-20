import 'package:material_ui/material_ui.dart';
import '../services/appwrite_sync_service.dart';
import '../services/chemistry_engine.dart';

class EquationBalancerScreen extends StatefulWidget {
  final AppwriteSyncService syncService;

  const EquationBalancerScreen({super.key, required this.syncService});

  @override
  State<EquationBalancerScreen> createState() => _EquationBalancerScreenState();
}

class _EquationBalancerScreenState extends State<EquationBalancerScreen> {
  final _equationCtrl = TextEditingController();
  BalancedEquationResult? _result;
  String? _errorText;

  static const List<String> _sampleEquations = [
    'Fe + O2 -> Fe2O3',
    'H2 + O2 -> H2O',
    'C3H8 + O2 -> CO2 + H2O',
    'Al + HCl -> AlCl3 + H2',
    'KMnO4 + HCl -> KCl + MnCl2 + H2O + Cl2',
  ];

  @override
  void dispose() {
    _equationCtrl.dispose();
    super.dispose();
  }

  void _insertSymbol(String symbol) {
    final text = _equationCtrl.text;
    final selection = _equationCtrl.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, symbol);

    _equationCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
  }

  Future<void> _balance() async {
    setState(() {
      _errorText = null;
      _result = null;
    });

    try {
      final res = ChemistryEngine.balanceEquation(_equationCtrl.text);
      setState(() => _result = res);

      await widget.syncService.addCalculation(
        calculatorType: 'Equation Balancer',
        formulaLatex: res.formattedEquation,
        inputsSummary: 'Input: ${_equationCtrl.text.trim()}',
        resultSummary: res.formattedEquation,
      );
    } on FormatException catch (e) {
      setState(() => _errorText = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Chemical Equation Balancer',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Solves stoichiometric coefficients using exact rational Gaussian elimination.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _equationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unbalanced Equation',
                    hintText: 'e.g. Fe + O2 -> Fe2O3',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _balance(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text(' + '),
                      onPressed: () => _insertSymbol(' + '),
                    ),
                    ActionChip(
                      label: const Text(' -> '),
                      onPressed: () => _insertSymbol(' -> '),
                    ),
                    ActionChip(
                      label: const Text('('),
                      onPressed: () => _insertSymbol('('),
                    ),
                    ActionChip(
                      label: const Text(')'),
                      onPressed: () => _insertSymbol(')'),
                    ),
                  ],
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorText!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _balance,
                        icon: const Icon(Icons.balance),
                        label: const Text('Balance Equation'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () {
                        _equationCtrl.clear();
                        setState(() {
                          _result = null;
                          _errorText = null;
                        });
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Try Sample Reactions',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _sampleEquations
                      .map(
                        (eq) => ActionChip(
                          label: Text(eq),
                          onPressed: () {
                            _equationCtrl.text = eq;
                            _balance();
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        if (_result != null) ...[
          const SizedBox(height: 14),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balanced Equation (Saved to History)',
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    _result!.formattedEquation,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    'Reactants',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: List.generate(
                      _result!.reactants.length,
                      (i) => Chip(
                        label: Text(
                          '${_result!.reactantCoefficients[i]} × ${_result!.reactants[i]}',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Products',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: List.generate(
                      _result!.products.length,
                      (i) => Chip(
                        label: Text(
                          '${_result!.productCoefficients[i]} × ${_result!.products[i]}',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}