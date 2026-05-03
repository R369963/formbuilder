import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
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
        // Handled by default FirebaseFirestore instance in SubmissionController
        break;
    }
  }

  Future<void> _submitToGoogleSheets(FormSubmission submission, CompanyStorageConfig config) async {
    if (config.googleAppsScriptUrl == null || config.googleAppsScriptUrl!.isEmpty) {
      throw Exception('Missing Google Apps Script Web App URL');
    }

    try {
      // Base64 encode files
      Map<String, dynamic> modifiedAnswers = Map.from(submission.answers);
      for (var key in modifiedAnswers.keys.toList()) {
        final val = modifiedAnswers[key].toString();
        if (val.startsWith('/') && (val.endsWith('.jpg') || val.endsWith('.png') || val.endsWith('.mp4') || val.endsWith('.m4a') || val.endsWith('.pdf'))) {
          try {
            final file = File(val);
            if (await file.exists()) {
              final bytes = await file.readAsBytes();
              final base64String = base64Encode(bytes);
              
              // Determine basic mime type
              String mimeType = 'application/octet-stream';
              if (val.endsWith('.jpg') || val.endsWith('.jpeg')) mimeType = 'image/jpeg';
              else if (val.endsWith('.png')) mimeType = 'image/png';
              else if (val.endsWith('.mp4')) mimeType = 'video/mp4';
              else if (val.endsWith('.pdf')) mimeType = 'application/pdf';
              
              modifiedAnswers[key] = 'data:$mimeType;base64,$base64String';
            }
          } catch (e) {
            print('Error encoding file $val: $e');
          }
        }
      }

      final payload = submission.toJson();
      payload['answers'] = modifiedAnswers;

      final url = Uri.parse(config.googleAppsScriptUrl!);
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 400) {
        throw Exception('Google Sheets Webhook Error: ${response.body}');
      }

      // Google returns HTML if the script is not deployed as "Anyone" or if it crashes
      if (response.body.toLowerCase().contains('<html') || response.body.toLowerCase().contains('<!doctype')) {
        throw Exception('Webhook returned an HTML page. Please ensure your Apps Script is deployed with access set to "Anyone".');
      }

      try {
        final responseData = jsonDecode(response.body);
        if (responseData['status'] == 'error') {
          throw Exception('Apps Script Error: ${responseData['message']}');
        }
      } catch (e) {
        if (e is FormatException) {
          throw Exception('Invalid response from Apps Script: ${response.body}');
        }
        rethrow;
      }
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
