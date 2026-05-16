import 'package:uuid/uuid.dart';

enum DataStoreType {
  firebase,
  supabase,
  googleSheets,
}

class DataStoreConfig {
  final DataStoreType type;
  final String? endpointUrl;
  final String? apiKey;
  final String? tableOrSheetName;

  const DataStoreConfig({
    this.type = DataStoreType.firebase,
    this.endpointUrl,
    this.apiKey,
    this.tableOrSheetName,
  });

  DataStoreConfig copyWith({
    DataStoreType? type,
    String? endpointUrl,
    String? apiKey,
    String? tableOrSheetName,
  }) {
    return DataStoreConfig(
      type: type ?? this.type,
      endpointUrl: endpointUrl ?? this.endpointUrl,
      apiKey: apiKey ?? this.apiKey,
      tableOrSheetName: tableOrSheetName ?? this.tableOrSheetName,
    );
  }

  factory DataStoreConfig.fromJson(Map<String, dynamic> json) {
    return DataStoreConfig(
      type: DataStoreType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DataStoreType.firebase,
      ),
      endpointUrl: json['endpointUrl'],
      apiKey: json['apiKey'],
      tableOrSheetName: json['tableOrSheetName'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'endpointUrl': endpointUrl,
      'apiKey': apiKey,
      'tableOrSheetName': tableOrSheetName,
    };
  }
}

enum QuestionType {
  text, email, number, multipleChoice, dropdown, rating, opinionScale, fileUpload,
  photo, video, audio, location, dateTime, signature, phone, address, matrix, barcode,
  decimal, price, percent, longText, yesNo, color, date, time, url, show,
}

enum LogicCondition {
  equals, notEquals, greaterThan, lessThan, contains
}

enum LogicAction {
  jumpToQuestion, jumpToSection, showQuestion, hideQuestion, addScore
}

class LogicRule {
  final String id;
  final String questionId;
  final LogicCondition condition;
  final String targetValue;
  final LogicAction action;
  final String actionTargetId;
  final int? scoreValue;

  LogicRule({
    required this.id,
    required this.questionId,
    required this.condition,
    required this.targetValue,
    required this.action,
    required this.actionTargetId,
    this.scoreValue,
  });

  LogicRule copyWith({
    String? id, String? questionId, LogicCondition? condition, String? targetValue,
    LogicAction? action, String? actionTargetId, int? scoreValue,
  }) {
    return LogicRule(
      id: id ?? this.id,
      questionId: questionId ?? this.questionId,
      condition: condition ?? this.condition,
      targetValue: targetValue ?? this.targetValue,
      action: action ?? this.action,
      actionTargetId: actionTargetId ?? this.actionTargetId,
      scoreValue: scoreValue ?? this.scoreValue,
    );
  }

  factory LogicRule.fromJson(Map<String, dynamic> json) {
    return LogicRule(
      id: json['id'] ?? const Uuid().v4(),
      questionId: json['questionId'] ?? '',
      condition: LogicCondition.values.firstWhere(
        (e) => e.name == json['condition'],
        orElse: () => LogicCondition.equals,
      ),
      targetValue: json['targetValue'] ?? '',
      action: LogicAction.values.firstWhere(
        (e) => e.name == json['action'],
        orElse: () => LogicAction.showQuestion,
      ),
      actionTargetId: json['actionTargetId'] ?? '',
      scoreValue: json['scoreValue'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionId': questionId,
      'condition': condition.name,
      'targetValue': targetValue,
      'action': action.name,
      'actionTargetId': actionTargetId,
      'scoreValue': scoreValue,
    };
  }
}

class QuestionOption {
  final String id;
  final String label;
  final String value;
  final Map<String, String> labelTranslations;

  QuestionOption({
    String? id,
    required this.label,
    required this.value,
    Map<String, String>? labelTranslations,
  })  : id = id ?? const Uuid().v4(),
        labelTranslations = labelTranslations ?? {};

  QuestionOption copyWith({
    String? id, String? label, String? value, Map<String, String>? labelTranslations,
  }) {
    return QuestionOption(
      id: id ?? this.id,
      label: label ?? this.label,
      value: value ?? this.value,
      labelTranslations: labelTranslations ?? Map.from(this.labelTranslations),
    );
  }

  factory QuestionOption.fromJson(Map<String, dynamic> json) {
    return QuestionOption(
      id: json['id'],
      label: json['label'] ?? '',
      value: json['value'] ?? '',
      labelTranslations: Map<String, String>.from(json['labelTranslations'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'value': value,
      'labelTranslations': labelTranslations,
    };
  }
}

class QuestionModel {
  final String id;
  final String title;
  final String description;
  final QuestionType type;
  final bool isRequired;
  final List<QuestionOption> options;
  final List<QuestionOption> matrixRows;
  final int? ratingScale;
  final List<LogicRule> logicRules;
  final Map<String, String> titleTranslations;
  final Map<String, String> descriptionTranslations;

  QuestionModel({
    String? id,
    this.title = '',
    this.description = '',
    required this.type,
    this.isRequired = false,
    List<QuestionOption>? options,
    List<QuestionOption>? matrixRows,
    this.ratingScale = 5,
    List<LogicRule>? logicRules,
    Map<String, String>? titleTranslations,
    Map<String, String>? descriptionTranslations,
  })  : id = id ?? const Uuid().v4(),
        options = options ?? [],
        matrixRows = matrixRows ?? [],
        logicRules = logicRules ?? [],
        titleTranslations = titleTranslations ?? {},
        descriptionTranslations = descriptionTranslations ?? {};

  QuestionModel copyWith({
    String? id, String? title, String? description, QuestionType? type, bool? isRequired,
    List<QuestionOption>? options, List<QuestionOption>? matrixRows, int? ratingScale,
    List<LogicRule>? logicRules, Map<String, String>? titleTranslations, Map<String, String>? descriptionTranslations,
  }) {
    return QuestionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      isRequired: isRequired ?? this.isRequired,
      options: options ?? List.from(this.options.map((e) => e.copyWith())),
      matrixRows: matrixRows ?? List.from(this.matrixRows.map((e) => e.copyWith())),
      ratingScale: ratingScale ?? this.ratingScale,
      logicRules: logicRules ?? List.from(this.logicRules.map((e) => e.copyWith())),
      titleTranslations: titleTranslations ?? Map.from(this.titleTranslations),
      descriptionTranslations: descriptionTranslations ?? Map.from(this.descriptionTranslations),
    );
  }

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    return QuestionModel(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      type: QuestionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => QuestionType.text,
      ),
      isRequired: json['isRequired'] ?? false,
      options: (json['options'] as List<dynamic>?)?.map((e) => QuestionOption.fromJson(e)).toList() ?? [],
      matrixRows: (json['matrixRows'] as List<dynamic>?)?.map((e) => QuestionOption.fromJson(e)).toList() ?? [],
      ratingScale: json['ratingScale'],
      logicRules: (json['logicRules'] as List<dynamic>?)?.map((e) => LogicRule.fromJson(e)).toList() ?? [],
      titleTranslations: Map<String, String>.from(json['titleTranslations'] ?? {}),
      descriptionTranslations: Map<String, String>.from(json['descriptionTranslations'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.name,
      'isRequired': isRequired,
      'options': options.map((e) => e.toJson()).toList(),
      'matrixRows': matrixRows.map((e) => e.toJson()).toList(),
      'ratingScale': ratingScale,
      'logicRules': logicRules.map((e) => e.toJson()).toList(),
      'titleTranslations': titleTranslations,
      'descriptionTranslations': descriptionTranslations,
    };
  }
}

class FormSectionModel {
  String id;
  String title;
  String description;
  List<QuestionModel> questions;

  FormSectionModel({
    String? id,
    this.title = 'Untitled Section',
    this.description = '',
    List<QuestionModel>? questions,
  })  : id = id ?? const Uuid().v4(),
        questions = questions ?? [];

  FormSectionModel copyWith({
    String? id, String? title, String? description, List<QuestionModel>? questions,
  }) {
    return FormSectionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      questions: questions ?? List.from(this.questions.map((e) => e.copyWith())),
    );
  }

  factory FormSectionModel.fromJson(Map<String, dynamic> json) {
    return FormSectionModel(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      questions: (json['questions'] as List<dynamic>?)?.map((e) => QuestionModel.fromJson(e)).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'questions': questions.map((e) => e.toJson()).toList(),
    };
  }
}

class FormModel {
  final String id;
  final String title;
  final String description;
  final List<FormSectionModel> sections;
  final String defaultLanguage;
  final List<String> supportedLanguages;
  final Map<String, String> titleTranslations;
  final Map<String, String> descriptionTranslations;
  final String? companyId;
  final DataStoreConfig dataStoreConfig;
  final bool isAppSheetMode;

  FormModel({
    String? id,
    this.title = 'Untitled Form',
    this.description = 'Form description goes here',
    List<FormSectionModel>? sections,
    this.defaultLanguage = 'en',
    List<String>? supportedLanguages,
    Map<String, String>? titleTranslations,
    Map<String, String>? descriptionTranslations,
    this.companyId,
    this.dataStoreConfig = const DataStoreConfig(),
    this.isAppSheetMode = true,
  })  : id = id ?? const Uuid().v4(),
        sections = sections ?? [FormSectionModel(title: 'Section 1')],
        supportedLanguages = supportedLanguages ?? ['en'],
        titleTranslations = titleTranslations ?? {},
        descriptionTranslations = descriptionTranslations ?? {};

  FormModel copyWith({
    String? id, String? title, String? description, List<FormSectionModel>? sections,
    String? defaultLanguage, List<String>? supportedLanguages,
    Map<String, String>? titleTranslations, Map<String, String>? descriptionTranslations,
    String? companyId, DataStoreConfig? dataStoreConfig, bool? isAppSheetMode,
  }) {
    return FormModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      sections: sections ?? List.from(this.sections.map((e) => e.copyWith())),
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      supportedLanguages: supportedLanguages ?? List.from(this.supportedLanguages),
      titleTranslations: titleTranslations ?? Map.from(this.titleTranslations),
      descriptionTranslations: descriptionTranslations ?? Map.from(this.descriptionTranslations),
      companyId: companyId ?? this.companyId,
      dataStoreConfig: dataStoreConfig ?? this.dataStoreConfig,
      isAppSheetMode: isAppSheetMode ?? this.isAppSheetMode,
    );
  }

  factory FormModel.fromJson(Map<String, dynamic> json) {
    return FormModel(
      id: json['id'],
      title: json['title'] ?? 'Untitled Form',
      description: json['description'] ?? '',
      sections: (json['sections'] as List<dynamic>?)?.map((e) => FormSectionModel.fromJson(e)).toList(),
      defaultLanguage: json['defaultLanguage'] ?? 'en',
      supportedLanguages: List<String>.from(json['supportedLanguages'] ?? ['en']),
      titleTranslations: Map<String, String>.from(json['titleTranslations'] ?? {}),
      descriptionTranslations: Map<String, String>.from(json['descriptionTranslations'] ?? {}),
      companyId: json['companyId'],
      dataStoreConfig: json['dataStoreConfig'] != null 
          ? DataStoreConfig.fromJson(json['dataStoreConfig']) 
          : const DataStoreConfig(),
      isAppSheetMode: json['isAppSheetMode'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'sections': sections.map((e) => e.toJson()).toList(),
      'defaultLanguage': defaultLanguage,
      'supportedLanguages': supportedLanguages,
      'titleTranslations': titleTranslations,
      'descriptionTranslations': descriptionTranslations,
      'companyId': companyId,
      'dataStoreConfig': dataStoreConfig.toJson(),
      'isAppSheetMode': isAppSheetMode,
    };
  }
}
