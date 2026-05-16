import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:camera/camera.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';
import '../../models/form_models.dart';
import '../../controllers/form_builder_controller.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class StandardPreview extends StatefulWidget {
  const StandardPreview({Key? key}) : super(key: key);

  @override
  State<StandardPreview> createState() => _StandardPreviewState();
}

class _StandardPreviewState extends State<StandardPreview> {
  final Map<String, dynamic> answers = {};
  late String _currentLanguage;

  @override
  void initState() {
    super.initState();
    final FormBuilderController controller = Get.find();
    _currentLanguage = controller.form.value.defaultLanguage;
  }

  String _t(String baseText, Map<String, String>? translations) {
    if (translations != null && translations.containsKey(_currentLanguage) && translations[_currentLanguage]!.isNotEmpty) {
      return translations[_currentLanguage]!;
    }
    return baseText;
  }

  bool _evaluateCondition(LogicRule rule, dynamic answer) {
    if (answer == null) return false;
    String ansStr = answer.toString().toLowerCase();
    String targetStr = rule.targetValue.toLowerCase();

    switch (rule.condition) {
      case LogicCondition.equals: return ansStr == targetStr;
      case LogicCondition.notEquals: return ansStr != targetStr;
      case LogicCondition.contains: return ansStr.contains(targetStr);
      case LogicCondition.greaterThan:
        double? a = double.tryParse(ansStr);
        double? t = double.tryParse(targetStr);
        if (a != null && t != null) return a > t;
        return false;
      case LogicCondition.lessThan:
        double? a = double.tryParse(ansStr);
        double? t = double.tryParse(targetStr);
        if (a != null && t != null) return a < t;
        return false;
    }
  }

  List<QuestionModel> _getVisibleQuestions(List<QuestionModel> allSourceQuestions) {
    List<QuestionModel> visible = [];
    List<LogicRule> allRules = allSourceQuestions.expand((q) => q.logicRules).toList();

    for (var q in allSourceQuestions) {
      bool isVisible = true;
      var targetingRules = allRules.where((r) => r.actionTargetId == q.id).toList();
      
      var showRules = targetingRules.where((r) => r.action == LogicAction.showQuestion).toList();
      var hideRules = targetingRules.where((r) => r.action == LogicAction.hideQuestion).toList();

      if (showRules.isNotEmpty) {
        isVisible = false;
        for (var rule in showRules) {
          if (_evaluateCondition(rule, answers[rule.questionId])) {
            isVisible = true;
            break;
          }
        }
      }

      if (hideRules.isNotEmpty && isVisible) {
        for (var rule in hideRules) {
          if (_evaluateCondition(rule, answers[rule.questionId])) {
            isVisible = false;
            break;
          }
        }
      }

      if (isVisible) visible.add(q);
    }
    return visible;
  }

  int _calculateScore(List<QuestionModel> allQuestions) {
    int score = 0;
    for (var q in allQuestions) {
      for (var rule in q.logicRules) {
        if (rule.action == LogicAction.addScore && rule.scoreValue != null) {
          if (_evaluateCondition(rule, answers[q.id])) {
            score += rule.scoreValue!;
          }
        }
      }
    }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();
    final form = controller.form.value;
    
    final List<QuestionModel> allSourceQuestions = form.sections.expand((s) => s.questions).toList();
    final List<QuestionModel> visibleQuestions = _getVisibleQuestions(allSourceQuestions);

    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      appBar: AppBar(
        title: const Text('Preview'), 
        leading: const CloseButton(),
        actions: [
          if (form.supportedLanguages.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _currentLanguage,
                  icon: const Icon(Icons.language, color: Colors.blue),
                  style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                  items: form.supportedLanguages.map((l) => DropdownMenuItem(value: l, child: Text(l.toUpperCase()))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _currentLanguage = val);
                  },
                ),
              ),
            )
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          margin: const EdgeInsets.symmetric(vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)
            ]
          ),
          child: ListView(
            padding: const EdgeInsets.all(32),
            children: [
              Text(_t(form.title, form.titleTranslations), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              if (form.description.isNotEmpty || (_t(form.description, form.descriptionTranslations).isNotEmpty)) ...[
                const SizedBox(height: 8),
                Text(_t(form.description, form.descriptionTranslations), style: const TextStyle(fontSize: 16, color: Colors.grey)),
              ],
              const SizedBox(height: 32),
              ...visibleQuestions.map((q) => _buildQuestionBlock(q)).toList(),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  int finalScore = _calculateScore(allSourceQuestions);
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Form Submitted'),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (finalScore > 0)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: Text('Calculated Score: $finalScore', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                              ),
                            Text(answers.isNotEmpty ? answers.toString() : 'No answers provided.'),
                          ],
                        )
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        )
                      ],
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Submit'),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionBlock(QuestionModel question) {
    if (question.type == QuestionType.show) {
      return Container(
        margin: const EdgeInsets.only(bottom: 24),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200)
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _t(question.title.isEmpty ? 'Section Header' : question.title, question.titleTranslations), 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade900)
            ),
            if (question.description.isNotEmpty || _t(question.description, question.descriptionTranslations).isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(_t(question.description, question.descriptionTranslations), style: TextStyle(color: Colors.blue.shade700, fontSize: 15)),
            ],
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _t(question.title.isEmpty ? 'Untitled Question' : question.title, question.titleTranslations), 
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)
                )
              ),
              if (question.isRequired)
                const Text(' *', style: TextStyle(color: Colors.red, fontSize: 18)),
            ],
          ),
          if (question.description.isNotEmpty || _t(question.description, question.descriptionTranslations).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_t(question.description, question.descriptionTranslations), style: const TextStyle(color: Colors.grey)),
          ],
          const SizedBox(height: 16),
          _buildInputForPreview(question),
        ],
      ),
    );
  }

  Widget _buildInputForPreview(QuestionModel question) {
    switch (question.type) {
      case QuestionType.show:
        return const SizedBox.shrink();

      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.longText:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder()),
          maxLines: 4,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.url:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'https://', prefixIcon: Icon(Icons.link)),
          keyboardType: TextInputType.url,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.decimal:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), prefixIcon: Icon(Icons.money)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.price:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), prefixText: '\$ '),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.percent:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), suffixText: '%'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.yesNo:
        return _InteractiveYesNo(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.color:
        return _InteractiveColorPicker(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.date:
        return _InteractiveDateOnly(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.time:
        return _InteractiveTimeOnly(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );
      
      case QuestionType.multipleChoice:
        return _InteractiveMultipleChoice(
          options: question.options.map((opt) => opt.copyWith(label: _t(opt.label, opt.labelTranslations))).toList(),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.dropdown:
        return DropdownButtonFormField<String>(
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: question.options.map((opt) => DropdownMenuItem(value: opt.value, child: Text(_t(opt.label, opt.labelTranslations)))).toList(),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.rating:
        return _InteractiveRating(
          maxRating: question.ratingScale ?? 5,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.opinionScale:
        return _InteractiveOpinionScale(
          maxScale: question.ratingScale ?? 10,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.fileUpload:
        return _buildMediaPreviewButton(Icons.upload_file, 'Choose File', question.type, question.id);

      case QuestionType.dateTime:
        return _InteractiveDateTime(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.photo:
      case QuestionType.video:
        return _LiveCameraCapture(
          type: question.type,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.audio:
        return _LiveAudioCapture(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.location:
        return _buildMediaPreviewButton(Icons.location_on, 'Get Location', question.type, question.id);

      case QuestionType.phone:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '+1 (555) 000-0000'),
          keyboardType: TextInputType.phone,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.address:
        return _InteractiveAddress(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.signature:
        return _InteractiveSignature(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.matrix:
        return _InteractiveMatrix(
          question: question,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.barcode:
        return _InteractiveBarcode(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );
    }
  }

  Widget _buildMediaPreviewButton(IconData icon, String label, QuestionType type, String questionId) {
    return _InteractiveMediaButton(
      icon: icon, 
      initialLabel: label, 
      type: type,
      onChanged: (val) => setState(() => answers[questionId] = val),
    );
  }
}

class _InteractiveMultipleChoice extends StatefulWidget {
  final List<QuestionOption> options;
  final Function(String) onChanged;
  const _InteractiveMultipleChoice({Key? key, required this.options, required this.onChanged}) : super(key: key);
  @override
  __InteractiveMultipleChoiceState createState() => __InteractiveMultipleChoiceState();
}
class __InteractiveMultipleChoiceState extends State<_InteractiveMultipleChoice> {
  String? _selectedValue;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: widget.options.map((opt) => RadioListTile<String>(
        title: Text(opt.label),
        value: opt.value,
        groupValue: _selectedValue,
        onChanged: (val) {
          setState(() {
            _selectedValue = val;
          });
          if (val != null) widget.onChanged(val);
        },
      )).toList(),
    );
  }
}

class _InteractiveMediaButton extends StatefulWidget {
  final IconData icon;
  final String initialLabel;
  final QuestionType type;
  final Function(String) onChanged;
  const _InteractiveMediaButton({Key? key, required this.icon, required this.initialLabel, required this.type, required this.onChanged}) : super(key: key);
  @override
  __InteractiveMediaButtonState createState() => __InteractiveMediaButtonState();
}
class __InteractiveMediaButtonState extends State<_InteractiveMediaButton> {
  bool _completed = false;
  String? _label;

  @override
  void initState() {
    super.initState();
    _label = widget.initialLabel;
  }

  Future<void> _handleTap() async {
    try {
      if (widget.type == QuestionType.photo || widget.type == QuestionType.video) {
        final ImagePicker picker = ImagePicker();
        XFile? file = widget.type == QuestionType.photo
            ? await picker.pickImage(source: ImageSource.camera)
            : await picker.pickVideo(source: ImageSource.camera);
        if (file != null) {
          setState(() {
            _completed = true;
            _label = file.name;
          });
          widget.onChanged(file.name);
        }
      } else if (widget.type == QuestionType.fileUpload || widget.type == QuestionType.audio) {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: widget.type == QuestionType.audio ? FileType.audio : FileType.any,
        );
        if (result != null) {
          setState(() {
            _completed = true;
            _label = result.files.single.name;
          });
          widget.onChanged(result.files.single.name);
        }
      } else if (widget.type == QuestionType.location) {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          AppSnackbar.show('Error', 'Location services are disabled.');
          return;
        }
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            AppSnackbar.show('Error', 'Location permissions are denied');
            return;
          }
        }
        if (permission == LocationPermission.deniedForever) {
          AppSnackbar.show('Error', 'Location permissions are permanently denied.');
          return;
        }
        Position position = await Geolocator.getCurrentPosition();
        String locStr = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        setState(() {
          _completed = true;
          _label = locStr;
        });
        widget.onChanged(locStr);
      }
    } catch (e) {
      AppSnackbar.show('Error', 'Action failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _handleTap,
        icon: Icon(_completed ? Icons.check_circle : widget.icon, color: _completed ? Colors.green : null),
        label: Text(_label ?? '', style: TextStyle(color: _completed ? Colors.green : null)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: _completed ? const BorderSide(color: Colors.green) : null,
        ),
      )
    );
  }
}

class _InteractiveRating extends StatefulWidget {
  final int maxRating;
  final Function(int) onChanged;
  const _InteractiveRating({Key? key, required this.maxRating, required this.onChanged}) : super(key: key);
  @override
  __InteractiveRatingState createState() => __InteractiveRatingState();
}
class __InteractiveRatingState extends State<_InteractiveRating> {
  int _rating = 0;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(widget.maxRating, (index) => GestureDetector(
        onTap: () {
          setState(() => _rating = index + 1);
          widget.onChanged(_rating);
        },
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            index < _rating ? Icons.star : Icons.star_border, 
            color: Colors.amber, 
            size: 40
          ),
        ),
      )),
    );
  }
}

class _InteractiveOpinionScale extends StatefulWidget {
  final int maxScale;
  final Function(int) onChanged;
  const _InteractiveOpinionScale({Key? key, required this.maxScale, required this.onChanged}) : super(key: key);
  @override
  __InteractiveOpinionScaleState createState() => __InteractiveOpinionScaleState();
}
class __InteractiveOpinionScaleState extends State<_InteractiveOpinionScale> {
  int? _selected;
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: List.generate(widget.maxScale, (index) => GestureDetector(
        onTap: () {
          setState(() => _selected = index);
          widget.onChanged(index + 1);
        },
        child: Container(
          width: 44, height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _selected == index ? Colors.blue : Colors.transparent,
            border: Border.all(color: Colors.blue), 
            borderRadius: BorderRadius.circular(4)
          ),
          child: Text('${index + 1}', style: TextStyle(color: _selected == index ? Colors.white : Colors.blue, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      )),
    );
  }
}

class _InteractiveDateTime extends StatefulWidget {
  final Function(DateTime) onChanged;
  const _InteractiveDateTime({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveDateTimeState createState() => __InteractiveDateTimeState();
}
class __InteractiveDateTimeState extends State<_InteractiveDateTime> {
  DateTime? _selectedDate;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final date = await showDatePicker(
          context: context, 
          initialDate: DateTime.now(), 
          firstDate: DateTime(2000), 
          lastDate: DateTime(2100)
        );
        if (date != null) {
          setState(() => _selectedDate = date);
          widget.onChanged(date);
        }
      },
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: _selectedDate == null ? 'Select Date' : '${_selectedDate!.toLocal()}'.split(' ')[0],
        suffixIcon: const Icon(Icons.calendar_today)
      )
    );
  }
}

class _LiveCameraCapture extends StatefulWidget {
  final QuestionType type;
  final Function(String) onChanged;
  
  const _LiveCameraCapture({Key? key, required this.type, required this.onChanged}) : super(key: key);
  @override
  __LiveCameraCaptureState createState() => __LiveCameraCaptureState();
}

class __LiveCameraCaptureState extends State<_LiveCameraCapture> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isRecording = false;
  XFile? _capturedFile;
  VideoPlayerController? _videoController;
  bool _isCameraActive = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _controller = CameraController(_cameras![0], ResolutionPreset.medium);
        await _controller!.initialize();
        if (mounted) setState(() {});
      }
    } catch (e) {
      AppSnackbar.show('Camera Error', e.toString());
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final file = await _controller!.takePicture();
      setState(() => _capturedFile = file);
      widget.onChanged(file.name);
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to take photo: $e');
    }
  }

  Future<void> _startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      await _controller!.startVideoRecording();
      setState(() => _isRecording = true);
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) return;
    try {
      final file = await _controller!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _capturedFile = file;
      });
      widget.onChanged(file.name);
      _videoController = VideoPlayerController.networkUrl(Uri.parse(file.path));
      await _videoController!.initialize();
      setState((){});
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to stop recording: $e');
    }
  }

  void _retake() {
    setState(() {
      _capturedFile = null;
      _videoController?.dispose();
      _videoController = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_capturedFile != null) {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (widget.type == QuestionType.photo)
              Image.network(_capturedFile!.path, height: 200, fit: BoxFit.contain)
            else if (widget.type == QuestionType.video && _videoController != null && _videoController!.value.isInitialized)
              SizedBox(
                height: 200, 
                child: AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(_videoController!),
                      IconButton(
                        icon: Icon(_videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 40),
                        onPressed: () {
                          setState(() {
                            _videoController!.value.isPlaying ? _videoController!.pause() : _videoController!.play();
                          });
                        },
                      )
                    ]
                  )
                )
              ),
            const SizedBox(height: 16),
            Text('Captured: ${_capturedFile!.name}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _retake, icon: const Icon(Icons.refresh), label: const Text('Retake'))
          ],
        ),
      );
    }

    if (!_isCameraActive) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        child: ElevatedButton.icon(
          onPressed: () {
            setState(() => _isCameraActive = true);
            _initCamera();
          },
          icon: Icon(widget.type == QuestionType.photo ? Icons.camera_alt : Icons.videocam),
          label: Text(widget.type == QuestionType.photo ? 'Open Camera' : 'Start Video Record'),
        ),
      );
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return Container(height: 200, alignment: Alignment.center, color: Colors.grey.shade200, child: const CircularProgressIndicator());
    }

    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          SizedBox(
            height: 300,
            width: double.infinity,
            child: Container(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: CameraPreview(_controller!),
                )
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            child: widget.type == QuestionType.photo
              ? ElevatedButton.icon(onPressed: _takePhoto, icon: const Icon(Icons.camera_alt), label: const Text('Take Photo'))
              : ElevatedButton.icon(
                  onPressed: _isRecording ? _stopRecording : _startRecording, 
                  icon: Icon(_isRecording ? Icons.stop : Icons.videocam), 
                  label: Text(_isRecording ? 'Stop Recording' : 'Start Recording'),
                  style: ElevatedButton.styleFrom(backgroundColor: _isRecording ? Colors.red : Colors.blue, foregroundColor: Colors.white),
                ),
          )
        ],
      ),
    );
  }
}

class _LiveAudioCapture extends StatefulWidget {
  final Function(String) onChanged;
  
  const _LiveAudioCapture({Key? key, required this.onChanged}) : super(key: key);
  @override
  __LiveAudioCaptureState createState() => __LiveAudioCaptureState();
}

class __LiveAudioCaptureState extends State<_LiveAudioCapture> {
  late final AudioRecorder _audioRecorder;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isRecording = false;
  String? _audioPath;
  String? _fileName;
  bool _isPlaying = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        await _audioRecorder.start(const RecordConfig(), path: ''); 
        setState(() => _isRecording = true);
      } else {
        AppSnackbar.show('Error', 'Microphone permission denied');
      }
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      if (path != null) {
        setState(() {
          _isRecording = false;
          _audioPath = path;
          _fileName = 'audio_capture_${DateTime.now().millisecondsSinceEpoch}.m4a';
        });
        widget.onChanged(_fileName!);
      }
    } catch (e) {
      setState(() => _isRecording = false);
      AppSnackbar.show('Error', 'Failed to stop recording: $e');
    }
  }

  Future<void> _playPause() async {
    if (_audioPath == null) return;
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play(UrlSource(_audioPath!));
    }
  }

  void _retake() {
    setState(() {
      _audioPath = null;
      _fileName = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_audioPath != null) {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.green), borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 48, color: Colors.green),
                  onPressed: _playPause,
                ),
                const SizedBox(width: 16),
                Text(_fileName ?? 'Audio Recorded', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _retake, icon: const Icon(Icons.refresh), label: const Text('Record Again'))
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(Icons.mic, size: 48, color: _isRecording ? Colors.red : Colors.grey),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isRecording ? _stopRecording : _startRecording,
            icon: Icon(_isRecording ? Icons.stop : Icons.fiber_manual_record),
            label: Text(_isRecording ? 'Stop Recording' : 'Start Audio Recording'),
            style: ElevatedButton.styleFrom(backgroundColor: _isRecording ? Colors.red : Colors.blue, foregroundColor: Colors.white),
          ),
          if (_isRecording)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text('Recording in progress...', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            )
        ],
      )
    );
  }
}

// -----------------------------------------------------------------------------
// NGO & Field Data Components
// -----------------------------------------------------------------------------

class _InteractiveAddress extends StatefulWidget {
  final Function(dynamic) onChanged;
  const _InteractiveAddress({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveAddressState createState() => __InteractiveAddressState();
}

class __InteractiveAddressState extends State<_InteractiveAddress> {
  final Map<String, String> _address = {'street': '', 'city': '', 'state': '', 'zip': ''};

  void _update(String key, String value) {
    _address[key] = value;
    widget.onChanged(_address);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Street Address'), onChanged: (v) => _update('street', v)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(flex: 2, child: TextField(decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'City'), onChanged: (v) => _update('city', v))),
            const SizedBox(width: 8),
            Expanded(child: TextField(decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'State/Prov'), onChanged: (v) => _update('state', v))),
            const SizedBox(width: 8),
            Expanded(child: TextField(decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Zip/Postal'), onChanged: (v) => _update('zip', v))),
          ],
        )
      ],
    );
  }
}

class _InteractiveSignature extends StatefulWidget {
  final Function(String) onChanged;
  const _InteractiveSignature({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveSignatureState createState() => __InteractiveSignatureState();
}

class __InteractiveSignatureState extends State<_InteractiveSignature> {
  List<Offset?> _points = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 200,
          decoration: BoxDecoration(border: Border.all(color: Colors.grey), color: Colors.grey.shade50),
          child: GestureDetector(
            onPanUpdate: (DragUpdateDetails details) {
              setState(() => _points = List.from(_points)..add(details.localPosition));
              widget.onChanged("Signature Captured (${_points.length} points)");
            },
            onPanEnd: (DragEndDetails details) => _points.add(null),
            child: CustomPaint(
              painter: _SignaturePainter(_points),
              size: Size.infinite,
            ),
          )
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.clear, color: Colors.red),
            label: const Text('Clear', style: TextStyle(color: Colors.red)),
            onPressed: () {
              setState(() => _points.clear());
              widget.onChanged('');
            },
          ),
        ),
      ]
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<Offset?> points;
  _SignaturePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()..color = Colors.black..strokeCap = StrokeCap.round..strokeWidth = 3.0;
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SignaturePainter other) => other.points != points;
}

class _InteractiveBarcode extends StatefulWidget {
  final Function(String) onChanged;
  const _InteractiveBarcode({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveBarcodeState createState() => __InteractiveBarcodeState();
}

class __InteractiveBarcodeState extends State<_InteractiveBarcode> {
  String? _scannedCode;

  @override
  Widget build(BuildContext context) {
    return _scannedCode != null
      ? Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: Colors.green), borderRadius: BorderRadius.circular(8)),
          child: Row(
            children: [
              const Icon(Icons.qr_code, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(child: Text(_scannedCode!, style: const TextStyle(fontWeight: FontWeight.bold))),
              IconButton(icon: const Icon(Icons.refresh), onPressed: () {
                setState(() => _scannedCode = null);
                widget.onChanged('');
              })
            ],
          )
        )
      : InkWell(
          onTap: () {
            setState(() => _scannedCode = 'SIMULATED-BC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}');
            widget.onChanged(_scannedCode!);
          },
          child: Container(
            height: 120,
            decoration: BoxDecoration(border: Border.all(color: Colors.grey, style: BorderStyle.solid, width: 2), borderRadius: BorderRadius.circular(8), color: Colors.grey.shade50),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_scanner, size: 48, color: Colors.blue),
                SizedBox(height: 8),
                Text('Tap to Scan Barcode / QR', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))
              ],
            )
          )
        );
  }
}

class _InteractiveMatrix extends StatefulWidget {
  final QuestionModel question;
  final Function(dynamic) onChanged;
  const _InteractiveMatrix({Key? key, required this.question, required this.onChanged}) : super(key: key);
  @override
  __InteractiveMatrixState createState() => __InteractiveMatrixState();
}

class __InteractiveMatrixState extends State<_InteractiveMatrix> {
  final Map<String, String> _matrixAnswers = {};

  @override
  Widget build(BuildContext context) {
    final rows = widget.question.matrixRows.isEmpty ? [QuestionOption(label: 'Row 1', value: 'Row 1')] : widget.question.matrixRows;
    final cols = widget.question.options.isEmpty ? [QuestionOption(label: 'Col 1', value: 'Col 1')] : widget.question.options;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          const DataColumn(label: Text('')),
          ...cols.map((c) => DataColumn(label: Text(c.label))),
        ],
        rows: rows.map((r) => DataRow(
          cells: [
            DataCell(Text(r.label, style: const TextStyle(fontWeight: FontWeight.bold))),
            ...cols.map((c) => DataCell(
              Radio<String>(
                value: c.value,
                groupValue: _matrixAnswers[r.id],
                onChanged: (val) {
                  setState(() => _matrixAnswers[r.id] = val!);
                  widget.onChanged(_matrixAnswers);
                },
              )
            ))
          ]
        )).toList(),
      ),
    );
  }
}

class _InteractiveYesNo extends StatefulWidget {
  final Function(bool) onChanged;
  const _InteractiveYesNo({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveYesNoState createState() => __InteractiveYesNoState();
}

class __InteractiveYesNoState extends State<_InteractiveYesNo> {
  bool _val = false;
  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(_val ? 'Yes' : 'No', style: TextStyle(fontWeight: FontWeight.bold, color: _val ? Colors.green : Colors.grey)),
      value: _val,
      onChanged: (v) {
        setState(() => _val = v);
        widget.onChanged(v);
      },
      contentPadding: EdgeInsets.zero,
    );
  }
}

class _InteractiveColorPicker extends StatefulWidget {
  final Function(String) onChanged;
  const _InteractiveColorPicker({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveColorPickerState createState() => __InteractiveColorPickerState();
}

class __InteractiveColorPickerState extends State<_InteractiveColorPicker> {
  final List<Color> colors = [
    Colors.red, Colors.pink, Colors.purple, Colors.deepPurple,
    Colors.indigo, Colors.blue, Colors.lightBlue, Colors.cyan,
    Colors.teal, Colors.green, Colors.lightGreen, Colors.lime,
    Colors.yellow, Colors.amber, Colors.orange, Colors.deepOrange,
    Colors.brown, Colors.grey, Colors.blueGrey, Colors.black,
  ];
  Color? _selectedColor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8, runSpacing: 8,
      children: colors.map((c) => GestureDetector(
        onTap: () {
          setState(() => _selectedColor = c);
          widget.onChanged('#${c.value.toRadixString(16).substring(2).toUpperCase()}');
        },
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: _selectedColor == c ? Colors.blue : Colors.transparent, width: 3)
          ),
          child: _selectedColor == c ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
        ),
      )).toList(),
    );
  }
}

class _InteractiveDateOnly extends StatefulWidget {
  final Function(String) onChanged;
  const _InteractiveDateOnly({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveDateOnlyState createState() => __InteractiveDateOnlyState();
}

class __InteractiveDateOnlyState extends State<_InteractiveDateOnly> {
  DateTime? _selectedDate;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final date = await showDatePicker(
          context: context, 
          initialDate: DateTime.now(), 
          firstDate: DateTime(2000), 
          lastDate: DateTime(2100)
        );
        if (date != null) {
          setState(() => _selectedDate = date);
          widget.onChanged('${date.toLocal()}'.split(' ')[0]);
        }
      },
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: _selectedDate == null ? 'Select Date' : '${_selectedDate!.toLocal()}'.split(' ')[0],
        suffixIcon: const Icon(Icons.date_range)
      )
    );
  }
}

class _InteractiveTimeOnly extends StatefulWidget {
  final Function(String) onChanged;
  const _InteractiveTimeOnly({Key? key, required this.onChanged}) : super(key: key);
  @override
  __InteractiveTimeOnlyState createState() => __InteractiveTimeOnlyState();
}

class __InteractiveTimeOnlyState extends State<_InteractiveTimeOnly> {
  TimeOfDay? _selectedTime;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final time = await showTimePicker(
          context: context, 
          initialTime: TimeOfDay.now()
        );
        if (time != null) {
          setState(() => _selectedTime = time);
          widget.onChanged(time.format(context));
        }
      },
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: _selectedTime == null ? 'Select Time' : _selectedTime!.format(context),
        suffixIcon: const Icon(Icons.access_time)
      )
    );
  }
}
