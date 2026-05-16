import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/submission_model.dart';
import '../models/form_models.dart';
import '../controllers/auth_controller.dart';

class ChartData {
  final String label;
  final double value;
  ChartData(this.label, this.value);
}

class DataDashboardController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthController _authController = Get.find<AuthController>();

  final RxList<FormModel> availableForms = <FormModel>[].obs;
  final Rx<FormModel?> selectedForm = Rx<FormModel?>(null);
  final RxList<FormSubmission> formSubmissions = <FormSubmission>[].obs;

  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _fetchAvailableForms();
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

      if (availableForms.isNotEmpty) {
        selectForm(availableForms.first);
      }
    } catch (e) {
      print('Error fetching forms for dashboard: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> selectForm(FormModel form) async {
    selectedForm.value = form;
    await _fetchSubmissionsForForm(form.id);
  }

  Future<void> _fetchSubmissionsForForm(String formId) async {
    isLoading.value = true;
    try {
      final user = _authController.currentUser.value;
      if (user == null) return;

      Query query = _firestore.collection('submissions').where('formId', isEqualTo: formId);

      if (!user.isAdmin) {
        query = query.where('userId', isEqualTo: user.uid);
      } else {
        query = query.where('companyId', isEqualTo: user.companyId);
      }

      final snapshot = await query.orderBy('createdAt', descending: true).get();
      formSubmissions.value = snapshot.docs
          .map((doc) => FormSubmission.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error fetching submissions for form: $e');
    } finally {
      isLoading.value = false;
    }
  }

  List<ChartData> getChartDataForQuestion(String questionId, QuestionType type) {
    if (formSubmissions.isEmpty) return [];

    Map<String, int> counts = {};

    for (var sub in formSubmissions) {
      final answer = sub.answers[questionId];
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
}
