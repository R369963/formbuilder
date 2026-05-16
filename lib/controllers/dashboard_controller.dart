import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/form_models.dart';
import 'auth_controller.dart';
import 'package:uuid/uuid.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class DashboardController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxList<FormModel> _masterForms = <FormModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    
    // Listen for auth changes to load the correct forms
    ever(Get.find<AuthController>().currentUser, (_) {
      _loadFormsForCurrentCompany();
    });
    
    // Initial load if already logged in
    _loadFormsForCurrentCompany();
  }
  
  void _loadFormsForCurrentCompany() {
    final AuthController auth = Get.find<AuthController>();
    if (!auth.isLoggedIn() || auth.currentUser.value?.companyId == null) {
      _masterForms.clear();
      return;
    }
    
    final companyId = auth.currentUser.value!.companyId!;
    
    // Subscribe to Firestore changes
    _firestore
      .collection('forms')
      .where('companyId', isEqualTo: companyId)
      .snapshots()
      .listen((snapshot) {
        final List<FormModel> loadedForms = snapshot.docs.map((doc) {
          var data = doc.data();
          if (data['id'] == null) {
             data['id'] = doc.id;
          }
          return FormModel.fromJson(data);
        }).toList();
        
        _masterForms.value = loadedForms;
      }, onError: (e) {
        AppSnackbar.show('Error Loading Forms', e.toString());
      });
  }

  // Getter dynamically returns the currently loaded synced list 
  List<FormModel> get forms {
    return _masterForms;
  }

  // To allow GetX workers
  RxList<FormModel> get formsRx => _masterForms;

  FormModel createNewForm() {
    final AuthController auth = Get.find<AuthController>();
    final newForm = FormModel(
      title: 'Untitled Form ${_masterForms.length + 1}',
      description: '',
      companyId: auth.currentUser.value?.companyId,
    );
    
    // Push the newly created form to Firestore with its UUID as the document ID
    _firestore.collection('forms').doc(newForm.id).set(newForm.toJson());
    
    return newForm;
  }

  FormModel createFormFromTemplate(FormModel template) {
    final AuthController auth = Get.find<AuthController>();
    final newForm = template.copyWith(
      id: const Uuid().v4(), // Assign a fresh ID
      companyId: auth.currentUser.value?.companyId,
    );
    
    _firestore.collection('forms').doc(newForm.id).set(newForm.toJson());
    
    return newForm;
  }

  Future<void> saveForm(FormModel updatedForm) async {
    try {
      await _firestore.collection('forms').doc(updatedForm.id).set(updatedForm.toJson());
      // The Firestore snapshot stream will automatically update _masterForms and the UI
    } catch(e) {
      AppSnackbar.show('Error Saving Form', e.toString());
    }
  }

  Future<void> deleteForm(String id) async {
    try {
      await _firestore.collection('forms').doc(id).delete();
    } catch(e) {
      AppSnackbar.show('Error Deleting Form', e.toString());
    }
  }
}
