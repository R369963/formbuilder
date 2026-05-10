import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final TextEditingController _appsScriptUrlController = TextEditingController();

  final String _appsScriptCode = '''
function doPost(e) {
  try {
    var ss = SpreadsheetApp.getActiveSpreadsheet();
    var data = JSON.parse(e.postData.contents);
    
    var sheetName = data.formName || "Submissions";
    var sheet = ss.getSheetByName(sheetName);
    if (!sheet) {
      sheet = ss.insertSheet(sheetName);
    }
    
    // Replace with your Google Drive Folder ID for file uploads. If left as is, files will go to the root folder.
    var driveFolderId = "YOUR_DRIVE_FOLDER_ID_HERE"; 
    var folder;
    try {
      if (driveFolderId && driveFolderId !== "YOUR_DRIVE_FOLDER_ID_HERE") {
        folder = DriveApp.getFolderById(driveFolderId);
      } else {
        folder = DriveApp.getRootFolder();
      }
    } catch(e) {
      folder = DriveApp.getRootFolder();
    }
    
    var processedAnswers = {};
    for (var key in data.answers) {
      var answerValue = data.answers[key].toString();
      
      if (answerValue.startsWith("data:") && answerValue.indexOf(";base64,") !== -1) {
        var mimeType = answerValue.split(";")[0].split(":")[1];
        var base64Data = answerValue.split(",")[1];
        
        var extension = "";
        if (mimeType === "image/jpeg") extension = ".jpg";
        else if (mimeType === "image/png") extension = ".png";
        else if (mimeType === "video/mp4") extension = ".mp4";
        else if (mimeType === "application/pdf") extension = ".pdf";
        else if (mimeType === "audio/m4a" || mimeType === "audio/mp4") extension = ".m4a";
        
        var blob = Utilities.newBlob(Utilities.base64Decode(base64Data), mimeType, "UploadedFile_" + key + extension);
        var driveFile = folder.createFile(blob);
        processedAnswers[key] = driveFile.getUrl(); 
      } else {
        processedAnswers[key] = answerValue;
      }
    }
    
    // Create a flat row object with only user data and form name
    var rowObject = {};
    if (data.formName) {
      rowObject["Form Name"] = data.formName;
    }
    
    // Add all processed answers to the row object
    for (var key in processedAnswers) {
       rowObject[key] = processedAnswers[key];
    }
    
    // Write to columns based on headers
    var lastCol = sheet.getLastColumn();
    var headers = [];
    if (lastCol > 0) {
      headers = sheet.getRange(1, 1, 1, lastCol).getValues()[0];
    }
    
    // If sheet is empty, initialize headers
    if (headers.length === 0 || (headers.length === 1 && headers[0] === "")) {
       headers = Object.keys(rowObject);
       if (headers.length > 0) {
         sheet.getRange(1, 1, 1, headers.length).setValues([headers]);
       }
    }
    
    // Check for missing headers and add them
    for (var key in rowObject) {
       if (headers.indexOf(key) === -1) {
          headers.push(key);
          sheet.getRange(1, headers.length).setValue(key);
       }
    }
    
    // Build the row array
    var rowData = [];
    for (var i = 0; i < headers.length; i++) {
       rowData.push(rowObject[headers[i]] || "");
    }
    
    sheet.appendRow(rowData);
    
    return ContentService.createTextOutput(JSON.stringify({"status": "success"})).setMimeType(ContentService.MimeType.JSON);
  } catch (error) {
    return ContentService.createTextOutput(JSON.stringify({"status": "error", "message": error.toString()})).setMimeType(ContentService.MimeType.JSON);
  }
}''';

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
          
          _appsScriptUrlController.text = config.googleAppsScriptUrl ?? '';
          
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
      googleAppsScriptUrl: _appsScriptUrlController.text,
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
        const Text('Google Sheets Integration (No Auth)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How to set this up:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              Text('1. Open your Google Sheet, click Extensions > Apps Script.'),
              Text('2. Paste the provided script code.'),
              Text('3. Click Deploy > New Deployment. Select "Web App".'),
              Text('4. Set "Who has access" to "Anyone" and deploy.'),
              Text('5. Copy the resulting Web App URL and paste it below.'),
            ]
          )
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Apps Script Code:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SelectableText(_appsScriptCode, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy Code'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _appsScriptCode));
                  Get.snackbar('Copied', 'Apps Script code copied to clipboard');
                },
              )
            ]
          )
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _appsScriptUrlController,
          decoration: const InputDecoration(
            labelText: 'Google Apps Script Web App URL', 
            border: OutlineInputBorder(),
            hintText: 'https://script.google.com/macros/s/.../exec'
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
