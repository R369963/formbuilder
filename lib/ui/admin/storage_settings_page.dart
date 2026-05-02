import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/storage_config_model.dart';
import '../../controllers/auth_controller.dart';

class StorageSettingsPage extends StatefulWidget {
  const StorageSettingsPage({super.key});

  @override
  State<StorageSettingsPage> createState() => _StorageSettingsPageState();
}

class _StorageSettingsPageState extends State<StorageSettingsPage> {
  final AuthController _authController = Get.find<AuthController>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = true;
  StorageType _selectedType = StorageType.defaultFirebase;
  
  // Google Controllers
  final TextEditingController _sheetIdController = TextEditingController();
  final TextEditingController _driveFolderController = TextEditingController();
  final TextEditingController _serviceAccountController = TextEditingController();

  // Supabase Controllers
  final TextEditingController _supabaseUrlController = TextEditingController();
  final TextEditingController _supabaseKeyController = TextEditingController();

  // Custom Firebase Controllers
  final TextEditingController _firebaseProjectIdController = TextEditingController();
  final TextEditingController _firebaseApiKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final companyId = _authController.currentUser.value?.companyId;
    if (companyId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await _firestore.collection('storage_configs').doc(companyId).get();
      if (doc.exists) {
        final config = CompanyStorageConfig.fromJson(doc.data()!, companyId);
        setState(() {
          _selectedType = config.storageType;
          
          _sheetIdController.text = config.googleSheetId ?? '';
          _driveFolderController.text = config.googleDriveFolderId ?? '';
          _serviceAccountController.text = config.googleServiceAccountJson ?? '';
          
          _supabaseUrlController.text = config.supabaseUrl ?? '';
          _supabaseKeyController.text = config.supabaseAnonKey ?? '';
          
          _firebaseProjectIdController.text = config.customFirebaseProjectId ?? '';
          _firebaseApiKeyController.text = config.customFirebaseApiKey ?? '';
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load storage settings');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveConfig() async {
    final companyId = _authController.currentUser.value?.companyId;
    if (companyId == null) return;

    setState(() => _isLoading = true);

    final config = CompanyStorageConfig(
      companyId: companyId,
      storageType: _selectedType,
      googleSheetId: _sheetIdController.text,
      googleDriveFolderId: _driveFolderController.text,
      googleServiceAccountJson: _serviceAccountController.text,
      supabaseUrl: _supabaseUrlController.text,
      supabaseAnonKey: _supabaseKeyController.text,
      customFirebaseProjectId: _firebaseProjectIdController.text,
      customFirebaseApiKey: _firebaseApiKeyController.text,
    );

    try {
      await _firestore.collection('storage_configs').doc(companyId).set(config.toJson());
      Get.snackbar('Success', 'Storage settings saved successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to save settings: $e');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Storage Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveConfig,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Data Storage Backend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Choose where submitted forms and files should be stored.'),
            const SizedBox(height: 16),
            DropdownButtonFormField<StorageType>(
              value: _selectedType,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Storage Type',
              ),
              items: StorageType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 32),
            if (_selectedType == StorageType.googleSheets) _buildGoogleFields(),
            if (_selectedType == StorageType.supabase) _buildSupabaseFields(),
            if (_selectedType == StorageType.customFirebase) _buildCustomFirebaseFields(),
            if (_selectedType == StorageType.defaultFirebase) 
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Data will be stored securely in the default platform database.'),
                ),
              ),
            
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveConfig,
                child: const Text('Save Configuration'),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Google Sheets & Drive Integration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _sheetIdController,
          decoration: const InputDecoration(labelText: 'Google Sheet ID', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _driveFolderController,
          decoration: const InputDecoration(labelText: 'Drive Folder ID (for files)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _serviceAccountController,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Service Account JSON Credentials', 
            border: OutlineInputBorder(),
            hintText: 'Paste the entire JSON file contents here',
          ),
        ),
      ],
    );
  }

  Widget _buildSupabaseFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Supabase Integration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseUrlController,
          decoration: const InputDecoration(labelText: 'Project URL', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseKeyController,
          decoration: const InputDecoration(labelText: 'Anon / Service Role Key', border: OutlineInputBorder()),
        ),
      ],
    );
  }

  Widget _buildCustomFirebaseFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Custom Firebase Integration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseProjectIdController,
          decoration: const InputDecoration(labelText: 'Project ID', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseApiKeyController,
          decoration: const InputDecoration(labelText: 'API Key', border: OutlineInputBorder()),
        ),
      ],
    );
  }
}
