import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/form_builder_controller.dart';
import '../../models/form_models.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class SidebarTools extends StatelessWidget {
  const SidebarTools({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();
    final AuthController authController = Get.find<AuthController>();

    return Container(
      width: 250,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: const Text('Add Elements', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                _buildToolItem(context, controller, authController, QuestionType.text, Icons.short_text, 'Short Text'),
                _buildToolItem(context, controller, authController, QuestionType.longText, Icons.notes, 'Long Text'),
                _buildToolItem(context, controller, authController, QuestionType.email, Icons.email, 'Email'),
                _buildToolItem(context, controller, authController, QuestionType.url, Icons.link, 'Website URL'),
                _buildToolItem(context, controller, authController, QuestionType.number, Icons.numbers, 'Number'),
                _buildToolItem(context, controller, authController, QuestionType.decimal, Icons.money, 'Decimal'),
                _buildToolItem(context, controller, authController, QuestionType.price, Icons.attach_money, 'Price / Currency'),
                _buildToolItem(context, controller, authController, QuestionType.percent, Icons.percent, 'Percent'),
                const Divider(),
                _buildToolItem(context, controller, authController, QuestionType.multipleChoice, Icons.radio_button_checked, 'Multiple Choice'),
                _buildToolItem(context, controller, authController, QuestionType.dropdown, Icons.arrow_drop_down_circle, 'Dropdown'),
                _buildToolItem(context, controller, authController, QuestionType.yesNo, Icons.toggle_on, 'Yes/No Switch'),
                const Divider(),
                _buildToolItem(context, controller, authController, QuestionType.rating, Icons.star, 'Rating'),
                _buildToolItem(context, controller, authController, QuestionType.opinionScale, Icons.linear_scale, 'Opinion Scale'),
                _buildToolItem(context, controller, authController, QuestionType.color, Icons.color_lens, 'Color Picker'),
                const Divider(),
                _buildToolItem(context, controller, authController, QuestionType.show, Icons.title, 'Section Header (Show)'),
                const Divider(),
                _buildToolItem(context, controller, authController, QuestionType.fileUpload, Icons.upload_file, 'File Upload'),
                _buildToolItem(context, controller, authController, QuestionType.dateTime, Icons.calendar_today, 'Date/Time'),
                _buildToolItem(context, controller, authController, QuestionType.date, Icons.date_range, 'Date Only'),
                _buildToolItem(context, controller, authController, QuestionType.time, Icons.access_time, 'Time Only'),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text('Media', style: TextStyle(color: Colors.amber.shade800, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                _buildToolItem(context, controller, authController, QuestionType.photo, Icons.camera_alt, 'Photo Capture'),
                _buildToolItem(context, controller, authController, QuestionType.video, Icons.videocam, 'Video Capture'),
                _buildToolItem(context, controller, authController, QuestionType.audio, Icons.mic, 'Audio Capture'),
                _buildToolItem(context, controller, authController, QuestionType.location, Icons.location_on, 'Geo Location'),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.volunteer_activism, color: Colors.green, size: 16),
                      const SizedBox(width: 4),
                      Text('NGO & Field Data', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                _buildToolItem(context, controller, authController, QuestionType.signature, Icons.draw, 'Signature'),
                _buildToolItem(context, controller, authController, QuestionType.phone, Icons.phone, 'Phone Number'),
                _buildToolItem(context, controller, authController, QuestionType.address, Icons.home, 'Address Block'),
                _buildToolItem(context, controller, authController, QuestionType.matrix, Icons.grid_on, 'Matrix / Grid'),
                _buildToolItem(context, controller, authController, QuestionType.barcode, Icons.qr_code_scanner, 'Barcode/QR'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolItem(BuildContext context, FormBuilderController controller, AuthController authController, QuestionType type, IconData icon, String label) {
    return Obx(() {
      final bool isPremium = authController.isComponentPremium(type);
      final bool hasAccess = authController.canAccessPremium();

      return Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: isPremium ? Colors.amber.shade50 : Colors.grey.shade100,
        child: InkWell(
          onTap: () {
            if (isPremium && !hasAccess) {
              AppSnackbar.show('Upgrade Required', 'You need a premium subscription to use the $label component.',
                backgroundColor: Colors.amber, colorText: Colors.black, snackPosition: SnackPosition.BOTTOM);
            } else {
              controller.addQuestion(type);
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: isPremium ? Colors.amber.shade700 : Colors.blue.shade700),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
                if (isPremium)
                  Icon(hasAccess ? Icons.workspace_premium : Icons.lock, size: 16, color: hasAccess ? Colors.amber.shade700 : Colors.grey),
              ],
            ),
          ),
        ),
      );
    });
  }
}
