import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
 
import '../models/submission_model.dart';
import '../models/storage_config_model.dart';
import '../models/form_models.dart';
import '../services/offline_sync_service.dart';
import '../services/storage_integration_service.dart';
import '../controllers/auth_controller.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class SubmissionController extends GetxController {
  final OfflineSyncService _syncService = Get.find<OfflineSyncService>();
  final StorageIntegrationService _integrationService = StorageIntegrationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  final RxBool isOnline = true.obs;
  final RxList<FormSubmission> pendingSubmissions = <FormSubmission>[].obs;
  
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void onInit() {
    super.onInit();
    _loadPendingSubmissions();
    _checkInitialConnectivity();
    
    // Listen for connection changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      final hasConnection = !results.contains(ConnectivityResult.none);
      isOnline.value = hasConnection;
      if (hasConnection) {
        syncNow();
      }
    });
  }

  void _loadPendingSubmissions() {
    pendingSubmissions.value = _syncService.getUnsyncedSubmissions();
  }

  Future<void> _checkInitialConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    isOnline.value = !results.contains(ConnectivityResult.none);
    if (isOnline.value) {
      syncNow();
    }
  }

  Future<CompanyStorageConfig?> _fetchStorageConfig(String companyId) async {
    try {
      final doc = await _firestore.collection('storage_configs').doc(companyId).get();
      if (doc.exists) {
        return CompanyStorageConfig.fromJson(doc.data()!, companyId);
      }
    } catch (e) {
      print('Error fetching storage config: $e');
    }
    return null;
  }

  Future<FormModel?> _getFormModel(String formId) async {
    try {
      final doc = await _firestore.collection('forms').doc(formId).get();
      if (doc.exists) {
        final data = doc.data()!;
        if (data['id'] == null) data['id'] = doc.id;
        return FormModel.fromJson(data);
      }
    } catch (e) {
      print('Error fetching form: $e');
    }
    return null;
  }

  Future<void> submitForm(FormSubmission submission, {FormModel? manualFormModel}) async {
    if (isOnline.value) {
      try {
        final AuthController authController = Get.find<AuthController>();
        final String? companyId = authController.currentUser.value?.companyId;
        
        CompanyStorageConfig? config;
        if (companyId != null) {
          config = await _fetchStorageConfig(companyId);
        }

        final formModel = manualFormModel ?? await _getFormModel(submission.formId);
        final bool isPremium = authController.currentUser.value?.isPremium ?? false;

        // PRIORITIZE: Form-specific config
        if (formModel != null && formModel.dataStoreConfig.type != DataStoreType.firebase) {
          await _integrationService.submitData(submission, config ?? CompanyStorageConfig(companyId: companyId ?? ''), formModel: formModel, formConfig: formModel.dataStoreConfig);
          
          // Still save to Firebase if premium for cumulative analytics
          if (isPremium) {
            await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
          }
        } 
        // FALLBACK: Company-wide config (only if configured correctly)
        else if (config != null && config.storageType != StorageType.defaultFirebase) {
          bool isConfigValid = true;
          if (config.storageType == StorageType.googleSheets && (config.googleAppsScriptUrl == null || config.googleAppsScriptUrl!.isEmpty)) {
            isConfigValid = false;
          }
          // Note: Add similar checks for Supabase/CustomFirebase if necessary

          if (isConfigValid) {
            await _integrationService.submitData(submission, config, formModel: formModel);
            if (isPremium) {
              await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
            }
          } else {
            // Config exists but is invalid/incomplete, fallback to default Firebase
            await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
          }
        } 
        // DEFAULT: Only Firebase
        else {
          await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
        }

        submission.synced = true;
        await _syncService.addToHistory(submission);
        
        String destination = "Database";
        if (formModel != null && formModel.dataStoreConfig.type == DataStoreType.googleSheets) {
          destination = "Google Sheets";
        } else if (config != null && config.storageType == StorageType.googleSheets && (config.googleAppsScriptUrl != null && config.googleAppsScriptUrl!.isNotEmpty)) {
          destination = "Google Sheets";
        }
        
        AppSnackbar.show('Success', 'Form submitted successfully to $destination!', snackPosition: SnackPosition.BOTTOM);
      } catch (e) {
        submission.synced = false;
        await _syncService.saveSubmission(submission);
        await _syncService.addToHistory(submission);
        _loadPendingSubmissions();
        AppSnackbar.show('Saved Offline', 'Failed to submit, saved locally.', snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      submission.synced = false;
      await _syncService.saveSubmission(submission);
      await _syncService.addToHistory(submission);
      _loadPendingSubmissions();
      AppSnackbar.show('Offline', 'Saved locally. Will sync when online.', snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<List<FormSubmission>> getSubmissionsForForm(String formId) async {
    try {
      final snapshot = await _firestore
          .collection('submissions')
          .where('formId', isEqualTo: formId)
          .orderBy('submittedAt', descending: true)
          .get();
          
      return snapshot.docs.map((doc) => FormSubmission.fromJson(doc.data())).toList();
    } catch (e) {
      print('Error fetching submissions: $e');
      return [];
    }
  }

  Future<void> syncNow() async {
    if (pendingSubmissions.isEmpty) return;

    final AuthController authController = Get.find<AuthController>();
    final String? companyId = authController.currentUser.value?.companyId;
    
    CompanyStorageConfig? config;
    if (companyId != null) {
      config = await _fetchStorageConfig(companyId);
    }

    int successCount = 0;
    int failCount = 0;
    String lastError = "";

    for (var submission in pendingSubmissions.toList()) {
      try {
        final formModel = await _getFormModel(submission.formId);
        final isPremium = authController.currentUser.value?.isPremium ?? false;

        // PRIORITIZE: Form-specific config
        if (formModel != null && formModel.dataStoreConfig.type != DataStoreType.firebase) {
          await _integrationService.submitData(submission, config ?? CompanyStorageConfig(companyId: companyId ?? ''), formModel: formModel, formConfig: formModel.dataStoreConfig);
          
          if (isPremium) {
            await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
          }
        } 
        // FALLBACK: Company-wide config (only if configured correctly)
        else if (config != null && config.storageType != StorageType.defaultFirebase) {
          bool isConfigValid = true;
          if (config.storageType == StorageType.googleSheets && (config.googleAppsScriptUrl == null || config.googleAppsScriptUrl!.isEmpty)) {
            isConfigValid = false;
          }

          if (isConfigValid) {
            await _integrationService.submitData(submission, config, formModel: formModel);
            if (isPremium) {
              await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
            }
          } else {
            // Config exists but is invalid/incomplete, fallback to default Firebase
            await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
          }
        } 
        // DEFAULT: Only Firebase
        else {
          await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
        }
        
        await _syncService.markSubmissionAsSynced(submission.id);
        await _syncService.updateHistorySyncStatus(submission.id, true);
        successCount++;
      } catch (e) {
        print("Failed to sync submission ${submission.id}: $e");
        failCount++;
        lastError = e.toString();
      }
    }
    
    _loadPendingSubmissions();
    if (successCount > 0) {
       AppSnackbar.show('Synced', '$successCount submission(s) synced successfully.', snackPosition: SnackPosition.BOTTOM);
    }
    if (failCount > 0) {
       AppSnackbar.show('Sync Failed', '$failCount failed. Error: $lastError', snackPosition: SnackPosition.BOTTOM, backgroundColor: const Color(0xFFF44336), colorText: const Color(0xFFFFFFFF));
    } else if (pendingSubmissions.isEmpty && isOnline.value) {
       // Optional fallback if needed
    }
  }

  @override
  void onClose() {
    _connectivitySubscription.cancel();
    super.onClose();
  }
}
