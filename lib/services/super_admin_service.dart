import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:uuid/uuid.dart';
import '../models/user_models.dart';
import '../firebase_options.dart';

class SuperAdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ///  create a new Company Admin without logging out the current Super Admin.
  /// It achieves this by creating a secondary Firebase App instance just for the creation flow.

  Future<void> createCompanyAdmin({
    required String companyName,
    required String email,
    required String password,
  }) async {
    FirebaseApp? adminApp;
    try {
      // Create a secondary app using the primary app's options
      adminApp = await Firebase.initializeApp(
        name: 'AdminMakerApp_${const Uuid().v4()}', // Unique name
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final adminAuth = FirebaseAuth.instanceFor(app: adminApp);

      // Create the user in Auth
      final UserCredential credential = await adminAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw Exception("Failed to create user in Firebase Auth.");
      }

      final String uid = credential.user!.uid;
      final String companyId = 'company_${const Uuid().v4().substring(0, 8)}';

      // Assign the user role and company details in Firestore
      final appUser = AppUser(
        uid: uid,
        email: email,
        role: UserRole.admin,
        companyId: companyId,
        companyName: companyName,
      );

      final currentAppFirestore = FirebaseFirestore.instanceFor(app: adminApp);
      await currentAppFirestore.collection('users').doc(uid).set(appUser.toJson());

    } catch (e) {
      rethrow;
    } finally {
      // Prevent memory leaks and conflicts by deleting the temporary app
      if (adminApp != null) {
        await adminApp.delete();
      }
    }
  }

  /// Stream to listen to all company admins for the dashboard
  Stream<List<AppUser>> getCompanyAdminsStream() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => AppUser.fromJson(doc.data(), doc.id)).toList();
    });
  }
}
