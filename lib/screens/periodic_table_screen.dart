import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../data/periodic_table_data.dart';
import '../models/chemical_element.dart';

class PeriodicTableScreen extends StatefulWidget {
  const PeriodicTableScreen({super.key});

  @override
  State<PeriodicTableScreen> createState() => _PeriodicTableScreenState();
}

class _PeriodicTableScreenState extends State<PeriodicTableScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'ALL';

  Color _categoryColor(String category) {
    return switch (category) {
      'Alkali Metal' => const Color(0xFFEF4444),
      'Alkaline Earth Metal' => const Color(0xFFF97316),
      'Transition Metal' => const Color(0xFFEAB308),
      'Post-Transition Metal' => const Color(0xFF22C55E),
      'Metalloid' => const Color(0xFF14B8A6),
      'Reactive Nonmetal' => const Color(0xFF06B6D4),
      'Halogen' => const Color(0xFF3B82F6),
      'Noble Gas' => const Color(0xFF8B5CF6),
      'Lanthanide' => const Color(0xFFEC4899),
      'Actinide' => const Color(0xFFF43F5E),
      _ => Colors.blueGrey,
    };
  }

  bool _matchesFilter(ChemicalElement el) {
    final matchesCat =
        _selectedCategory == 'ALL' || el.category == _selectedCategory;
    final q = _searchQuery.trim().toLowerCase();
    final matchesQuery = q.isEmpty ||
        el.symbol.toLowerCase().contains(q) ||
        el.name.toLowerCase().contains(q) ||
        el.atomicNumber.toString() == q;
    return matchesCat && matchesQuery;
  }

  void _showElementSheet(ChemicalElement el) {
    final color = _categoryColor(el.category);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      border: Border.all(color: color, width: 2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${el.atomicNumber}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          el.symbol,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          el.name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: color.withValues(alpha: 0.15),
                          side: BorderSide(color: color.withValues(alpha: 0.5)),
                          label: Text(
                            el.category,
                            style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow('Atomic Number', '${el.atomicNumber}'),
              _detailRow('Atomic Mass', '${el.atomicMass} u (g/mol)'),
              _detailRow('Group / Period', 'Group ${el.group} • Period ${el.period > 7 ? (el.period == 8 ? 6 : 7) : el.period}'),
              _detailRow('Electron Config', el.electronConfig),
              _detailRow(
                'Electronegativity',
                el.electronegativity != null
                    ? '${el.electronegativity} (Pauling)'
                    : 'N/A',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: el.symbol));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Copied "${el.symbol}" (${el.atomicMass} g/mol) to clipboard.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.copy),
                label: Text('Copy Symbol (${el.symbol})'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFiltering =
        _searchQuery.trim().isNotEmpty || _selectedCategory != 'ALL';
    final categories = PeriodicTableData.elements
    .map((e) => e.category)
    .toSet()
    .toList();
    final filters = ['ALL', ...categories];

    // Map main grid coordinates (period 1-7, group 1-18) excluding 57-71 & 89-103
    final gridMap = <String, ChemicalElement>{
      for (final el in PeriodicTableData.elements)
        if (!((el.atomicNumber >= 57 && el.atomicNumber <= 71) ||
            (el.atomicNumber >= 89 && el.atomicNumber <= 103)))
          '${el.period}_${el.group}': el,
    };

    // Pull Lanthanides and Actinides directly by atomic number
    final lanthanides = PeriodicTableData.elements
        .where((e) => e.atomicNumber >= 57 && e.atomicNumber <= 71)
        .toList()
      ..sort((a, b) => a.atomicNumber.compareTo(b.atomicNumber));

    final actinides = PeriodicTableData.elements
        .where((e) => e.atomicNumber >= 89 && e.atomicNumber <= 103)
        .toList()
      ..sort((a, b) => a.atomicNumber.compareTo(b.atomicNumber));

    const double tileSize = 48;
    const double gap = 4;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search symbol, name, or atomic number (e.g. Fe, 26)...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final cat = filters[index];
              final label = cat == 'ALL' ? 'All 118' : cat;
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(label, style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: cat == 'ALL'
                    ? null
                    : _categoryColor(cat).withValues(alpha: 0.25),
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.touch_app_outlined,
                  size: 14, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                'Scroll horizontally or tap any element for full details',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final period in [1, 2, 3, 4, 5, 6, 7])
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: Row(
                        children: [
                          for (int group = 1; group <= 18; group++)
                            Padding(
                              padding: const EdgeInsets.only(right: gap),
                              child: _buildCell(
                                el: gridMap['${period}_$group'],
                                period: period,
                                group: group,
                                size: tileSize,
                                isFiltering: isFiltering,
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(bottom: gap),
                    child: Row(
                      children: [
                        SizedBox(
                          width: (tileSize + gap) * 2,
                          child: Text(
                            'Lanthanides\n(57–71)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFEC4899),
                            ),
                          ),
                        ),
                        for (final el in lanthanides)
                          Padding(
                            padding: const EdgeInsets.only(right: gap),
                            child: _buildCell(
                              el: el,
                              period: 8,
                              group: el.group,
                              size: tileSize,
                              isFiltering: isFiltering,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: gap),
                    child: Row(
                      children: [
                        SizedBox(
                          width: (tileSize + gap) * 2,
                          child: Text(
                            'Actinides\n(89–103)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFF43F5E),
                            ),
                          ),
                        ),
                        for (final el in actinides)
                          Padding(
                            padding: const EdgeInsets.only(right: gap),
                            child: _buildCell(
                              el: el,
                              period: 9,
                              group: el.group,
                              size: tileSize,
                              isFiltering: isFiltering,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCell({
    required ChemicalElement? el,
    required int period,
    required int group,
    required double size,
    required bool isFiltering,
  }) {
    if (el == null) {
      // Show compact placeholder markers for Lanthanides (57-71) & Actinides (89-103)
      if (period == 6 && group == 3) {
        return _seriesMarker('57–71', const Color(0xFFEC4899), size);
      }
      if (period == 7 && group == 3) {
        return _seriesMarker('89–103', const Color(0xFFF43F5E), size);
      }
      return SizedBox(width: size, height: size);
    }

    final color = _categoryColor(el.category);
    final highlighted = _matchesFilter(el);

    return Opacity(
      opacity: (!isFiltering || highlighted) ? 1.0 : 0.22,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _showElementSheet(el),
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: highlighted && isFiltering ? 0.30 : 0.16),
            border: Border.all(
              color: color.withValues(alpha: highlighted && isFiltering ? 1.0 : 0.65),
              width: highlighted && isFiltering ? 2.0 : 1.0,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Text(
                  '${el.atomicNumber}',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                  ),
                ),
              ),
              Text(
                el.symbol,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                  height: 1.0,
                ),
              ),
              Text(
                el.atomicMass.toStringAsFixed(1),
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: const TextStyle(fontSize: 8.5, height: 1.0),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _seriesMarker(String range, Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        range,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}