import 'dart:convert';

enum StorageType {
  defaultFirebase,
  googleSheets,
  customFirebase,
  supabase
}

class CompanyStorageConfig {
  final String companyId;
  final StorageType storageType;
  
  // Google Sheets & Drive
  final String? googleSheetId;
  final String? googleDriveFolderId;
  final String? googleServiceAccountJson; // Stores the JSON string

  // Custom Firebase
  final String? customFirebaseApiKey;
  final String? customFirebaseProjectId;
  final String? customFirebaseStorageBucket;
  final String? customFirebaseAppId;
  final String? customFirebaseMessagingSenderId;

  // Supabase
  final String? supabaseUrl;
  final String? supabaseAnonKey;

  CompanyStorageConfig({
    required this.companyId,
    this.storageType = StorageType.defaultFirebase,
    this.googleSheetId,
    this.googleDriveFolderId,
    this.googleServiceAccountJson,
    this.customFirebaseApiKey,
    this.customFirebaseProjectId,
    this.customFirebaseStorageBucket,
    this.customFirebaseAppId,
    this.customFirebaseMessagingSenderId,
    this.supabaseUrl,
    this.supabaseAnonKey,
  });

  factory CompanyStorageConfig.fromJson(Map<String, dynamic> json, String companyId) {
    return CompanyStorageConfig(
      companyId: companyId,
      storageType: StorageType.values.firstWhere(
        (e) => e.name == json['storageType'],
        orElse: () => StorageType.defaultFirebase,
      ),
      googleSheetId: json['googleSheetId'],
      googleDriveFolderId: json['googleDriveFolderId'],
      googleServiceAccountJson: json['googleServiceAccountJson'],
      customFirebaseApiKey: json['customFirebaseApiKey'],
      customFirebaseProjectId: json['customFirebaseProjectId'],
      customFirebaseStorageBucket: json['customFirebaseStorageBucket'],
      customFirebaseAppId: json['customFirebaseAppId'],
      customFirebaseMessagingSenderId: json['customFirebaseMessagingSenderId'],
      supabaseUrl: json['supabaseUrl'],
      supabaseAnonKey: json['supabaseAnonKey'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'storageType': storageType.name,
      'googleSheetId': googleSheetId,
      'googleDriveFolderId': googleDriveFolderId,
      'googleServiceAccountJson': googleServiceAccountJson,
      'customFirebaseApiKey': customFirebaseApiKey,
      'customFirebaseProjectId': customFirebaseProjectId,
      'customFirebaseStorageBucket': customFirebaseStorageBucket,
      'customFirebaseAppId': customFirebaseAppId,
      'customFirebaseMessagingSenderId': customFirebaseMessagingSenderId,
      'supabaseUrl': supabaseUrl,
      'supabaseAnonKey': supabaseAnonKey,
    };
  }
}
