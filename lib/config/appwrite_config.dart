class AppwriteConfig {
  static const String endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String projectId = '6b1da0710016625ef8ab';
  static const String databaseId = '6b1da3b3002a18ad4c98';
  static const String calculationRecordsTableId = '6b1da3d80027eb8bb3eb';

  static bool get isConfigured =>
      projectId.isNotEmpty &&
      databaseId.isNotEmpty &&
      calculationRecordsTableId.isNotEmpty;
}