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
  
  // Google Sheets (via Apps Script Webhook)
  final String? googleAppsScriptUrl;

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
    this.googleAppsScriptUrl,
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
      googleAppsScriptUrl: json['googleAppsScriptUrl'],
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
      'googleAppsScriptUrl': googleAppsScriptUrl,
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
