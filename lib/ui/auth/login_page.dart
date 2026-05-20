import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../dashboard/dashboard_page.dart';
import '../super_admin/super_admin_dashboard.dart';
import '../mobile/mobile_dashboard.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController(text: 'admin@company.com');
  final _passwordController = TextEditingController(text: 'admin123');
  final AuthController _authController = Get.put(AuthController());
  
  bool _obscurePassword = true;
  bool _isLoading = false;

  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      AppSnackbar.show('Error', 'Please fill all fields');
      return;
    }

    setState(() => _isLoading = true);
    
    await _authController.login(email, password);
    final user = _authController.currentUser.value;
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
    
    if (user != null) {
      await _requestPermissions();
      
      if (user.isSuperAdmin) {
        Get.offAll(() => const SuperAdminDashboard());
      } else if (user.isAdmin) {
        // Company Admin → see the form builder & admin dashboard
        Get.offAll(() => const DashboardPage());
      } else {
        // End User → see the mobile form filler dashboard
        Get.offAll(() => const MobileDashboardPage());
      }
    }
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) return; // Permissions handled natively by browser APIs on web
    
    try {
      // Request all required permissions
      await [
        Permission.camera,
        Permission.microphone,
        Permission.location,
        Permission.storage, // Handles older Android
        Permission.photos,  // Handles Android 13+ READ_MEDIA_IMAGES
        Permission.videos,  // Handles Android 13+ READ_MEDIA_VIDEO
        Permission.audio,   // Handles Android 13+ READ_MEDIA_AUDIO
      ].request();
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient Animation Canvas
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors:
                    isDark
                        ? [
                          const Color(0xFF0F172A),
                          const Color(0xFF1E1B4B),
                          const Color(0xFF311042),
                        ]
                        : [
                          Colors.indigo.shade50,
                          Colors.blue.shade50,
                          Colors.pink.shade50,
                        ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Theme toggler button
          Positioned(
            top: 24,
            right: 24,
            child: IconButton(
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 28,
              ),
              color: isDark ? Colors.yellow.shade400 : Colors.indigo.shade900,
              onPressed: () {
                Get.changeThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
              },
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    width: 440,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 48,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? const Color(0xFF1E293B).withOpacity(0.7)
                              : Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color:
                            isDark
                                ? const Color(0xFF334155).withOpacity(0.5)
                                : Colors.indigo.shade50.withOpacity(0.5),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              isDark
                                  ? Colors.black.withOpacity(0.25)
                                  : Colors.indigo.shade900.withOpacity(0.04),
                          blurRadius: 32,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color:
                                isDark
                                    ? const Color(0xFF312E81)
                                    : const Color(0xFFE0E7FF),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.blur_on_rounded,
                            size: 48,
                            color:
                                isDark
                                    ? Colors.indigoAccent
                                    : Colors.indigo.shade600,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'login_title'.tr,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color:
                                isDark ? Colors.white : const Color(0xFF1E1B4B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome to Advanced Form Builder',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                isDark
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 40),
                        TextField(
                          controller: _emailController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            labelText: 'email'.tr,
                            labelStyle: TextStyle(
                              color:
                                  isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600,
                            ),
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color:
                                  isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade500,
                            ),
                            filled: true,
                            fillColor:
                                isDark
                                    ? const Color(0xFF0F172A).withOpacity(0.5)
                                    : Colors.grey.shade50,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? const Color(0xFF475569)
                                        : Colors.grey.shade300,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? const Color(0xFF334155)
                                        : Colors.grey.shade200,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? Colors.indigoAccent
                                        : Colors.indigo,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            labelText: 'password'.tr,
                            labelStyle: TextStyle(
                              color:
                                  isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600,
                            ),
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              color:
                                  isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade500,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            filled: true,
                            fillColor:
                                isDark
                                    ? const Color(0xFF0F172A).withOpacity(0.5)
                                    : Colors.grey.shade50,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? const Color(0xFF475569)
                                        : Colors.grey.shade300,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? const Color(0xFF334155)
                                        : Colors.grey.shade200,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color:
                                    isDark
                                        ? Colors.indigoAccent
                                        : Colors.indigo,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 58),
                            backgroundColor: Colors.indigo.shade600,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading 
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Text(
                                'sign_in'.tr,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
