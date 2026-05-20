import 'package:flutter/material.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/submission_model.dart';
import '../models/form_models.dart';
import '../models/storage_config_model.dart';
import '../controllers/auth_controller.dart';
import '../services/data_fetch_service.dart';

class ChartData {
  final String label;
  final double value;
  ChartData(this.label, this.value);
}

class DataDashboardController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthController _authController = Get.find<AuthController>();
  final DataFetchService _fetchService = DataFetchService();

  final RxList<FormModel> availableForms = <FormModel>[].obs;
  final Rx<FormModel?> selectedForm = Rx<FormModel?>(null);
  final RxList<FormSubmission> formSubmissions = <FormSubmission>[].obs;
  final RxMap<String, List<FormSubmission>> allFormSubmissions = <String, List<FormSubmission>>{}.obs;
  final RxMap<String, int> cumulativeCounts = <String, int>{}.obs; // formId -> count
  final RxMap<String, String> chartPreferences = <String, String>{}.obs; // questionId -> 'pie' or 'bar'
  final RxBool showCharts = false.obs;

  final RxBool isLoading = false.obs;
  final RxBool canAccessAnalytics = true.obs;

  @override
  void onInit() {
    super.onInit();
    _initDashboard();
  }

  Future<void> _initDashboard() async {
    await checkAccess();
    if (canAccessAnalytics.value) {
      _fetchAvailableForms();
    }
  }

  Future<void> checkAccess() async {
    canAccessAnalytics.value = true;
  }

  Future<void> _fetchAvailableForms() async {
    isLoading.value = true;
    try {
      final user = _authController.currentUser.value;
      if (user == null) return;

      QuerySnapshot snapshot;
      if (user.isAdmin) {
        snapshot = await _firestore
            .collection('forms')
            .where('companyId', isEqualTo: user.companyId)
            .get();
      } else {
        // For users, maybe just fetch forms they have submitted to
        // This can be simplified by fetching submissions first, but we'll fetch forms for their company
        snapshot = await _firestore
            .collection('forms')
            .where('companyId', isEqualTo: user.companyId)
            .get();
      }

      availableForms.value = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['id'] == null) data['id'] = doc.id;
        return FormModel.fromJson(data);
      }).toList();

      await _fetchCumulativeCounts();
      await _fetchAllSubmissions();

      if (availableForms.isNotEmpty) {
        selectForm(null);
      }
    } catch (e) {
      print('‰Error fetching forms for dashboard: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchCumulativeCounts() async {
    for (var form in availableForms) {
      try {
        final aggregateQuery = await _firestore.collection('submissions').where('formId', isEqualTo: form.id).count().get();
        cumulativeCounts[form.id] = aggregateQuery.count ?? 0;
      } catch (e) {
        print('Error fetching count for form ${form.id}: $e');
        cumulativeCounts[form.id] = 0;
      }
    }
  }

  Future<void> selectForm(FormModel? form) async {
    selectedForm.value = form;
    if (form != null) {
      await _fetchSubmissionsForForm(form.id);
    } else {
      formSubmissions.clear();
      await _fetchAllSubmissions();
    }
  }

  Future<void> _fetchAllSubmissions() async {
    isLoading.value = true;
    try {
      allFormSubmissions.clear();
      final user = _authController.currentUser.value;
      if (user == null) return;

      List<Future<void>> futures = [];
      for (var form in availableForms) {
        futures.add(() async {
           try {
             final snapshot = await _firestore.collection('submissions').where('formId', isEqualTo: form.id).get();
             final subs = snapshot.docs.map((doc) => FormSubmission.fromJson(doc.data() as Map<String, dynamic>)).toList();
             if (!user.isAdmin) {
               subs.retainWhere((s) => s.userId == user.uid);
             }
             allFormSubmissions[form.id] = subs;
           } catch(e) {}
        }());
      }
      await Future.wait(futures);
    } catch (e) {
      print('Error fetching all submissions: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchSubmissionsForForm(String formId) async {
    isLoading.value = true;
    try {
      final user = _authController.currentUser.value;
      if (user == null) return;

      // 1. PRIMARY: Fetch from Firestore (extremely reliable, instant, and matches our real-time Firestore write stream!)
      Query query = _firestore.collection('submissions').where('formId', isEqualTo: formId);

      final snapshot = await query.get();
      List<FormSubmission> allSubmissions = snapshot.docs
          .map((doc) => FormSubmission.fromJson(doc.data() as Map<String, dynamic>))
          .toList();

      // 2. OPTIONAL INTEGRATION: Non-blocking fetch & merge from Google Sheets
      final configDoc = await _firestore.collection('storage_configs').doc(user.companyId ?? '').get();
      CompanyStorageConfig? config;
      if (configDoc.exists) {
        config = CompanyStorageConfig.fromJson(configDoc.data()!, user.companyId ?? '');
      }

      final FormModel? form = selectedForm.value;
      if (form != null) {
        String? sheetsUrl;
        if (form.dataStoreConfig.type == DataStoreType.googleSheets && form.dataStoreConfig.endpointUrl != null && form.dataStoreConfig.endpointUrl!.isNotEmpty) {
          sheetsUrl = form.dataStoreConfig.endpointUrl;
        } else if (config != null && config.storageType == StorageType.googleSheets && config.googleAppsScriptUrl != null && config.googleAppsScriptUrl!.isNotEmpty) {
          sheetsUrl = config.googleAppsScriptUrl;
        }

        if (sheetsUrl != null) {
          try {
            final sheetsSubmissions = await _fetchService.fetchFromGoogleSheets(sheetsUrl, formId);
            if (sheetsSubmissions.isNotEmpty) {
              final List<FormSubmission> parsedSheets = [];
              for (var s in sheetsSubmissions) {
                String? rowFormName;
                
                if (s.formName != null && s.formName!.isNotEmpty) {
                  rowFormName = s.formName;
                } else {
                  for (var key in s.answers.keys) {
                    final cleanKey = key.toString().toLowerCase().replaceAll(' ', '').replaceAll('_', '');
                    if (cleanKey == 'formname') {
                      rowFormName = s.answers[key]?.toString();
                      break;
                    }
                  }
                }

                bool isMatch = false;
                if (rowFormName != null && rowFormName.isNotEmpty) {
                  isMatch = rowFormName.trim().toLowerCase() == form.title.trim().toLowerCase();
                } else if (s.formId.isNotEmpty) {
                  isMatch = s.formId == formId;
                } else {
                  isMatch = false;
                }

                if (isMatch) {
                  final cleanAnswers = Map<String, dynamic>.from(s.answers);
                  cleanAnswers.removeWhere((key, value) {
                    final cleanKey = key.toLowerCase().replaceAll(' ', '').replaceAll('_', '');
                    return cleanKey == 'formname' || cleanKey == 'formid' || cleanKey == 'timestamp';
                  });

                  parsedSheets.add(FormSubmission(
                    id: s.id.isEmpty ? const Uuid().v4() : s.id,
                    formId: formId,
                    formName: form.title,
                    userId: s.userId,
                    companyId: s.companyId,
                    answers: cleanAnswers,
                    createdAt: s.createdAt,
                    synced: s.synced,
                  ));
                }
              }

              // Merge cleanly by unique ID
              final Map<String, FormSubmission> merged = {};
              for (var s in allSubmissions) {
                merged[s.id] = s;
              }
              for (var s in parsedSheets) {
                merged[s.id] = s;
              }
              allSubmissions = merged.values.toList();
            }
          } catch (e) {
            print('Non-blocking Google Sheets fetch warning: $e');
            // Do not crash or clear out the Firestore data!
          }
        }
      }

      // Sort by creation date descending
      allSubmissions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Filter by userId if not admin
      if (!user.isAdmin) {
        formSubmissions.value = allSubmissions.where((s) => s.userId == user.uid).toList();
      } else {
        formSubmissions.value = allSubmissions;
      }
      
    } catch (e) {
      print('Error fetching submissions for form: $e');
      formSubmissions.clear();
      AppSnackbar.show('Fetch Error', e.toString(), backgroundColor: Colors.orange.shade100, colorText: Colors.orange.shade900);
    } finally {
      isLoading.value = false;
    }
  }

  void toggleCharts() {
    showCharts.value = !showCharts.value;
  }

  Future<void> updateSubmission(String submissionId, Map<String, dynamic> newAnswers) async {
    try {
      await _firestore.collection('submissions').doc(submissionId).update({
        'answers': newAnswers,
      });

      // Update local formSubmissions list
      final int index = formSubmissions.indexWhere((s) => s.id == submissionId);
      if (index != -1) {
        final current = formSubmissions[index];
        formSubmissions[index] = FormSubmission(
          id: current.id,
          formId: current.formId,
          formName: current.formName,
          userId: current.userId,
          companyId: current.companyId,
          answers: newAnswers,
          createdAt: current.createdAt,
          synced: current.synced,
        );
      }

      // Update allFormSubmissions if it exists there
      for (var formId in allFormSubmissions.keys) {
        final list = allFormSubmissions[formId]!;
        final int allIdx = list.indexWhere((s) => s.id == submissionId);
        if (allIdx != -1) {
          final current = list[allIdx];
          list[allIdx] = FormSubmission(
            id: current.id,
            formId: current.formId,
            formName: current.formName,
            userId: current.userId,
            companyId: current.companyId,
            answers: newAnswers,
            createdAt: current.createdAt,
            synced: current.synced,
          );
        }
      }

      AppSnackbar.show('Success', 'Submission updated successfully');
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to update submission: $e');
    }
  }

  List<ChartData> getChartDataForQuestion(String questionId, QuestionType type, {FormModel? form}) {
    List<FormSubmission> targetSubmissions;
    if (form != null && selectedForm.value == null) {
      targetSubmissions = allFormSubmissions[form.id] ?? [];
    } else {
      targetSubmissions = formSubmissions;
    }

    if (targetSubmissions.isEmpty) return [];

    Map<String, int> counts = {};

    for (var sub in targetSubmissions) {
      var answer = sub.answers[questionId];
      
      // FALLBACK: If not found by ID, try finding by Title (Google Sheets uses Titles as headers)
      if (answer == null && form != null) {
        try {
          final question = form.sections
              .expand((s) => s.questions)
              .firstWhere((q) => q.id == questionId);
          answer = sub.answers[question.title];
        } catch (_) {}
      }

      if (answer != null && answer.toString().isNotEmpty) {
        if (type == QuestionType.multipleChoice) {
          List<dynamic> items = [];
          if (answer is List) {
            items = answer;
          } else if (answer is String && answer.contains(',')) {
            items = answer.split(',').map((e) => e.trim()).toList();
          } else {
             items = [answer.toString()];
          }
          
          for (var item in items) {
            final strItem = item.toString();
            counts[strItem] = (counts[strItem] ?? 0) + 1;
          }
        } else {
          final strAnswer = answer.toString();
          counts[strAnswer] = (counts[strAnswer] ?? 0) + 1;
        }
      }
    }

    return counts.entries.map((e) => ChartData(e.key, e.value.toDouble())).toList();
  }

  void toggleChartType(String questionId) {
    if (chartPreferences[questionId] == 'bar') {
      chartPreferences[questionId] = 'pie';
    } else {
      chartPreferences[questionId] = 'bar';
    }
  }

  String getChartType(String questionId, QuestionType type) {
    if (chartPreferences.containsKey(questionId)) {
      return chartPreferences[questionId]!;
    }
    
    // Defaults
    if (type == QuestionType.multipleChoice || type == QuestionType.dropdown || type == QuestionType.yesNo) {
      return 'pie';
    } else if (type == QuestionType.rating) {
      return 'bar';
    }
    return 'bar';
  }
}
