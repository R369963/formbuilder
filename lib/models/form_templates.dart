import 'form_models.dart';

class FormTemplates {
  static List<FormModel> get allTemplates => [
        _inventoryManagement(),
        _attendanceSystem(),
        _deliveryTracking(),
        _crm(),
        _employeeManagement(),
        _inspectionApp(),
        _fieldServiceApp(),
        _agricultureApp(),
        _surveyApp(),
        _auditApp(),
      ];

  static FormModel _inventoryManagement() {
    return FormModel(
      title: 'Inventory Management',
      description: 'Track stock levels, requests, and product details.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Stock Intake',
          description: 'Record new incoming stock.',
          questions: [
            QuestionModel(title: 'Item Name', type: QuestionType.text, isRequired: true),
            QuestionModel(title: 'Barcode/SKU', type: QuestionType.barcode, isRequired: true),
            QuestionModel(title: 'Quantity', type: QuestionType.number, isRequired: true),
            QuestionModel(title: 'Unit Price', type: QuestionType.price, isRequired: true),
            QuestionModel(title: 'Item Photo', type: QuestionType.photo),
          ],
        ),
        FormSectionModel(
          title: 'Restock Requests',
          description: 'Submit requests for low stock items.',
          questions: [
            QuestionModel(title: 'Item to Restock', type: QuestionType.dropdown, options: [
              QuestionOption(label: 'Raw Materials', value: 'raw'),
              QuestionOption(label: 'Finished Goods', value: 'finished'),
              QuestionOption(label: 'Packaging', value: 'packaging'),
            ]),
            QuestionModel(title: 'Requested Quantity', type: QuestionType.number),
            QuestionModel(title: 'Urgency', type: QuestionType.rating, ratingScale: 5),
          ],
        ),
      ],
    );
  }

  static FormModel _attendanceSystem() {
    return FormModel(
      title: 'Attendance System',
      description: 'Daily Check-in and Check-out for field workers.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Check In',
          description: 'Start of day check-in.',
          questions: [
            QuestionModel(title: 'Date', type: QuestionType.date, isRequired: true),
            QuestionModel(title: 'Time In', type: QuestionType.time, isRequired: true),
            QuestionModel(title: 'Current Location', type: QuestionType.location, isRequired: true),
            QuestionModel(title: 'Feeling well today?', type: QuestionType.yesNo),
          ],
        ),
        FormSectionModel(
          title: 'Check Out',
          description: 'End of day check-out.',
          questions: [
            QuestionModel(title: 'Time Out', type: QuestionType.time, isRequired: true),
            QuestionModel(title: 'Summary of Work', type: QuestionType.longText),
          ],
        ),
      ],
    );
  }

  static FormModel _deliveryTracking() {
    return FormModel(
      title: 'Delivery Tracking',
      description: 'Package status and delivery routing.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Dispatch',
          description: 'Scan package for dispatch.',
          questions: [
            QuestionModel(title: 'Tracking Barcode', type: QuestionType.barcode, isRequired: true),
            QuestionModel(title: 'Vehicle ID', type: QuestionType.text),
          ],
        ),
        FormSectionModel(
          title: 'Proof of Delivery',
          description: 'To be filled at destination.',
          questions: [
            QuestionModel(title: 'Delivery Location', type: QuestionType.location, isRequired: true),
            QuestionModel(title: 'Delivery Notes', type: QuestionType.longText),
            QuestionModel(title: 'Customer Signature', type: QuestionType.signature, isRequired: true),
          ],
        ),
      ],
    );
  }

  static FormModel _crm() {
    return FormModel(
      title: 'CRM / Lead Tracking',
      description: 'Client lead intake and deal tracking.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Lead Intake',
          description: 'Basic info for a new client lead.',
          questions: [
            QuestionModel(title: 'Client Name', type: QuestionType.text, isRequired: true),
            QuestionModel(title: 'Phone Number', type: QuestionType.phone, isRequired: true),
            QuestionModel(title: 'Email Address', type: QuestionType.email),
            QuestionModel(title: 'Company Website', type: QuestionType.url),
            QuestionModel(title: 'Lead Source', type: QuestionType.dropdown, options: [
              QuestionOption(label: 'Inbound', value: 'inbound'),
              QuestionOption(label: 'Outbound', value: 'outbound'),
              QuestionOption(label: 'Referral', value: 'referral'),
            ]),
          ],
        ),
        FormSectionModel(
          title: 'Deal Details',
          description: 'Specifics of the potential deal.',
          questions: [
            QuestionModel(title: 'Deal Value', type: QuestionType.price, isRequired: true),
            QuestionModel(title: 'Stage', type: QuestionType.dropdown, options: [
              QuestionOption(label: 'Prospecting', value: 'prospecting'),
              QuestionOption(label: 'Negotiation', value: 'negotiation'),
              QuestionOption(label: 'Closed Won', value: 'won'),
            ]),
          ],
        ),
      ],
    );
  }

  static FormModel _employeeManagement() {
    return FormModel(
      title: 'Employee Management',
      description: 'HR tool for onboarding and leave requests.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Onboarding',
          description: 'Document submission for new hires.',
          questions: [
            QuestionModel(title: 'Full Name', type: QuestionType.text, isRequired: true),
            QuestionModel(title: 'Start Date', type: QuestionType.date, isRequired: true),
            QuestionModel(title: 'ID/Passport Upload', type: QuestionType.fileUpload, isRequired: true),
            QuestionModel(title: 'Department', type: QuestionType.multipleChoice, options: [
              QuestionOption(label: 'Engineering', value: 'eng'),
              QuestionOption(label: 'Sales', value: 'sales'),
              QuestionOption(label: 'Marketing', value: 'mkt'),
            ]),
          ],
        ),
        FormSectionModel(
          title: 'Leave Requests',
          description: 'Apply for time off.',
          questions: [
            QuestionModel(title: 'Leave Start Date', type: QuestionType.date, isRequired: true),
            QuestionModel(title: 'Leave End Date', type: QuestionType.date, isRequired: true),
            QuestionModel(title: 'Reason', type: QuestionType.longText),
          ],
        ),
      ],
    );
  }

  static FormModel _inspectionApp() {
    return FormModel(
      title: 'Inspection & Audit',
      description: 'Safety audit and equipment check.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Equipment Check',
          description: 'Verify machinery status.',
          questions: [
            QuestionModel(title: 'Equipment ID', type: QuestionType.text, isRequired: true),
            QuestionModel(title: 'Is it functional?', type: QuestionType.yesNo, isRequired: true),
            QuestionModel(title: 'Damage Photo', type: QuestionType.photo),
          ],
        ),
        FormSectionModel(
          title: 'Safety Audit',
          description: 'General safety compliance.',
          questions: [
            QuestionModel(title: 'Observation Notes', type: QuestionType.longText),
            QuestionModel(title: 'Inspector Signature', type: QuestionType.signature, isRequired: true),
          ],
        ),
      ],
    );
  }

  static FormModel _fieldServiceApp() {
    return FormModel(
      title: 'Field Service',
      description: 'Job dispatch and resolution app.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Job Dispatch',
          description: 'Details of the service call.',
          questions: [
            QuestionModel(title: 'Job ID', type: QuestionType.text, isRequired: true),
            QuestionModel(title: 'Client Location', type: QuestionType.location, isRequired: true),
            QuestionModel(title: 'Scheduled Time', type: QuestionType.time),
          ],
        ),
        FormSectionModel(
          title: 'Resolution',
          description: 'Completion of the service.',
          questions: [
            QuestionModel(title: 'Resolution Notes', type: QuestionType.longText),
            QuestionModel(title: 'Completed Work Photo', type: QuestionType.photo),
            QuestionModel(title: 'Customer Satisfaction', type: QuestionType.rating, ratingScale: 5),
          ],
        ),
      ],
    );
  }

  static FormModel _agricultureApp() {
    return FormModel(
      title: 'Agriculture App',
      description: 'Crop yield and soil survey tracking.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Field Survey',
          description: 'Details about the plot.',
          questions: [
            QuestionModel(title: 'Plot Location', type: QuestionType.location, isRequired: true),
            QuestionModel(title: 'Crop Type', type: QuestionType.multipleChoice, options: [
              QuestionOption(label: 'Wheat', value: 'wheat'),
              QuestionOption(label: 'Corn', value: 'corn'),
              QuestionOption(label: 'Soybean', value: 'soybean'),
            ]),
            QuestionModel(title: 'Soil pH Level', type: QuestionType.decimal),
          ],
        ),
        FormSectionModel(
          title: 'Yield Estimation',
          description: 'Estimating the upcoming harvest.',
          questions: [
            QuestionModel(title: 'Estimated Tonnage', type: QuestionType.decimal, isRequired: true),
            QuestionModel(title: 'Field Notes', type: QuestionType.longText),
          ],
        ),
      ],
    );
  }

  static FormModel _surveyApp() {
    return FormModel(
      title: 'Survey Platform',
      description: 'Multi-tenant customer opinion survey.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Demographics',
          description: 'Basic information.',
          questions: [
            QuestionModel(title: 'Age Group', type: QuestionType.dropdown, options: [
              QuestionOption(label: '18-24', value: '18-24'),
              QuestionOption(label: '25-34', value: '25-34'),
              QuestionOption(label: '35+', value: '35+'),
            ]),
          ],
        ),
        FormSectionModel(
          title: 'Feedback',
          description: 'Tell us what you think.',
          questions: [
            QuestionModel(title: 'How likely are you to recommend us?', type: QuestionType.opinionScale),
            QuestionModel(title: 'Overall Satisfaction', type: QuestionType.rating, ratingScale: 5),
          ],
        ),
      ],
    );
  }

  static FormModel _auditApp() {
    return FormModel(
      title: 'Audit & Compliance',
      description: 'Regulatory financial and compliance audit.',
      isAppSheetMode: true,
      sections: [
        FormSectionModel(
          title: 'Financial Metrics',
          description: 'Key performance indicators.',
          questions: [
            QuestionModel(title: 'Revenue Variance', type: QuestionType.decimal),
            QuestionModel(title: 'Compliance Percentage', type: QuestionType.percent, isRequired: true),
          ],
        ),
        FormSectionModel(
          title: 'Risk Assessment',
          description: 'Evaluate potential risks.',
          questions: [
            QuestionModel(title: 'Risk Matrix', type: QuestionType.matrix, matrixRows: [
              QuestionOption(label: 'Operational Risk', value: 'op_risk'),
              QuestionOption(label: 'Financial Risk', value: 'fin_risk'),
            ], options: [
              QuestionOption(label: 'Low', value: 'low'),
              QuestionOption(label: 'Medium', value: 'medium'),
              QuestionOption(label: 'High', value: 'high'),
            ]),
            QuestionModel(title: 'Auditor Signature', type: QuestionType.signature, isRequired: true),
          ],
        ),
      ],
    );
  }
}
