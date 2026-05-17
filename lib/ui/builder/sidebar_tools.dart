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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 250,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: isDark ? const Color(0xFF0F172A) : Colors.blue.shade50,
            child: Text(
              'Add Elements',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark ? Colors.white : const Color(0xFF1E1B4B),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                _buildToolItem(context, controller, authController, isDark, QuestionType.text, Icons.short_text, 'Short Text'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.longText, Icons.notes, 'Long Text'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.email, Icons.email, 'Email'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.url, Icons.link, 'Website URL'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.number, Icons.numbers, 'Number'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.decimal, Icons.money, 'Decimal'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.price, Icons.attach_money, 'Price / Currency'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.percent, Icons.percent, 'Percent'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                _buildToolItem(context, controller, authController, isDark, QuestionType.multipleChoice, Icons.radio_button_checked, 'Multiple Choice'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.dropdown, Icons.arrow_drop_down_circle, 'Dropdown'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.yesNo, Icons.toggle_on, 'Yes/No Switch'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                _buildToolItem(context, controller, authController, isDark, QuestionType.rating, Icons.star, 'Rating'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.opinionScale, Icons.linear_scale, 'Opinion Scale'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.color, Icons.color_lens, 'Color Picker'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                _buildToolItem(context, controller, authController, isDark, QuestionType.show, Icons.title, 'Section Header (Show)'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                _buildToolItem(context, controller, authController, isDark, QuestionType.fileUpload, Icons.upload_file, 'File Upload'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.dateTime, Icons.calendar_today, 'Date/Time'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.date, Icons.date_range, 'Date Only'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.time, Icons.access_time, 'Time Only'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text('Media', style: TextStyle(color: Colors.amber.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                _buildToolItem(context, controller, authController, isDark, QuestionType.photo, Icons.camera_alt, 'Photo Capture'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.video, Icons.videocam, 'Video Capture'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.audio, Icons.mic, 'Audio Capture'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.location, Icons.location_on, 'Geo Location'),
                Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.volunteer_activism, color: Colors.green, size: 16),
                      const SizedBox(width: 4),
                      Text('NGO & Field Data', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                _buildToolItem(context, controller, authController, isDark, QuestionType.signature, Icons.draw, 'Signature'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.phone, Icons.phone, 'Phone Number'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.address, Icons.home, 'Address Block'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.matrix, Icons.grid_on, 'Matrix / Grid'),
                _buildToolItem(context, controller, authController, isDark, QuestionType.barcode, Icons.qr_code_scanner, 'Barcode/QR'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolItem(BuildContext context, FormBuilderController controller, AuthController authController, bool isDark, QuestionType type, IconData icon, String label) {
    return Obx(() {
      final bool isPremium = authController.isComponentPremium(type);
      final bool hasAccess = authController.canAccessPremium();

      return Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: isPremium
            ? (isDark ? const Color(0xFF2D2000) : Colors.amber.shade50)
            : (isDark ? const Color(0xFF0F172A) : Colors.grey.shade100),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isDark ? const Color(0xFF334155) : Colors.transparent,
            width: 1,
          ),
        ),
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
                Icon(icon, size: 20, color: isPremium ? Colors.amber.shade500 : (isDark ? Colors.indigoAccent : Colors.blue.shade700)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                if (isPremium)
                  Icon(hasAccess ? Icons.workspace_premium : Icons.lock, size: 16, color: hasAccess ? Colors.amber.shade500 : Colors.grey),
              ],
            ),
          ),
        ),
      );
    });
  }
}
