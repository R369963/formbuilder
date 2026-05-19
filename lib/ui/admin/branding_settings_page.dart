import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/branding_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/branding_model.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class BrandingSettingsPage extends StatefulWidget {
  const BrandingSettingsPage({super.key});

  @override
  State<BrandingSettingsPage> createState() => _BrandingSettingsPageState();
}

class _BrandingSettingsPageState extends State<BrandingSettingsPage> {
  final BrandingController _brandingController = Get.find<BrandingController>();
  final AuthController _authController = Get.find<AuthController>();

  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _logoUrlController = TextEditingController();

  String _selectedThemeColor = '#1E88E5'; // Default Blue

  final List<Map<String, String>> _colorOptions = [
    {'name': 'Classic Blue', 'hex': '#1E88E5'},
    {'name': 'Deep Purple', 'hex': '#8E24AA'},
    {'name': 'Emerald Green', 'hex': '#43A047'},
    {'name': 'Sunset Orange', 'hex': '#F4511E'},
    {'name': 'Midnight Dark', 'hex': '#212121'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentSettings();
  }

  void _loadCurrentSettings() {
    final current = _brandingController.currentBranding.value;
    if (current != null) {
      _companyNameController.text = current.companyName ?? '';
      _logoUrlController.text = current.logoUrl ?? '';
      if (current.themeColorHex != null && current.themeColorHex!.isNotEmpty) {
        _selectedThemeColor = current.themeColorHex!;
      }
    }
  }

  Future<void> _saveSettings() async {
    final companyId = _authController.currentUser.value?.companyId;
    if (companyId == null) {
      AppSnackbar.show('Error', 'Company ID missing');
      return;
    }

    final branding = CompanyBranding(
      companyId: companyId,
      companyName: _companyNameController.text.trim(),
      logoUrl: _logoUrlController.text.trim(),
      themeColorHex: _selectedThemeColor,
    );

    await _brandingController.saveBranding(branding);
    AppSnackbar.show('Success', 'Branding settings updated successfully');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
      appBar: AppBar(
        title: Text('Company Branding', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.blue.shade900)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.blue.shade900,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: isDark ? Border.all(color: const Color(0xFF334155)) : null,
                boxShadow: isDark ? null : [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isDark ? Colors.blue.shade900.withOpacity(0.3) : Colors.blue.shade50, borderRadius: BorderRadius.circular(14)),
                        child: Icon(Icons.palette, color: isDark ? Colors.blue.shade400 : Colors.blue.shade700, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('White-label Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(height: 4),
                            Text('Customize what your end-users see.', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text('Company Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _companyNameController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'e.g. Acme Corp',
                      hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Logo URL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _logoUrlController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'https://example.com/logo.png',
                      hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Provide a public image URL to display as your app icon.', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 13)),
                  
                  const SizedBox(height: 32),
                  Text('Theme Color', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: _colorOptions.map((colorOption) {
                      final hexString = colorOption['hex']!.replaceAll('#', '');
                      final color = Color(int.parse('FF$hexString', radix: 16));
                      final isSelected = _selectedThemeColor == colorOption['hex'];
                      
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedThemeColor = colorOption['hex']!;
                          });
                        },
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected ? Border.all(color: Colors.blue.shade900, width: 4) : null,
                            boxShadow: [
                              BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4)),
                            ]
                          ),
                          child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 30) : null,
                        ),
                      );
                    }).toList(),
                  ),
                  
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _saveSettings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Save Branding', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
