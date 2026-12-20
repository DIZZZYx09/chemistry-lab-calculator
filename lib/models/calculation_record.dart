import 'dart:convert';

class CalculationRecord {
  final String localId;
  final String? remoteRowId;
  final String userId;
  final String calculatorType;
  final String formulaLatex;
  final String inputsSummary;
  final String resultSummary;
  final String createdAt;
  final bool isSynced;

  const CalculationRecord({
    required this.localId,
    this.remoteRowId,
    this.userId = '',
    required this.calculatorType,
    this.formulaLatex = '',
    required this.inputsSummary,
    required this.resultSummary,
    required this.createdAt,
    this.isSynced = false,
  });

  CalculationRecord copyWith({
    String? localId,
    String? remoteRowId,
    String? userId,
    String? calculatorType,
    String? formulaLatex,
    String? inputsSummary,
    String? resultSummary,
    String? createdAt,
    bool? isSynced,
  }) {
    return CalculationRecord(
      localId: localId ?? this.localId,
      remoteRowId: remoteRowId ?? this.remoteRowId,
      userId: userId ?? this.userId,
      calculatorType: calculatorType ?? this.calculatorType,
      formulaLatex: formulaLatex ?? this.formulaLatex,
      inputsSummary: inputsSummary ?? this.inputsSummary,
      resultSummary: resultSummary ?? this.resultSummary,
      createdAt: createdAt ?? this.createdAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'local_id': localId,
      'remote_row_id': remoteRowId,
      'user_id': userId,
      'calculator_type': calculatorType,
      'formula_latex': formulaLatex,
      'inputs_summary': inputsSummary,
      'result_summary': resultSummary,
      'created_at': createdAt,
      'is_synced': isSynced,
    };
  }

  factory CalculationRecord.fromLocalMap(Map<String, dynamic> map) {
    return CalculationRecord(
      localId: map['local_id']?.toString() ?? '',
      remoteRowId: map['remote_row_id']?.toString(),
      userId: map['user_id']?.toString() ?? '',
      calculatorType: map['calculator_type']?.toString() ?? '',
      formulaLatex: map['formula_latex']?.toString() ?? '',
      inputsSummary: map['inputs_summary']?.toString() ?? '',
      resultSummary: map['result_summary']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
      isSynced: map['is_synced'] == true,
    );
  }

  /// Payload matching the Appwrite calculation_records table columns
  Map<String, dynamic> toAppwriteData(String authenticatedUserId) {
    return {
      'user_id': authenticatedUserId,
      'calculator_type': calculatorType,
      'formula_latex': formulaLatex,
      'inputs_summary': inputsSummary,
      'result_summary': resultSummary,
      'created_at': createdAt,
    };
  }

  factory CalculationRecord.fromAppwriteRow({
    required String rowId,
    required Map<String, dynamic> data,
  }) {
    return CalculationRecord(
      localId: rowId,
      remoteRowId: rowId,
      userId: data['user_id']?.toString() ?? '',
      calculatorType: data['calculator_type']?.toString() ?? '',
      formulaLatex: data['formula_latex']?.toString() ?? '',
      inputsSummary: data['inputs_summary']?.toString() ?? '',
      resultSummary: data['result_summary']?.toString() ?? '',
      createdAt: data['created_at']?.toString() ?? '',
      isSynced: true,
    );
  }

  static String encodeList(List<CalculationRecord> records) {
    return jsonEncode(records.map((r) => r.toLocalMap()).toList());
  }

  static List<CalculationRecord> decodeList(String rawJson) {
    if (rawJson.trim().isEmpty) return [];
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map((e) => CalculationRecord.fromLocalMap(e as Map<String, dynamic>))
        .toList();
  }
}