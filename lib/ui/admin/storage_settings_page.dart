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


   // Validate request
   if (!e || !e.postData || !e.postData.contents) {
     throw new Error("No POST data received");
   }


   var ss = SpreadsheetApp.getActiveSpreadsheet();
   var data = JSON.parse(e.postData.contents);


   // Safe sheet name
   var rawSheetName = data.formName || "Submissions";
   var sheetName = rawSheetName
     .replace(/[\/\\\?\*\:\[\]]/g, "_")
     .substring(0, 31);


   var sheet = ss.getSheetByName(sheetName);


   // Auto create sheet
   if (!sheet) {
     sheet = ss.insertSheet(sheetName);
   }


   // Replace with your Google Drive Folder ID
   var driveFolderId = "Google Drive Folder ID HERE";
   var folder = DriveApp.getFolderById(driveFolderId);


   var processedAnswers = {};


   for (var key in data.answers) {


     var answerValue = data.answers[key];


     if (answerValue === null || answerValue === undefined) {
       processedAnswers[key] = "";
       continue;
     }


     answerValue = answerValue.toString();


     // Handle Base64 file upload
     if (
       answerValue.startsWith("data:") &&
       answerValue.indexOf(";base64,") !== -1
     ) {


       var mimeType = answerValue.split(";")[0].split(":")[1];
       var base64Data = answerValue.split(",")[1];


       var blob = Utilities.newBlob(
         Utilities.base64Decode(base64Data),
         mimeType,
         "UploadedFile_" + key
       );


       var driveFile = folder.createFile(blob);


       processedAnswers[key] = driveFile.getUrl();


     } else {


       processedAnswers[key] = answerValue;
     }
   }


   // Create row object
   var rowObject = {};


   // Add timestamp
   rowObject["Timestamp"] = new Date();


   if (data.formName) {
     rowObject["Form Name"] = data.formName;
   }


   // Add answers
   for (var key in processedAnswers) {
     rowObject[key] = processedAnswers[key];
   }


   // Get existing headers
   var lastCol = sheet.getLastColumn();
   var headers = [];


   if (lastCol > 0) {
     headers = sheet
       .getRange(1, 1, 1, lastCol)
       .getValues()[0];
   }


   // Initialize headers
   if (
     headers.length === 0 ||
     (headers.length === 1 && headers[0] === "")
   ) {


     headers = Object.keys(rowObject);


     if (headers.length > 0) {
       sheet
         .getRange(1, 1, 1, headers.length)
         .setValues([headers]);
     }
   }


   // Add missing headers dynamically
   for (var key in rowObject) {


     if (headers.indexOf(key) === -1) {


       headers.push(key);


       sheet
         .getRange(1, headers.length)
         .setValue(key);
     }
   }


   // Create row data
   var rowData = [];


   for (var i = 0; i < headers.length; i++) {
     rowData.push(rowObject[headers[i]] || "");
   }


   // Append row
   sheet.appendRow(rowData);


   return ContentService
     .createTextOutput(JSON.stringify({
       status: "success",
       sheet: sheetName
     }))
     .setMimeType(ContentService.MimeType.JSON);


 } catch (error) {


   Logger.log(error);


   return ContentService
     .createTextOutput(JSON.stringify({
       status: "error",
       message: error.toString()
     }))
     .setMimeType(ContentService.MimeType.JSON);
 }
}


function doGet(e) {


 try {


   var formId = e.parameter.formId;


   var ss = SpreadsheetApp.getActiveSpreadsheet();


   var sheet = ss.getSheetByName(formId) || ss.getSheets()[0];


   if (!sheet) {
     throw new Error("Sheet not found");
   }


   var data = sheet.getDataRange().getValues();


   if (data.length === 0) {
     return ContentService
       .createTextOutput(JSON.stringify([]))
       .setMimeType(ContentService.MimeType.JSON);
   }


   var headers = data[0];


   var jsonData = [];


   for (var i = 1; i < data.length; i++) {


     var row = data[i];


     var record = {};


     for (var j = 0; j < headers.length; j++) {


       var header = headers[j];


       var value = row[j];


       record[header] = value;
     }


     // Filter by formId if needed
     if (
       !formId ||
       record.formId === formId ||
       !record.formId
     ) {


       jsonData.push(record);
     }
   }


   return ContentService
     .createTextOutput(JSON.stringify(jsonData))
     .setMimeType(ContentService.MimeType.JSON);


 } catch (error) {


   Logger.log(error);


   return ContentService
     .createTextOutput(JSON.stringify({
       status: "error",
       message: error.toString()
     }))
     .setMimeType(ContentService.MimeType.JSON);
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

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
      appBar: AppBar(
        title: Text('Storage Settings', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.blue.shade900)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.blue.shade900,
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
                        child: Icon(Icons.storage, color: isDark ? Colors.blue.shade400 : Colors.blue.shade700, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Data Storage Backend', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(height: 4),
                            Text('Choose where submitted forms and files should be stored.', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<StorageType>(
                    value: _selectedType,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16),
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
                      labelText: 'Storage Type',
                      labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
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
                  if (_selectedType == StorageType.googleSheets) _buildGoogleFields(isDark),
                  if (_selectedType == StorageType.supabase) _buildSupabaseFields(isDark),
                  if (_selectedType == StorageType.customFirebase) _buildCustomFirebaseFields(isDark),
                  if (_selectedType == StorageType.defaultFirebase) 
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.green.withOpacity(0.1) : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.green.shade800 : Colors.green.shade200)
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: isDark ? Colors.green.shade400 : Colors.green.shade700),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Data will be stored securely in the default platform database.', style: TextStyle(color: isDark ? Colors.green.shade300 : Colors.green.shade800, fontWeight: FontWeight.w500))),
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

  Widget _buildGoogleFields(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Google Sheets Integration (No Auth)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isDark ? Colors.blue.shade900.withOpacity(0.2) : Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.blue.shade800 : Colors.blue.shade100)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: isDark ? Colors.blue.shade400 : Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text('How to set this up:', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.blue.shade300 : Colors.blue.shade900)),
                ],
              ),
              const SizedBox(height: 12),
              Text('1. Open your Google Sheet, click Extensions > Apps Script.', style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.5)),
              Text('2. Paste the provided script code.', style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.5)),
              Text('3. Click Deploy > New Deployment. Select "Web App".', style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.5)),
              Text('4. Set "Who has access" to "Anyone" and deploy.', style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.5)),
              Text('5. Copy the Web App URL (must end in /exec) and paste below.', style: TextStyle(color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.5)),
              const SizedBox(height: 8),
              Text('Note: If you update the script or permissions later, you MUST choose "Manage Deployments" -> Edit -> "New Version".', style: TextStyle(color: isDark ? Colors.orange.shade300 : Colors.deepOrange.shade700, fontWeight: FontWeight.bold, fontSize: 13, height: 1.4)),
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
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            labelText: 'Google Apps Script Web App URL', 
            labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            hintText: 'https://script.google.com/macros/s/.../exec',
            hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildSupabaseFields(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Supabase Integration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseUrlController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            labelText: 'Project URL', 
            labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _supabaseKeyController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            labelText: 'Anon / Service Role Key', 
            labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildCustomFirebaseFields(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Custom Firebase Integration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseProjectIdController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            labelText: 'Project ID', 
            labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _firebaseApiKeyController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            labelText: 'API Key', 
            labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
          ),
        ),
      ],
    );
  }
}
