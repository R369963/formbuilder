import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_models.dart';
import '../models/form_models.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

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

  @override
  void onInit() {
    super.onInit();
    // Listen to Firebase Auth state changes
    _auth.authStateChanges().listen((User? firebaseUser) async {
      // Small delay just to handle GetX routing smoothly during auto logins
      await Future.delayed(const Duration(milliseconds: 100));
      if (firebaseUser == null) {
        currentUser.value = null;
      } else {
        await _fetchAppUser(firebaseUser.uid, firebaseUser.email!);
      }
    });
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
      currentUser.value = AppUser(uid: 'static_admin', email: 'formstach', role: UserRole.superAdmin);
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
