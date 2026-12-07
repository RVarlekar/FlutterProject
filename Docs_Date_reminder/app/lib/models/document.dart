import 'package:uuid/uuid.dart';

enum DocumentType {
  passport,
  drivingLicense,
  panCard,
  aadhaar,
  voterId,
  insurance,
  vehicleRc,
  pollutionCert,
  visa,
  custom,
}

extension DocumentTypeX on DocumentType {
  String get label {
    switch (this) {
      case DocumentType.passport:
        return 'Passport';
      case DocumentType.drivingLicense:
        return 'Driving License';
      case DocumentType.panCard:
        return 'PAN Card';
      case DocumentType.aadhaar:
        return 'Aadhaar';
      case DocumentType.voterId:
        return 'Voter ID';
      case DocumentType.insurance:
        return 'Insurance';
      case DocumentType.vehicleRc:
        return 'Vehicle RC';
      case DocumentType.pollutionCert:
        return 'Pollution Cert';
      case DocumentType.visa:
        return 'Visa';
      case DocumentType.custom:
        return 'Other';
    }
  }
}

class DocumentItem {
  final String id;
  final String title;
  final DocumentType type;
  final String? holderName;
  final String? documentNumber;
  final DateTime? issueDate;
  final DateTime expiryDate;
  final String? notes;
  final List<int> reminderDaysBefore;
  final DateTime createdAt;
  final DateTime updatedAt;

  DocumentItem({
    String? id,
    required this.title,
    required this.type,
    this.holderName,
    this.documentNumber,
    this.issueDate,
    required this.expiryDate,
    this.notes,
    this.reminderDaysBefore = const [30, 7, 1],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get daysUntilExpiry {
    final today = DateTime.now();
    final t = DateTime(today.year, today.month, today.day);
    final e = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return e.difference(t).inDays;
  }

  ExpiryStatus get status {
    final d = daysUntilExpiry;
    if (d < 0) return ExpiryStatus.expired;
    if (d <= 7) return ExpiryStatus.critical;
    if (d <= 30) return ExpiryStatus.soon;
    return ExpiryStatus.ok;
  }

  DocumentItem copyWith({
    String? title,
    DocumentType? type,
    String? holderName,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    List<int>? reminderDaysBefore,
  }) {
    return DocumentItem(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      holderName: holderName ?? this.holderName,
      documentNumber: documentNumber ?? this.documentNumber,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      notes: notes ?? this.notes,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'type': type.name,
        'holderName': holderName,
        'documentNumber': documentNumber,
        'issueDate': issueDate?.toIso8601String(),
        'expiryDate': expiryDate.toIso8601String(),
        'notes': notes,
        'reminderDaysBefore': reminderDaysBefore.join(','),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory DocumentItem.fromMap(Map<String, dynamic> m) => DocumentItem(
        id: m['id'] as String,
        title: m['title'] as String,
        type: DocumentType.values.firstWhere((e) => e.name == m['type'],
            orElse: () => DocumentType.custom),
        holderName: m['holderName'] as String?,
        documentNumber: m['documentNumber'] as String?,
        issueDate: m['issueDate'] != null
            ? DateTime.parse(m['issueDate'] as String)
            : null,
        expiryDate: DateTime.parse(m['expiryDate'] as String),
        notes: m['notes'] as String?,
        reminderDaysBefore: (m['reminderDaysBefore'] as String?)
                ?.split(',')
                .where((s) => s.isNotEmpty)
                .map(int.parse)
                .toList() ??
            const [30, 7, 1],
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );
}

enum ExpiryStatus { ok, soon, critical, expired }
