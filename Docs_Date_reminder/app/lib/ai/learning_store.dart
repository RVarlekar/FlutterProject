import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class LearnedExample {
  final String tokenContext;
  final String fieldName;
  final String value;
  final DateTime learnedAt;

  LearnedExample({
    required this.tokenContext,
    required this.fieldName,
    required this.value,
    required this.learnedAt,
  });

  Map<String, dynamic> toJson() => {
        'tokenContext': tokenContext,
        'fieldName': fieldName,
        'value': value,
        'learnedAt': learnedAt.toIso8601String(),
      };

  factory LearnedExample.fromJson(Map<String, dynamic> j) => LearnedExample(
        tokenContext: j['tokenContext'] as String,
        fieldName: j['fieldName'] as String,
        value: j['value'] as String,
        learnedAt: DateTime.parse(j['learnedAt'] as String),
      );
}

class LearningStore {
  static const _key = 'ocr_learned_examples_v1';
  List<LearnedExample> _cache = [];
  bool _loaded = false;

  Future<List<LearnedExample>> _all() async {
    if (_loaded) return _cache;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _cache = list.map(LearnedExample.fromJson).toList();
    }
    _loaded = true;
    return _cache;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key,
        jsonEncode(_cache.map((e) => e.toJson()).toList()));
  }

  Future<void> record({
    required String rawText,
    required Map<String, String> corrections,
  }) async {
    await _all();
    for (final entry in corrections.entries) {
      final ctx = _findContext(rawText, entry.value);
      if (ctx != null && ctx.isNotEmpty) {
        _cache.add(LearnedExample(
          tokenContext: ctx,
          fieldName: entry.key,
          value: entry.value,
          learnedAt: DateTime.now(),
        ));
      }
    }
    if (_cache.length > 500) {
      _cache = _cache.sublist(_cache.length - 500);
    }
    await _save();
  }

  String? _findContext(String text, String value) {
    final idx = text.indexOf(value);
    if (idx < 0) return null;
    final start = (idx - 30).clamp(0, text.length);
    return text.substring(start, idx).trim();
  }

  Future<Map<String, String>> suggest(String rawText) async {
    final all = await _all();
    final suggestions = <String, String>{};
    for (final ex in all.reversed) {
      if (suggestions.containsKey(ex.fieldName)) continue;
      if (ex.tokenContext.isEmpty) continue;
      if (rawText.contains(ex.tokenContext)) {
        final ctxIdx = rawText.indexOf(ex.tokenContext);
        final after = rawText.substring(ctxIdx + ex.tokenContext.length);
        final firstLine = after.split('\n').first.trim();
        if (firstLine.isNotEmpty) {
          suggestions[ex.fieldName] = firstLine;
        }
      }
    }
    return suggestions;
  }

  Future<int> get exampleCount async {
    final all = await _all();
    return all.length;
  }

  Future<void> clear() async {
    _cache = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
