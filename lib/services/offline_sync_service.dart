import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/form_models.dart';
import '../models/submission_model.dart';

class OfflineSyncService extends GetxService {
  late SharedPreferences _prefs;
  
  static const String keyCachedForms = 'cached_forms';
  static const String keySubmissions = 'offline_submissions';
  static const String keySubmissionHistory = 'submission_history';

  Future<OfflineSyncService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  // --- FORM CACHING ---
  
  Future<void> cacheForms(List<FormModel> forms) async {
    final List<Map<String, dynamic>> jsonList = forms.map((f) => f.toJson()).toList();
    await _prefs.setString(keyCachedForms, jsonEncode(jsonList));
  }

  List<FormModel> getCachedForms() {
    final String? cachedStr = _prefs.getString(keyCachedForms);
    if (cachedStr == null) return [];
    
    try {
      final List<dynamic> decodedList = jsonDecode(cachedStr);
      return decodedList.map((item) => FormModel.fromJson(item)).toList();
    } catch (e) {
      print("Error decoding cached forms: $e");
      return [];
    }
  }

  // --- SUBMISSION HISTORY ---

  Future<void> addToHistory(FormSubmission submission) async {
    final List<FormSubmission> history = getSubmissionHistory();
    
    final index = history.indexWhere((s) => s.id == submission.id);
    if (index >= 0) {
      history[index] = submission;
    } else {
      history.insert(0, submission); // Add to top
    }
    
    final List<Map<String, dynamic>> jsonList = history.map((s) => s.toJson()).toList();
    await _prefs.setString(keySubmissionHistory, jsonEncode(jsonList));
  }

  Future<void> updateHistorySyncStatus(String submissionId, bool synced) async {
    final List<FormSubmission> history = getSubmissionHistory();
    final index = history.indexWhere((s) => s.id == submissionId);
    if (index >= 0) {
      history[index].synced = synced;
      final List<Map<String, dynamic>> jsonList = history.map((s) => s.toJson()).toList();
      await _prefs.setString(keySubmissionHistory, jsonEncode(jsonList));
    }
  }

  List<FormSubmission> getSubmissionHistory() {
    final String? cachedStr = _prefs.getString(keySubmissionHistory);
    if (cachedStr == null) return [];
    
    try {
      final List<dynamic> decodedList = jsonDecode(cachedStr);
      return decodedList.map((item) => FormSubmission.fromJson(item)).toList();
    } catch (e) {
      print("Error decoding submission history: $e");
      return [];
    }
  }

  // --- SUBMISSIONS (PENDING) ---

  Future<void> saveSubmission(FormSubmission submission) async {
    final List<FormSubmission> existing = getUnsyncedSubmissions();
    
    // Check if it already exists, replace it
    final index = existing.indexWhere((s) => s.id == submission.id);
    if (index >= 0) {
      existing[index] = submission;
    } else {
      existing.add(submission);
    }
    
    final List<Map<String, dynamic>> jsonList = existing.map((s) => s.toJson()).toList();
    await _prefs.setString(keySubmissions, jsonEncode(jsonList));
  }

  List<FormSubmission> getUnsyncedSubmissions() {
    final String? cachedStr = _prefs.getString(keySubmissions);
    if (cachedStr == null) return [];
    
    try {
      final List<dynamic> decodedList = jsonDecode(cachedStr);
      return decodedList.map((item) => FormSubmission.fromJson(item)).where((s) => !s.synced).toList();
    } catch (e) {
      print("Error decoding offline submissions: $e");
      return [];
    }
  }

  Future<void> markSubmissionAsSynced(String submissionId) async {
    final List<FormSubmission> existing = getUnsyncedSubmissions();
    final index = existing.indexWhere((s) => s.id == submissionId);
    
    if (index >= 0) {
      existing[index].synced = true;
      existing.removeAt(index); // Just clear it fully from the un-synced list
      
      final List<Map<String, dynamic>> jsonList = existing.map((s) => s.toJson()).toList();
      await _prefs.setString(keySubmissions, jsonEncode(jsonList));
    }
  }
}
