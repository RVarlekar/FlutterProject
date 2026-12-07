import '../models/document.dart';

class ExtractedFields {
  String? title;
  DocumentType? type;
  String? holderName;
  String? documentNumber;
  DateTime? issueDate;
  DateTime? expiryDate;
  String? notes;
  Map<String, double> confidence = {};
  String rawText = '';

  bool get hasAny =>
      title != null ||
      holderName != null ||
      documentNumber != null ||
      issueDate != null ||
      expiryDate != null;
}

class FieldExtractor {
  static final Map<DocumentType, List<RegExp>> _typeKeywords = {
    DocumentType.passport: [
      RegExp(r'\bpassport\b', caseSensitive: false),
      RegExp(r'republic of', caseSensitive: false),
    ],
    DocumentType.drivingLicense: [
      RegExp(r'driving\s*licen[cs]e', caseSensitive: false),
      RegExp(r'\bDL\s*No\b', caseSensitive: false),
    ],
    DocumentType.aadhaar: [
      RegExp(r'\baadhaar\b', caseSensitive: false),
      RegExp(r'unique identification', caseSensitive: false),
      RegExp(r'UIDAI', caseSensitive: false),
    ],
    DocumentType.panCard: [
      RegExp(r'permanent account number', caseSensitive: false),
      RegExp(r'\bPAN\b', caseSensitive: false),
      RegExp(r'income tax', caseSensitive: false),
    ],
    DocumentType.voterId: [
      RegExp(r'election commission', caseSensitive: false),
      RegExp(r'voter', caseSensitive: false),
      RegExp(r'EPIC', caseSensitive: false),
    ],
    DocumentType.insurance: [
      RegExp(r'\binsurance\b', caseSensitive: false),
      RegExp(r'policy\s*number', caseSensitive: false),
      RegExp(r'premium', caseSensitive: false),
    ],
    DocumentType.vehicleRc: [
      RegExp(r'registration certificate', caseSensitive: false),
      RegExp(r'\bRC\s*book\b', caseSensitive: false),
    ],
    DocumentType.pollutionCert: [
      RegExp(r'pollution', caseSensitive: false),
      RegExp(r'\bPUC\b', caseSensitive: false),
    ],
    DocumentType.visa: [
      RegExp(r'\bvisa\b', caseSensitive: false),
    ],
  };

  static final Map<DocumentType, RegExp> _docNumberPattern = {
    DocumentType.passport: RegExp(r'\b[A-PR-WY][1-9]\d{6}\b'),
    DocumentType.panCard: RegExp(r'\b[A-Z]{5}[0-9]{4}[A-Z]\b'),
    DocumentType.aadhaar: RegExp(r'\b\d{4}\s?\d{4}\s?\d{4}\b'),
    DocumentType.voterId: RegExp(r'\b[A-Z]{3}[0-9]{7}\b'),
  };

  static final List<RegExp> _datePatterns = [
    RegExp(r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})'),
    RegExp(r'(\d{1,2})\s*([A-Za-z]{3,9})\s*(\d{2,4})'),
    RegExp(r'([A-Za-z]{3,9})\s*(\d{1,2}),?\s*(\d{2,4})'),
    RegExp(r'(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})'),
  ];

  static const _monthMap = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'sept': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    'january': 1, 'february': 2, 'march': 3, 'april': 4, 'june': 6,
    'july': 7, 'august': 8, 'september': 9, 'october': 10, 'november': 11, 'december': 12,
  };

  ExtractedFields extract(String text) {
    final out = ExtractedFields()..rawText = text;
    out.type = _detectType(text);
    if (out.type != null) {
      out.title = out.type!.label;
      out.confidence['type'] = 0.85;
    } else {
      final guess = _guessTitle(text);
      if (guess != null) {
        out.title = guess;
        out.confidence['title'] = 0.4;
      }
    }
    out.documentNumber = _extractDocNumber(text, out.type);
    if (out.documentNumber != null) out.confidence['documentNumber'] = 0.9;

    final dates = _extractDates(text);
    if (dates.isNotEmpty) {
      _assignDates(text, dates, out);
    }

    out.holderName = _extractName(text);
    if (out.holderName != null) out.confidence['holderName'] = 0.55;

    final preview = _cleanText(text);
    if (preview.isNotEmpty) out.notes = preview;

    return out;
  }

  String? _guessTitle(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.length >= 4 && l.length <= 60)
        .where((l) => RegExp(r'[A-Za-z]').hasMatch(l))
        .toList();
    if (lines.isEmpty) return null;
    lines.sort((a, b) {
      final aUpper = a == a.toUpperCase() ? 1 : 0;
      final bUpper = b == b.toUpperCase() ? 1 : 0;
      if (aUpper != bUpper) return bUpper - aUpper;
      return b.length - a.length;
    });
    final picked = lines.first;
    return picked
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? w
            : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  String _cleanText(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final cleaned = lines.join('\n');
    return cleaned.length > 1000 ? cleaned.substring(0, 1000) : cleaned;
  }

  DocumentType? _detectType(String text) {
    int bestScore = 0;
    DocumentType? best;
    for (final entry in _typeKeywords.entries) {
      final score = entry.value.where((re) => re.hasMatch(text)).length;
      if (score > bestScore) {
        bestScore = score;
        best = entry.key;
      }
    }
    return best;
  }

  String? _extractDocNumber(String text, DocumentType? type) {
    if (type != null && _docNumberPattern.containsKey(type)) {
      final m = _docNumberPattern[type]!.firstMatch(text);
      if (m != null) return m.group(0)!.trim();
    }
    for (final re in _docNumberPattern.values) {
      final m = re.firstMatch(text);
      if (m != null) return m.group(0)!.trim();
    }
    return null;
  }

  List<({DateTime date, int offset, String raw})> _extractDates(String text) {
    final results = <({DateTime date, int offset, String raw})>[];
    for (final re in _datePatterns) {
      for (final m in re.allMatches(text)) {
        final d = _parseDate(m);
        if (d != null) {
          results.add((date: d, offset: m.start, raw: m.group(0)!));
        }
      }
    }
    results.sort((a, b) => a.offset.compareTo(b.offset));
    return results;
  }

  DateTime? _parseDate(RegExpMatch m) {
    try {
      final g1 = m.group(1)!;
      final g2 = m.group(2)!;
      final g3 = m.group(3)!;
      int? day, month, year;

      if (RegExp(r'^\d+$').hasMatch(g1) && RegExp(r'^[A-Za-z]+$').hasMatch(g2)) {
        day = int.parse(g1);
        month = _monthMap[g2.toLowerCase()];
        year = int.parse(g3);
      } else if (RegExp(r'^[A-Za-z]+$').hasMatch(g1)) {
        month = _monthMap[g1.toLowerCase()];
        day = int.parse(g2);
        year = int.parse(g3);
      } else if (g1.length == 4) {
        year = int.parse(g1);
        month = int.parse(g2);
        day = int.parse(g3);
      } else {
        day = int.parse(g1);
        month = int.parse(g2);
        year = int.parse(g3);
      }

      if (month == null || day == null || year == null) return null;
      if (year < 100) year += (year < 50 ? 2000 : 1900);
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }

  void _assignDates(
    String text,
    List<({DateTime date, int offset, String raw})> dates,
    ExtractedFields out,
  ) {
    final lower = text.toLowerCase();
    final expiryKeywords = ['expir', 'valid until', 'valid till', 'valid upto', 'date of expiry'];
    final issueKeywords = ['issue', 'date of issue', 'doi'];

    for (final d in dates) {
      final before = lower.substring(
          (d.offset - 40).clamp(0, lower.length), d.offset);
      if (out.expiryDate == null && expiryKeywords.any(before.contains)) {
        out.expiryDate = d.date;
        out.confidence['expiryDate'] = 0.9;
      } else if (out.issueDate == null && issueKeywords.any(before.contains)) {
        out.issueDate = d.date;
        out.confidence['issueDate'] = 0.85;
      }
    }

    if (out.expiryDate == null || out.issueDate == null) {
      final today = DateTime.now();
      final future = dates.where((d) => d.date.isAfter(today)).toList();
      final past = dates.where((d) => d.date.isBefore(today)).toList();
      if (out.expiryDate == null && future.isNotEmpty) {
        out.expiryDate = future.first.date;
        out.confidence['expiryDate'] = 0.5;
      }
      if (out.issueDate == null && past.isNotEmpty) {
        past.sort((a, b) => b.date.compareTo(a.date));
        out.issueDate = past.first.date;
        out.confidence['issueDate'] = 0.4;
      }
    }
  }

  String? _extractName(String text) {
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (RegExp(r'\bname\b', caseSensitive: false).hasMatch(line)) {
        final m = RegExp(r'name[:\s]+(.+)', caseSensitive: false).firstMatch(line);
        if (m != null && m.group(1)!.trim().isNotEmpty) {
          return _titleCase(m.group(1)!.trim());
        }
        if (i + 1 < lines.length && lines[i + 1].trim().isNotEmpty) {
          return _titleCase(lines[i + 1].trim());
        }
      }
    }
    return null;
  }

  String _titleCase(String s) => s
      .split(RegExp(r'\s+'))
      .map((w) =>
          w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}
