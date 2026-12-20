import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/analysis_calc_screen.dart';
import 'screens/equation_balancer_screen.dart';
import 'screens/solutions_calc_screen.dart';
import 'services/appwrite_sync_service.dart';
import 'screens/periodic_table_screen.dart';
import 'screens/reports_sync_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final initialDark = prefs.getBool('chem_is_dark_mode') ?? true;

  final syncService = AppwriteSyncService();
  await syncService.initialize();

  runApp(ChemistryLabApp(
    syncService: syncService,
    initialDarkMode: initialDark,
  ));
}

class ChemistryLabApp extends StatefulWidget {
  final AppwriteSyncService syncService;
  final bool initialDarkMode;

  const ChemistryLabApp({
    super.key,
    required this.syncService,
    this.initialDarkMode = true,
  });

  @override
  State<ChemistryLabApp> createState() => _ChemistryLabAppState();
}

class _ChemistryLabAppState extends State<ChemistryLabApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
  }

  Future<void> _toggleTheme() async {
    final next = !_isDarkMode;
    setState(() => _isDarkMode = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('chem_is_dark_mode', next);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.syncService,
      builder: (context, _) {
        return MaterialApp(
          title: 'DIZZZY Chemistry Lab Calculator',
          debugShowCheckedModeBanner: false,
          themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF2563EB),
            brightness: Brightness.light,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF38BDF8),
            brightness: Brightness.dark,
          ),
          home: HomeShellScreen(
            syncService: widget.syncService,
            isDarkMode: _isDarkMode,
            onToggleTheme: _toggleTheme,
          ),
        );
      },
    );
  }
}

class HomeShellScreen extends StatefulWidget {
  final AppwriteSyncService syncService;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const HomeShellScreen({
    super.key,
    required this.syncService,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Solutions Lab',
      'Analysis & Cells',
      'Equation Balancer',
      'Periodic Table',
      'History & Reports',
    ];

    final screens = [
      SolutionsCalcScreen(syncService: widget.syncService),
      AnalysisCalcScreen(syncService: widget.syncService),
      EquationBalancerScreen(syncService: widget.syncService),
      const PeriodicTableScreen(),
      ReportsSyncScreen(syncService: widget.syncService),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Chip(
              avatar: Icon(
                widget.syncService.isSignedIn
                    ? Icons.cloud_done
                    : Icons.cloud_off,
                size: 16,
              ),
              label: Text(
                '${widget.syncService.records.length}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
            ),
            tooltip: 'Toggle Theme',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Solutions',
          ),
          NavigationDestination(
            icon: Icon(Icons.biotech_outlined),
            selectedIcon: Icon(Icons.biotech),
            label: 'Analysis',
          ),
          NavigationDestination(
            icon: Icon(Icons.balance_outlined),
            selectedIcon: Icon(Icons.balance),
            label: 'Balancer',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Elements',
          ),
          NavigationDestination(
            icon: Icon(Icons.picture_as_pdf_outlined),
            selectedIcon: Icon(Icons.picture_as_pdf),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}