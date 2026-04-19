import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:uuid/uuid.dart';
import '../models/user_models.dart';
import '../firebase_options.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Creates a new End User for a specific company without logging out the current Admin.
  Future<void> inviteCompanyUser({
    required String email,
    required String password,
    required String companyId,
    required String companyName,
  }) async {
    FirebaseApp? userApp;
    try {
      // Create a secondary app to avoid logging out the admin
      userApp = await Firebase.initializeApp(
        name: 'UserMakerApp_${const Uuid().v4()}', // Unique name
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final userAuth = FirebaseAuth.instanceFor(app: userApp);

      // Create the user in Auth
      final UserCredential credential = await userAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw Exception("Failed to create user in Firebase Auth.");
      }

      final String uid = credential.user!.uid;

      // Assign the user role and company details in Firestore
      final appUser = AppUser(
        uid: uid,
        email: email,
        role: UserRole.endUser,
        companyId: companyId,
        companyName: companyName,
      );

      final currentAppFirestore = FirebaseFirestore.instanceFor(app: userApp);
      await currentAppFirestore.collection('users').doc(uid).set(appUser.toJson());

    } catch (e) {
      rethrow;
    } finally {
      // Prevent memory leaks and conflicts by deleting the temporary app
      if (userApp != null) {
        await userApp.delete();
      }
    }
  }

  /// Stream to listen to all end users for a specific company
  Stream<List<AppUser>> getCompanyUsersStream(String companyId) {
    return _firestore
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .where('role', isEqualTo: 'endUser')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => AppUser.fromJson(doc.data(), doc.id)).toList();
    });
  }
}
