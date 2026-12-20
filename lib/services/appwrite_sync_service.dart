import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/appwrite_config.dart';
import '../models/calculation_record.dart';

class AppwriteSyncService extends ChangeNotifier {
  static const String _localHistoryKey = 'dizzzy_chem_history_v1';

  late final Client _client;
  late final Account _account;
  late final TablesDB _tablesDB;

  models.User? _currentUser;
  List<CalculationRecord> _records = [];
  bool _isSyncing = false;
  String? _statusMessage;

  models.User? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  List<CalculationRecord> get records => List.unmodifiable(_records);
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;

  int get unsyncedCount => _records.where((r) => !r.isSynced).length;

  AppwriteSyncService() {
    _client = Client()
        .setEndpoint(AppwriteConfig.endpoint)
        .setProject(AppwriteConfig.projectId);
    _account = Account(_client);
    _tablesDB = TablesDB(_client);
  }

  Future<void> initialize() async {
    await _loadLocalRecords();
    if (!AppwriteConfig.isConfigured) return;

    try {
      _currentUser = await _account.get();
      notifyListeners();
      await syncNow();
    } on AppwriteException {
      _currentUser = null;
      notifyListeners();
    }
  }

  Future<void> _loadLocalRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localHistoryKey) ?? '';
    _records = CalculationRecord.decodeList(raw);
    notifyListeners();
  }

  Future<void> _persistLocalRecords() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localHistoryKey,
      CalculationRecord.encodeList(_records),
    );
  }

  // --- Authentication ---

  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!AppwriteConfig.isConfigured) {
      return 'Update AppwriteConfig with your Project, Database, and Table IDs first.';
    }
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      await _account.create(
        userId: ID.unique(),
        email: email.trim(),
        password: password,
        name: name.trim(),
      );
      await _account.createEmailPasswordSession(
        email: email.trim(),
        password: password,
      );
      _currentUser = await _account.get();
      _isSyncing = false;
      notifyListeners();
      await syncNow();
      return null;
    } on AppwriteException catch (e) {
      _isSyncing = false;
      notifyListeners();
      return e.message ?? 'Account registration failed.';
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    if (!AppwriteConfig.isConfigured) {
      return 'Update AppwriteConfig with your Project, Database, and Table IDs first.';
    }
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      await _account.createEmailPasswordSession(
        email: email.trim(),
        password: password,
      );
      _currentUser = await _account.get();
      _isSyncing = false;
      notifyListeners();
      await syncNow();
      return null;
    } on AppwriteException catch (e) {
      _isSyncing = false;
      notifyListeners();
      return e.message ?? 'Sign-in failed.';
    }
  }

  Future<void> signOut() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } on AppwriteException {
      // Clear local session state even if offline
    }
    _currentUser = null;
    _statusMessage = 'Signed out. Local offline history retained.';
    notifyListeners();
  }

  // --- Offline-First Record Save, Delete & Cloud Sync ---

  Future<void> addCalculation({
    required String calculatorType,
    String formulaLatex = '',
    required String inputsSummary,
    required String resultSummary,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    final newRecord = CalculationRecord(
      localId: 'local_${DateTime.now().microsecondsSinceEpoch}',
      userId: _currentUser?.$id ?? '',
      calculatorType: calculatorType,
      formulaLatex: formulaLatex,
      inputsSummary: inputsSummary,
      resultSummary: resultSummary,
      createdAt: nowIso,
      isSynced: false,
    );

    _records = [newRecord, ..._records];
    await _persistLocalRecords();
    notifyListeners();

    if (isSignedIn && AppwriteConfig.isConfigured) {
      await syncNow();
    }
  }

  Future<void> deleteRecord(CalculationRecord record) async {
    _records = _records.where((r) => r.localId != record.localId).toList();
    await _persistLocalRecords();
    notifyListeners();

    if (isSignedIn &&
        AppwriteConfig.isConfigured &&
        record.remoteRowId != null &&
        record.remoteRowId!.isNotEmpty) {
      try {
        await _tablesDB.deleteRow(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.calculationRecordsTableId,
          rowId: record.remoteRowId!,
        );
      } on AppwriteException {
        // Ignore if already deleted remotely or offline
      }
    }
  }

  Future<void> clearLocalHistory() async {
    _records = [];
    await _persistLocalRecords();
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (!isSignedIn || !AppwriteConfig.isConfigured || _isSyncing) return;

    _isSyncing = true;
    _statusMessage = 'Syncing with Appwrite...';
    notifyListeners();

    try {
      final uid = _currentUser!.$id;

      // 1. Push any unsynced local records to Appwrite TablesDB
      final updatedLocal = <CalculationRecord>[];
      for (final rec in _records) {
        if (!rec.isSynced) {
          final createdRow = await _tablesDB.createRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.calculationRecordsTableId,
            rowId: ID.unique(),
            data: rec.toAppwriteData(uid),
          );
          updatedLocal.add(rec.copyWith(
            remoteRowId: createdRow.$id,
            userId: uid,
            isSynced: true,
          ));
        } else {
          updatedLocal.add(rec);
        }
      }

      // 2. Pull the user's cloud rows from Appwrite TablesDB
      final remoteList = await _tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.calculationRecordsTableId,
        queries: [
          Query.equal('user_id', uid),
          Query.orderDesc('created_at'),
          Query.limit(100),
        ],
      );

      final remoteRecords = remoteList.rows
          .map((row) => CalculationRecord.fromAppwriteRow(
                rowId: row.$id,
                data: row.data,
              ))
          .toList();

      // Merge remote rows with any local rows by remoteRowId
      final mergedById = <String, CalculationRecord>{};
      for (final r in remoteRecords) {
        mergedById[r.remoteRowId ?? r.localId] = r;
      }
      for (final l in updatedLocal) {
        final key = l.remoteRowId ?? l.localId;
        mergedById.putIfAbsent(key, () => l);
      }

      final mergedList = mergedById.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _records = mergedList;
      await _persistLocalRecords();
      _statusMessage = 'Synced (${_records.length} records)';
    } on AppwriteException catch (e) {
      _statusMessage = e.message ?? 'Sync failed. Will retry when online.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}