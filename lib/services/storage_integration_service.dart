import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/storage_config_model.dart';
import '../models/submission_model.dart';
import '../models/form_models.dart';

class StorageIntegrationService {
  Future<String> submitData(FormSubmission submission, CompanyStorageConfig config, {FormModel? formModel, DataStoreConfig? formConfig}) async {
    // If the form has a specific dataStoreConfig that is not default, we prioritize it
    if (formConfig != null && formConfig.type != DataStoreType.firebase) {
      switch (formConfig.type) {
        case DataStoreType.googleSheets:
          String? url = formConfig.endpointUrl;
          if (url == null || url.isEmpty) {
            // Fallback to company-wide config if it matches Google Sheets
            if (config.storageType == StorageType.googleSheets && config.googleAppsScriptUrl != null && config.googleAppsScriptUrl!.isNotEmpty) {
              url = config.googleAppsScriptUrl;
            }
          }
          if (url == null || url.isEmpty) {
            throw Exception('Form is configured for Google Sheets, but no Webhook URL is set in form or company settings.');
          }
          // Map formConfig to a temporary CompanyStorageConfig for the existing methods
          final tempConfig = CompanyStorageConfig(
            companyId: config.companyId,
            storageType: StorageType.googleSheets,
            googleAppsScriptUrl: url,
          );
          await _submitToGoogleSheets(submission, tempConfig, formModel);
          return 'Google Sheets';
        case DataStoreType.supabase:
          String? url = formConfig.endpointUrl;
          String? key = formConfig.apiKey;
          if (url == null || url.isEmpty) {
            if (config.storageType == StorageType.supabase && config.supabaseUrl != null && config.supabaseUrl!.isNotEmpty) {
              url = config.supabaseUrl;
              key = config.supabaseAnonKey;
            }
          }
          if (url == null || url.isEmpty) {
            throw Exception('Form is configured for Supabase, but no URL/Key is set in form or company settings.');
          }
          final tempConfig = CompanyStorageConfig(
            companyId: config.companyId,
            storageType: StorageType.supabase,
            supabaseUrl: url,
            supabaseAnonKey: key,
          );
          await _submitToSupabase(submission, tempConfig);
          return 'Supabase';
        default:
          break;
      }
    }

    // Fallback to company-wide config
    switch (config.storageType) {
      case StorageType.googleSheets:
        await _submitToGoogleSheets(submission, config, formModel);
        return 'Google Sheets';
      case StorageType.supabase:
        await _submitToSupabase(submission, config);
        return 'Supabase';
      case StorageType.customFirebase:
        await _submitToCustomFirebaseREST(submission, config);
        return 'Custom Firebase';
      case StorageType.defaultFirebase:
        return 'Database';
    }
  }

  Future<void> _submitToGoogleSheets(FormSubmission submission, CompanyStorageConfig config, FormModel? formModel) async {
    if (config.googleAppsScriptUrl == null || config.googleAppsScriptUrl!.isEmpty) {
      throw Exception('Missing Google Apps Script Web App URL');
    }

    try {
      Map<String, String> questionTitles = {};
      Map<String, QuestionType> questionTypes = {};
      if (formModel != null) {
        Map<String, int> titleCounts = {};
        int qIndex = 1;
        for (var section in formModel.sections) {
          for (var question in section.questions) {
            String title = question.title.trim();
            if (title.isEmpty) {
              title = 'Question_$qIndex';
            }
            if (titleCounts.containsKey(title)) {
              final count = titleCounts[title]! + 1;
              titleCounts[title] = count;
              title = '$title ($count)';
            } else {
              titleCounts[title] = 1;
            }
            questionTitles[question.id] = title;
            questionTypes[question.id] = question.type;
            qIndex++;
          }
        }
      }

      // Base64 encode files
      Map<String, dynamic> modifiedAnswers = {};
      for (var entry in submission.answers.entries) {
        final key = entry.key;
        final val = entry.value?.toString() ?? '';
        
        String finalKey = questionTitles[key] ?? key;
        dynamic finalValue = entry.value;

        if (finalValue == null) {
          finalValue = '';
        } else if (finalValue is DateTime) {
          finalValue = finalValue.toIso8601String();
        } else if (finalValue is List) {
          finalValue = finalValue.join(', ');
        } else if (finalValue is Map) {
          finalValue = jsonEncode(finalValue);
        } else {
          finalValue = finalValue.toString();
        }

        final valLower = val.toLowerCase();
        final qType = questionTypes[key];
        final isFileQuestion = qType == QuestionType.photo || qType == QuestionType.video || qType == QuestionType.audio || qType == QuestionType.fileUpload || qType == QuestionType.signature;
        
        bool seemsLikeFile = isFileQuestion || (val.startsWith('/') || val.startsWith('file://') || val.startsWith('blob:')) && 
          (valLower.endsWith('.jpg') || valLower.endsWith('.jpeg') || valLower.endsWith('.png') || valLower.endsWith('.mp4') || valLower.endsWith('.m4a') || valLower.endsWith('.pdf'));

        if (seemsLikeFile && val.isNotEmpty) {
          try {
            // Determine basic mime type
            String mimeType = 'application/octet-stream';
            if (valLower.endsWith('.jpg') || valLower.endsWith('.jpeg') || qType == QuestionType.photo) mimeType = 'image/jpeg';
            else if (valLower.endsWith('.png')) mimeType = 'image/png';
            else if (valLower.endsWith('.mp4') || qType == QuestionType.video) mimeType = 'video/mp4';
            else if (valLower.endsWith('.m4a') || qType == QuestionType.audio) mimeType = 'audio/m4a';
            else if (valLower.endsWith('.pdf')) mimeType = 'application/pdf';
            
            if (kIsWeb && val.startsWith('blob:')) {
               final response = await http.get(Uri.parse(val));
               if (response.statusCode == 200) {
                 final bytes = response.bodyBytes;
                 final base64String = base64Encode(bytes);
                 finalValue = 'data:$mimeType;base64,$base64String';
               }
            } else if (!kIsWeb) {
              String filePath = val;
              if (filePath.startsWith('file://')) filePath = filePath.replaceFirst('file://', '');
              
              final file = File(filePath);
              if (await file.exists()) {
                final bytes = await file.readAsBytes();
                final base64String = base64Encode(bytes);
                finalValue = 'data:$mimeType;base64,$base64String';
              }
            } else {
               finalValue = val; 
            }
          } catch (e) {
            print('Error encoding file $val: $e');
          }
        }
        modifiedAnswers[finalKey] = finalValue;
      }

      final payload = submission.toJson();
      payload['answers'] = modifiedAnswers;
      
      // Prioritize formName from submission object, fallback to formModel title
      if (submission.formName != null) {
        payload['formName'] = submission.formName;
      } else if (formModel != null) {
        payload['formName'] = formModel.title;
      }

      final url = Uri.parse(config.googleAppsScriptUrl!);
      
      http.Response response;

      if (kIsWeb) {
        // Web browsers handle 302 redirects natively and correctly.
        // Also, fetch API on web does not allow manual redirect interception due to CORS.
        response = await http.post(
          url,
          headers: {'Content-Type': 'text/plain'},
          body: jsonEncode(payload),
        );
      } else {
        // On mobile, dart:io handles 302 redirects improperly for Google Apps Script.
        // We must manually intercept and follow the redirect.
        final request = http.Request('POST', url)
          ..followRedirects = false
          ..headers['Content-Type'] = 'text/plain'
          ..body = jsonEncode(payload);

        final client = http.Client();
        try {
          final streamedResponse = await client.send(request);
          response = await http.Response.fromStream(streamedResponse);
          
          if (response.statusCode == 302 || response.statusCode == 303 || response.statusCode == 307) {
            final redirectUrl = response.headers['location'];
            if (redirectUrl != null) {
              response = await client.get(Uri.parse(redirectUrl));
            }
          }
        } finally {
          client.close();
        }
      }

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
      if (e.toString().contains('Failed to fetch')) {
        throw Exception('CORS Error or Invalid Webhook URL. Please ensure your Apps Script is deployed exactly with "Who has access" set to "Anyone". The URL you provided may be invalid or require login.');
      }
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
