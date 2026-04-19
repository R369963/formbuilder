import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/form_models.dart';
import '../../controllers/form_builder_controller.dart';

class TypeformPreview extends StatefulWidget {
  const TypeformPreview({Key? key}) : super(key: key);

  @override
  State<TypeformPreview> createState() => _TypeformPreviewState();
}

class _TypeformPreviewState extends State<TypeformPreview> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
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
    
    // Gather all rules to see which ones target which questions
    List<LogicRule> allRules = allSourceQuestions.expand((q) => q.logicRules).toList();

    for (var q in allSourceQuestions) {
      bool isVisible = true;
      var targetingRules = allRules.where((r) => r.actionTargetId == q.id).toList();
      
      var showRules = targetingRules.where((r) => r.action == LogicAction.showQuestion).toList();
      var hideRules = targetingRules.where((r) => r.action == LogicAction.hideQuestion).toList();

      if (showRules.isNotEmpty) {
        // If there are show rules, question is HEAVILY dependent on them. Hidden by default.
        isVisible = false;
        for (var rule in showRules) {
          if (_evaluateCondition(rule, answers[rule.questionId])) {
            isVisible = true;
            break; // One true show rule is enough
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_t(form.title, form.titleTranslations)),
        leading: const CloseButton(),
        elevation: 0,
        backgroundColor: Colors.white,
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
      body: visibleQuestions.isEmpty 
        ? const Center(child: Text('Form has no questions.'))
        : Column(
            children: [
              LinearProgressIndicator(
                value: (_currentIndex + 1) / visibleQuestions.length,
                backgroundColor: Colors.grey.shade200,
                color: Colors.black,
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(), // Disable swipe to enforce valid interaction
                  itemCount: visibleQuestions.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final question = visibleQuestions[index];
                    return _buildTypeformSlide(question, index, visibleQuestions.length);
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (_currentIndex > 0)
                      IconButton(
                        icon: const Icon(Icons.arrow_upward),
                        onPressed: () {
                          _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                        },
                      ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                      ),
                      onPressed: () {
                        // Evaluate jump rules from current question
                        final currentQuestion = visibleQuestions[_currentIndex];
                        String? jumpTargetId;
                        
                        for (var rule in currentQuestion.logicRules) {
                          if ((rule.action == LogicAction.jumpToQuestion || rule.action == LogicAction.jumpToSection) && 
                              _evaluateCondition(rule, answers[currentQuestion.id])) {
                            jumpTargetId = rule.actionTargetId;
                            break;
                          }
                        }

                        if (jumpTargetId != null) {
                          // Find index of target in visible questions
                          int targetIndex = visibleQuestions.indexWhere((q) => q.id == jumpTargetId);
                          // If it's a section, jump to the first question of that section
                          if (targetIndex == -1) {
                            final targetSection = form.sections.firstWhereOrNull((s) => s.id == jumpTargetId);
                            if (targetSection != null && targetSection.questions.isNotEmpty) {
                              targetIndex = visibleQuestions.indexWhere((q) => q.id == targetSection.questions.first.id);
                            }
                          }

                          if (targetIndex != -1 && targetIndex > _currentIndex) {
                            _pageController.animateToPage(targetIndex, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                            return;
                          }
                        }

                        if (_currentIndex < visibleQuestions.length - 1) {
                          _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                        } else {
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
                        }
                      },
                      child: Text(_currentIndex == visibleQuestions.length - 1 ? 'Submit' : 'OK ✓'),
                    )
                  ],
                ),
              )
            ],
          ),
    );
  }

  Widget _buildTypeformSlide(QuestionModel question, int index, int total) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 700),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('${index + 1} ➔ ', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue)),
                Expanded(
                  child: Text(
                    _t(question.title.isEmpty ? 'Untitled Question' : question.title, question.titleTranslations),
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ),
                if (question.isRequired)
                  const Text(' *', style: TextStyle(color: Colors.red, fontSize: 32)),
              ],
            ),
            if (question.description.isNotEmpty || _t(question.description, question.descriptionTranslations).isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(_t(question.description, question.descriptionTranslations), style: const TextStyle(fontSize: 20, color: Colors.grey)),
            ],
            const SizedBox(height: 48),
            _buildTypeformInput(question),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeformInput(QuestionModel question) {
    // Elegant large inputs
    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
        return TextField(
          style: const TextStyle(fontSize: 28),
          decoration: const InputDecoration(
            hintText: 'Type your answer here...',
            border: UnderlineInputBorder(),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
          ),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );
      
      case QuestionType.multipleChoice:
        return _InteractiveTypeformMultipleChoice(
          options: question.options.map((opt) => opt.copyWith(label: _t(opt.label, opt.labelTranslations))).toList(),
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.opinionScale:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(question.ratingScale ?? 10, (index) => GestureDetector(
            onTap: () => setState(() => answers[question.id] = index + 1),
            child: Container(
              width: 50, height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: answers[question.id] == index + 1 ? Colors.blue : Colors.transparent,
                border: Border.all(color: answers[question.id] == index + 1 ? Colors.blue : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('${index + 1}', style: TextStyle(fontSize: 20, color: answers[question.id] == index + 1 ? Colors.white : Colors.black)),
            ),
          )),
        );

      case QuestionType.rating:
        return _TypeformInteractiveRating(
          maxRating: question.ratingScale ?? 5,
          onChanged: (val) => setState(() => answers[question.id] = val),
        );

      case QuestionType.dateTime:
        return _TypeformInteractiveDateTime(
          onChanged: (val) => setState(() => answers[question.id] = val),
        );
        
      case QuestionType.fileUpload:
        return _buildTypeformMediaButton(Icons.upload_file, 'Choose File', question.type, question.id);

      case QuestionType.photo:
        return _buildTypeformMediaButton(Icons.camera_alt, 'Take Photo', question.type, question.id);

      case QuestionType.video:
        return _buildTypeformMediaButton(Icons.videocam, 'Record Video', question.type, question.id);

      case QuestionType.audio:
        return _buildTypeformMediaButton(Icons.mic, 'Record Audio', question.type, question.id);

      case QuestionType.location:
        return _buildTypeformMediaButton(Icons.location_on, 'Get Location', question.type, question.id);

      default:
        return const Text('Input supported in full version', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic));
    }
  }

  Widget _buildTypeformMediaButton(IconData icon, String label, QuestionType type, String questionId) {
    return _InteractiveTypeformMediaButton(
      icon: icon, 
      initialLabel: label, 
      type: type,
      onChanged: (val) => setState(() => answers[questionId] = val),
    );
  }
}

class _InteractiveTypeformMultipleChoice extends StatefulWidget {
  final List<QuestionOption> options;
  final Function(String) onChanged;
  const _InteractiveTypeformMultipleChoice({Key? key, required this.options, required this.onChanged}) : super(key: key);
  @override
  __InteractiveTypeformMultipleChoiceState createState() => __InteractiveTypeformMultipleChoiceState();
}
class __InteractiveTypeformMultipleChoiceState extends State<_InteractiveTypeformMultipleChoice> {
  String? _selectedValue;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.options.map((opt) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _selectedValue == opt.value ? Colors.blue.shade50 : Colors.transparent,
          border: Border.all(color: _selectedValue == opt.value ? Colors.blue : Colors.grey.shade300, width: _selectedValue == opt.value ? 2 : 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: RadioListTile<String>(
          title: Text(opt.label, style: const TextStyle(fontSize: 20)),
          value: opt.value,
          groupValue: _selectedValue,
          onChanged: (val) {
            setState(() {
              _selectedValue = val;
            });
            if (val != null) widget.onChanged(val);
          },
        ),
      )).toList(),
    );
  }
}

class _InteractiveTypeformMediaButton extends StatefulWidget {
  final IconData icon;
  final String initialLabel;
  final QuestionType type;
  final Function(String) onChanged;
  const _InteractiveTypeformMediaButton({Key? key, required this.icon, required this.initialLabel, required this.type, required this.onChanged}) : super(key: key);
  @override
  __InteractiveTypeformMediaButtonState createState() => __InteractiveTypeformMediaButtonState();
}
class __InteractiveTypeformMediaButtonState extends State<_InteractiveTypeformMediaButton> {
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
          Get.snackbar('Error', 'Location services are disabled.');
          return;
        }
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            Get.snackbar('Error', 'Location permissions are denied');
            return;
          }
        }
        if (permission == LocationPermission.deniedForever) {
          Get.snackbar('Error', 'Location permissions are permanently denied.');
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
      Get.snackbar('Error', 'Action failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _handleTap,
        icon: Icon(_completed ? Icons.check_circle : widget.icon, size: 28, color: _completed ? Colors.green : null),
        label: Text(_label ?? '', style: TextStyle(fontSize: 24, color: _completed ? Colors.green : null)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: _completed ? const BorderSide(color: Colors.green) : null,
        ),
      )
    );
  }
}

class _TypeformInteractiveRating extends StatefulWidget {
  final int maxRating;
  final Function(int) onChanged;
  const _TypeformInteractiveRating({Key? key, required this.maxRating, required this.onChanged}) : super(key: key);
  @override
  __TypeformInteractiveRatingState createState() => __TypeformInteractiveRatingState();
}
class __TypeformInteractiveRatingState extends State<_TypeformInteractiveRating> {
  int _rating = 0;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.maxRating, (index) => GestureDetector(
        onTap: () {
          setState(() => _rating = index + 1);
          widget.onChanged(_rating);
        },
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(
            index < _rating ? Icons.star : Icons.star_border, 
            color: Colors.amber, 
            size: 64
          ),
        ),
      )),
    );
  }
}

class _TypeformInteractiveDateTime extends StatefulWidget {
  final Function(DateTime) onChanged;
  const _TypeformInteractiveDateTime({Key? key, required this.onChanged}) : super(key: key);
  @override
  __TypeformInteractiveDateTimeState createState() => __TypeformInteractiveDateTimeState();
}
class __TypeformInteractiveDateTimeState extends State<_TypeformInteractiveDateTime> {
  DateTime? _selectedDate;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      style: const TextStyle(fontSize: 28),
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
        border: const UnderlineInputBorder(),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
        hintText: _selectedDate == null ? 'Select Date...' : '${_selectedDate!.toLocal()}'.split(' ')[0],
        suffixIcon: const Icon(Icons.calendar_today, size: 32)
      )
    );
  }
}
