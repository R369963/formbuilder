import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/submission_model.dart';

class DataFetchService {
  /// Fetches form submissions from a Google Apps Script Web App.
  /// The Web App must handle doGet requests and return a JSON array of submissions.
  Future<List<FormSubmission>> fetchFromGoogleSheets(String url, String formId) async {
    try {
      final uri = Uri.parse(url).replace(queryParameters: {'formId': formId});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        // Some Apps Scripts return HTML on error even with 200 OK
        if (response.body.trim().startsWith('<')) {
          throw Exception('Invalid response format: Expected JSON but received HTML. Ensure the Apps Script is deployed as "Anyone".');
        }

        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) {
          // If the JSON is coming from Apps Script, it might have slightly different field names
          // or nested answers. FormSubmission.fromJson should be robust enough.
          return FormSubmission.fromJson(Map<String, dynamic>.from(json));
        }).toList();
      } else {
        throw Exception('Failed to fetch data from Google Sheets: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching from Google Sheets: $e');
      rethrow;
    }
  }
}
