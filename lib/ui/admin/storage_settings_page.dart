import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/storage_config_model.dart';
import '../../controllers/auth_controller.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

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
    
    // Sanitize sheet name: Google Sheets doesn't allow: / \\ ? * : [ ]
    // Also max length is 31 characters
    var rawName = data.formName || "Submissions";
    var sheetName = rawName.replace(/[\\/\\?\\*\\:\\[\\]]/g, "_").substring(0, 31);
    
    var sheet = ss.getSheetByName(sheetName);
    if (!sheet) {
      sheet = ss.insertSheet(sheetName);
    }
    
    // Replace with your Google Drive Folder ID for file uploads.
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
    
    // Create a flat row object
    var rowObject = {};
    rowObject["Timestamp"] = new Date().toLocaleString();
    if (data.userId) rowObject["User ID"] = data.userId;
    
    // Add all processed answers
    for (var key in processedAnswers) {
       rowObject[key] = processedAnswers[key];
    }
    
    // Write to columns based on headers
    var lastCol = sheet.getLastColumn();
    var headers = [];
    if (lastCol > 0) {
      headers = sheet.getRange(1, 1, 1, lastCol).getValues()[0];
    }
    
    // Initialize headers if empty
    if (headers.length === 0 || (headers.length === 1 && headers[0] === "")) {
       headers = Object.keys(rowObject);
       if (headers.length > 0) {
         sheet.getRange(1, 1, 1, headers.length).setValues([headers]);
       }
    }
    
    // Append missing headers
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
    
    return ContentService.createTextOutput(JSON.stringify({"status": "success", "sheet": sheetName})).setMimeType(ContentService.MimeType.JSON);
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
      AppSnackbar.show('Error', 'Failed to load storage settings');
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
      AppSnackbar.show('Success', 'Storage settings saved successfully');
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to save settings: $e');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Storage Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade900,
        elevation: 1,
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
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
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
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14)),
                        child: Icon(Icons.storage, color: Colors.blue.shade700, size: 28),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Data Storage Backend', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            SizedBox(height: 4),
                            Text('Choose where submitted forms and files should be stored.', style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<StorageType>(
                    value: _selectedType,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
                      labelText: 'Storage Type',
                      filled: true,
                      fillColor: Colors.grey.shade50,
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
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200)
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green.shade700),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Data will be stored securely in the default platform database.', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.w500))),
                        ],
                      ),
                    ),
                  
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _saveConfig,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Save Configuration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _buildGoogleFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Google Sheets Integration (No Auth)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.shade100)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text('How to set this up:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                ],
              ),
              const SizedBox(height: 12),
              Text('1. Open your Google Sheet, click Extensions > Apps Script.', style: TextStyle(color: Colors.blue.shade900, height: 1.5)),
              Text('2. Paste the provided script code.', style: TextStyle(color: Colors.blue.shade900, height: 1.5)),
              Text('3. Click Deploy > New Deployment. Select "Web App".', style: TextStyle(color: Colors.blue.shade900, height: 1.5)),
              Text('4. Set "Who has access" to "Anyone" and deploy.', style: TextStyle(color: Colors.blue.shade900, height: 1.5)),
              Text('5. Copy the resulting Web App URL and paste it below.', style: TextStyle(color: Colors.blue.shade900, height: 1.5)),
            ]
          )
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.grey.shade900, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Apps Script Code', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy'),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _appsScriptCode));
                      AppSnackbar.show('Copied', 'Apps Script code copied to clipboard');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white24,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(80, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 16),
              Container(
                height: 200,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(8)
                ),
                child: SingleChildScrollView(
                  child: SelectableText(_appsScriptCode, style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: Colors.green.shade400)),
                ),
              ),
            ]
          )
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _appsScriptUrlController,
          decoration: InputDecoration(
            labelText: 'Google Apps Script Web App URL', 
            hintText: 'https://script.google.com/macros/s/.../exec',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildSupabaseFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Supabase Integration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseUrlController,
          decoration: InputDecoration(
            labelText: 'Project URL', 
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseKeyController,
          decoration: InputDecoration(
            labelText: 'Anon / Service Role Key', 
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildCustomFirebaseFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Custom Firebase Integration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseProjectIdController,
          decoration: InputDecoration(
            labelText: 'Project ID', 
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseApiKeyController,
          decoration: InputDecoration(
            labelText: 'API Key', 
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }
}
