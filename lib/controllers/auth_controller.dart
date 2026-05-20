import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_models.dart';
import '../models/form_models.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AuthController extends GetxController {
  final Rx<AppUser?> currentUser = Rx<AppUser?>(null);
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // This will eventually be fetched from a Firestore global config document
  final RxList<QuestionType> premiumComponents = <QuestionType>[
    QuestionType.signature,
    QuestionType.matrix,
    QuestionType.barcode,
  ].obs;

  Future<AuthController> init() async {
    await _loadUserFromCache();
    
    // Listen to Firebase Auth state changes
    _auth.authStateChanges().listen((User? firebaseUser) async {
      // Small delay just to handle GetX routing smoothly during auto logins
      await Future.delayed(const Duration(milliseconds: 100));
      // Only react if we aren't currently logged in via the static admin
      if (currentUser.value != null && currentUser.value!.uid == 'static_admin') return;

      if (firebaseUser == null) {
        if (currentUser.value?.uid != 'static_admin') {
          currentUser.value = null;
          _clearUserCache();
        }
      } else {
        await _fetchAppUser(firebaseUser.uid, firebaseUser.email!);
      }
    });
    
    return this;
  }

  Future<void> _loadUserFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('cached_user');
      if (userData != null) {
        final jsonMap = jsonDecode(userData);
        currentUser.value = AppUser.fromJson(jsonMap, jsonMap['uid'] ?? '');
      }
    } catch (e) {
      print('Error loading cached user: $e');
    }
  }

  Future<void> _saveUserToCache(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonMap = user.toJson();
      jsonMap['uid'] = user.uid; // Ensure UID is saved
      await prefs.setString('cached_user', jsonEncode(jsonMap));
    } catch (e) {
      print('Error saving user cache: $e');
    }
  }

  Future<void> _clearUserCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cached_user');
    } catch (e) {
      print('Error clearing user cache: $e');
    }
  }

  Future<void> _fetchAppUser(String uid, String email) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        currentUser.value = AppUser.fromJson(doc.data() as Map<String, dynamic>, uid);
      } else {
        // Fallback for missing user records. If user exists in Auth but not Firestore
        // we assume a default state, or in some systems, create the record.
        // For SuperAdmins without a record, we could hardcode checking if email == superadmin@...
        if (email.contains('superadmin')) {
          currentUser.value = AppUser(uid: uid, email: email, role: UserRole.superAdmin);
        } else {
           currentUser.value = AppUser(uid: uid, email: email, role: UserRole.endUser);
        }
      }
      if (currentUser.value != null) {
        await _saveUserToCache(currentUser.value!);
      }
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to fetch user profile.');
    }
  }

  bool isLoggedIn() => currentUser.value != null;

  bool isComponentPremium(QuestionType type) {
    return premiumComponents.contains(type);
  }

  bool canAccessPremium() {
    // Both Admins and Super Admins might have access based on subscription in a real app
    // For now, let's say only Super Admins or active Admins can
    if (!isLoggedIn()) return false;
    return currentUser.value!.isAdmin; 
  }

  Future<void> login(String email, String password) async {
    if (email == 'formstach' && password == 'formstach') {
      final adminUser = AppUser(uid: 'static_admin', email: 'formstach', role: UserRole.superAdmin);
      currentUser.value = adminUser;
      await _saveUserToCache(adminUser);
      return;
    }

    try {
      currentUser.value = null;
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      // Fetch user explicitly before returning so UI evaluates isLoggedIn() correctly
      if (credential.user != null) {
        await _fetchAppUser(credential.user!.uid, credential.user!.email!);
      }
    } on FirebaseAuthException catch (e) {
      AppSnackbar.show('Login Failed', e.message ?? 'Unknown error occurred', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      AppSnackbar.show('Error', e.toString(), snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> logout() async {
    currentUser.value = null;
    await _clearUserCache();
    await _auth.signOut();
  }

  // Super Admin: Toggle a component as premium or basic
  void togglePremiumStatus(QuestionType type) {
    if (!isLoggedIn() || !currentUser.value!.isSuperAdmin) return;

    if (premiumComponents.contains(type)) {
      premiumComponents.remove(type);
    } else {
      premiumComponents.add(type);
    }

    // In future: push update to Firestore
  }
}
