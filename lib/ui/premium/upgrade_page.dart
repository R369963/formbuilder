import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../models/user_models.dart';
import '../../controllers/auth_controller.dart';
import '../dashboard/data_dashboard_page.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class UpgradePage extends StatefulWidget {
  const UpgradePage({Key? key}) : super(key: key);

  @override
  State<UpgradePage> createState() => _UpgradePageState();
}

class _UpgradePageState extends State<UpgradePage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isProcessing = false;
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // Initialize Razorpay
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear(); // Removes all listeners
    _animationController.dispose();
    super.dispose();
  }

  void _startPayment() {
    setState(() => _isProcessing = true);
    
    final authController = Get.find<AuthController>();
    final user = authController.currentUser.value;

    var options = {
      'key': 'rzp_test_1DP5mmOlF5G5ag', // Replace with your actual live/test key
      'amount': 99900, // Amount in paise (999 INR)
      'name': 'Premium Dashboard',
      'description': 'Unlock Advanced Data Analytics and Firebase Storage',
      'prefill': {
        'contact': '',
        'email': user?.email ?? '',
      },
      'theme': {
        'color': '#3B82F6', // Blue theme matching our UI
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error starting Razorpay: $e');
      setState(() => _isProcessing = false);
      AppSnackbar.show('Payment Error', 'Failed to initialize payment gateway.');
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    // Payment is successful! Enable the premium flag.
    try {
      final authController = Get.find<AuthController>();
      final user = authController.currentUser.value;
      if (user != null) {
        // Update Firestore
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'isPremium': true,
        });

        // Update local state
        final updatedUser = authController.currentUser.value!.copyWith(isPremium: true);
        authController.currentUser.value = updatedUser;
        
        Get.back(); // Close upgrade page
        Get.to(() => const DataDashboardPage()); // Go to dashboard
        
        Get.snackbar(
          'Premium Unlocked!', 
          'Welcome to the Data Dashboard. Payment ID: ${response.paymentId}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade800,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
        );
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to update user profile after payment. $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (mounted) setState(() => _isProcessing = false);
    AppSnackbar.show(
      'Payment Failed', 
      'Reason: ${response.message}',
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (mounted) setState(() => _isProcessing = false);
    AppSnackbar.show(
      'External Wallet Selected', 
      'Please complete the payment via ${response.walletName}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background gradients
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.purple.shade900.withOpacity(0.5),
                boxShadow: [BoxShadow(color: Colors.purple.shade900, blurRadius: 100, spreadRadius: 100)],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.shade900.withOpacity(0.4),
                boxShadow: [BoxShadow(color: Colors.blue.shade900, blurRadius: 120, spreadRadius: 120)],
              ),
            ),
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  const Icon(Icons.auto_graph, color: Colors.amber, size: 72),
                  const SizedBox(height: 24),
                  const Text(
                    'Unlock Powerful Analytics',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Upgrade to Premium to visualize your form data with interactive pie charts, bar graphs, and securely store analytics in Firebase.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.blueGrey.shade200, height: 1.5),
                  ),
                  const SizedBox(height: 48),
                  
                  // Feature list
                  _buildFeatureRow(Icons.pie_chart, 'Interactive Pie Charts'),
                  _buildFeatureRow(Icons.bar_chart, 'Detailed Bar Graphs'),
                  _buildFeatureRow(Icons.speed, 'Real-time Data Aggregation'),
                  _buildFeatureRow(Icons.cloud_done, 'Secure Firebase Storage Analytics'),
                  
                  const Spacer(),
                  
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8B5CF6).withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          )
                        ]
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _isProcessing ? null : _startPayment,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20.0),
                            child: Center(
                              child: _isProcessing 
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text(
                                    'Upgrade Now - ₹999/mo',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text('Maybe Later', style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 14)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.blue.shade300, size: 24),
          ),
          const SizedBox(width: 16),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
          )
        ],
      ),
    );
  }
}

// Extension to add copyWith to AppUser
extension AppUserExtension on AppUser {
  AppUser copyWith({
    String? uid,
    String? email,
    UserRole? role,
    String? companyId,
    String? companyName,
    bool? isPremium,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      role: role ?? this.role,
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      isPremium: isPremium ?? this.isPremium,
    );
  }
}
