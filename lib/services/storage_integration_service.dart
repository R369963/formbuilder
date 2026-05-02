import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis_auth/auth_io.dart';
import '../models/storage_config_model.dart';
import '../models/submission_model.dart';

class StorageIntegrationService {
  Future<void> submitData(FormSubmission submission, CompanyStorageConfig config) async {
    switch (config.storageType) {
      case StorageType.googleSheets:
        await _submitToGoogleSheets(submission, config);
        break;
      case StorageType.supabase:
        await _submitToSupabase(submission, config);
        break;
      case StorageType.customFirebase:
        // Firebase routing would typically involve initializing a secondary app
        // For simplicity in this demo, we'll assume it's handled via a cloud function or REST API
        await _submitToCustomFirebaseREST(submission, config);
        break;
      case StorageType.defaultFirebase:
      default:
        // Handled by default FirebaseFirestore instance in SubmissionController
        break;
    }
  }

  Future<void> _submitToGoogleSheets(FormSubmission submission, CompanyStorageConfig config) async {
    if (config.googleSheetId == null || config.googleServiceAccountJson == null) {
      throw Exception('Missing Google Sheets Configuration');
    }

    try {
      final credentials = ServiceAccountCredentials.fromJson(config.googleServiceAccountJson!);
      final scopes = [sheets.SheetsApi.spreadsheetsScope];
      final client = await clientViaServiceAccount(credentials, scopes);

      final sheetsApi = sheets.SheetsApi(client);
      
      // Convert submission answers to a flat list for the sheet row
      List<String> rowValues = [];
      rowValues.add(submission.id);
      rowValues.add(submission.submittedAt.toIso8601String());
      rowValues.add(submission.submittedBy ?? 'Anonymous');
      
      submission.answers.forEach((key, value) {
        rowValues.add(value.toString());
      });

      final valueRange = sheets.ValueRange(values: [rowValues]);
      
      await sheetsApi.spreadsheets.values.append(
        valueRange,
        config.googleSheetId!,
        'Sheet1!A:Z', // Assuming default sheet name
        valueInputOption: 'USER_ENTERED',
      );
      
      client.close();
    } catch (e) {
      print('Google Sheets Integration Error: $e');
      rethrow;
    }
  }

  Future<void> _submitToSupabase(FormSubmission submission, CompanyStorageConfig config) async {
    if (config.supabaseUrl == null || config.supabaseAnonKey == null) {
      throw Exception('Missing Supabase Configuration');
    }

    try {
      // For dynamic connections, we might use HTTP directly to avoid re-initializing the singleton client
      final url = Uri.parse('${config.supabaseUrl}/rest/v1/submissions');
      final response = await http.post(
        url,
        headers: {
          'apikey': config.supabaseAnonKey!,
          'Authorization': 'Bearer ${config.supabaseAnonKey!}',
          'Content-Type': 'application/json',
          'Prefer': 'return=minimal',
        },
        body: jsonEncode(submission.toJson()),
      );

      if (response.statusCode >= 400) {
        throw Exception('Supabase Error: ${response.body}');
      }
    } catch (e) {
      print('Supabase Integration Error: $e');
      rethrow;
    }
  }

  Future<void> _submitToCustomFirebaseREST(FormSubmission submission, CompanyStorageConfig config) async {
     if (config.customFirebaseProjectId == null) {
        throw Exception('Missing Custom Firebase Project ID');
     }
     
     // Note: Writing via REST requires either no auth rules or an auth token.
     // Assuming for this MVP the secondary DB allows writes, or the admin provided a REST API key
     try {
       final url = Uri.parse('https://${config.customFirebaseProjectId}.firebaseio.com/submissions/${submission.id}.json');
       final response = await http.put(
         url,
         body: jsonEncode(submission.toJson()),
       );
       
       if (response.statusCode >= 400) {
         throw Exception('Custom Firebase Error: ${response.body}');
       }
     } catch (e) {
       print('Custom Firebase Integration Error: $e');
       rethrow;
     }
  }
}
