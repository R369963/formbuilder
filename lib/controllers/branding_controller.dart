import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/branding_model.dart';
import 'auth_controller.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class BrandingController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Rx<CompanyBranding?> currentBranding = Rx<CompanyBranding?>(null);

  @override
  void onInit() {
    super.onInit();
    // Listen to Auth Controller changes
    ever(Get.find<AuthController>().currentUser, (_) {
      _loadBranding();
    });
    // Initial load
    _loadBranding();
  }

  void _loadBranding() {
    final auth = Get.find<AuthController>();
    if (!auth.isLoggedIn() || auth.currentUser.value?.companyId == null) {
      currentBranding.value = null;
      return;
    }

    final companyId = auth.currentUser.value!.companyId!;
    
    // Subscribe to branding changes
    _firestore
        .collection('company_branding')
        .doc(companyId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        currentBranding.value = CompanyBranding.fromJson(doc.data()!, companyId);
      } else {
        currentBranding.value = null; // No custom branding set yet
      }
    }, onError: (e) {
      AppSnackbar.show('Error Loading Branding', e.toString());
    });
  }

  // Helper method to get the active theme color
  Color get themeColor {
    final hex = currentBranding.value?.themeColorHex;
    if (hex != null && hex.length >= 6) {
      try {
        final hexString = hex.replaceAll('#', '');
        return Color(int.parse('FF$hexString', radix: 16));
      } catch (e) {
        // Fallback to default
      }
    }
    return Colors.blue.shade600; // Default brand color
  }

  // Helper method to get the active background shade
  Color get themeColorLight {
    final hex = currentBranding.value?.themeColorHex;
    if (hex != null && hex.length >= 6) {
      try {
        final hexString = hex.replaceAll('#', '');
        return Color(int.parse('1A$hexString', radix: 16)); // 10% opacity
      } catch (e) {
        // Fallback to default
      }
    }
    return Colors.blue.shade50;
  }

  Future<void> saveBranding(CompanyBranding branding) async {
    try {
      await _firestore
          .collection('company_branding')
          .doc(branding.companyId)
          .set(branding.toJson());
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to save branding settings: $e');
    }
  }
}
