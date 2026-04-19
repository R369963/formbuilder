import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
 
import '../models/submission_model.dart';
import '../services/offline_sync_service.dart';

class SubmissionController extends GetxController {
  final OfflineSyncService _syncService = Get.find<OfflineSyncService>();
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

  Future<void> submitForm(FormSubmission submission) async {
    if (isOnline.value) {
      try {
        await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
        submission.synced = true;
        Get.snackbar('Success', 'Form submitted successfully!', snackPosition: SnackPosition.BOTTOM);
      } catch (e) {
        submission.synced = false;
        await _syncService.saveSubmission(submission);
        _loadPendingSubmissions();
        Get.snackbar('Saved Offline', 'Failed to submit, saved locally.', snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      submission.synced = false;
      await _syncService.saveSubmission(submission);
      _loadPendingSubmissions();
      Get.snackbar('Offline', 'Saved locally. Will sync when online.', snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> syncNow() async {
    if (pendingSubmissions.isEmpty) return;

    for (var submission in pendingSubmissions.toList()) {
      try {
        await _firestore.collection('submissions').doc(submission.id).set(submission.toJson());
        await _syncService.markSubmissionAsSynced(submission.id);
      } catch (e) {
        print("Failed to sync submission ${submission.id}: $e");
      }
    }
    
    _loadPendingSubmissions();
    if (pendingSubmissions.isEmpty && isOnline.value) {
       // Optional: Get.snackbar('Synced', 'All offline data has been synced.');
    }
  }

  @override
  void onClose() {
    _connectivitySubscription.cancel();
    super.onClose();
  }
}
