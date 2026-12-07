import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static const _kReminderDays = 'reminder_days_csv';
  static const _kThemeMode = 'theme_mode';

  List<int> _reminderDays = const [30, 7, 1];
  ThemeMode _themeMode = ThemeMode.system;

  List<int> get defaultReminderDays => _reminderDays;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final csv = prefs.getString(_kReminderDays);
    if (csv != null && csv.isNotEmpty) {
      _reminderDays = csv.split(',').map(int.parse).toList();
    }
    final mode = prefs.getString(_kThemeMode);
    if (mode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (e) => e.name == mode,
        orElse: () => ThemeMode.system,
      );
    }
    notifyListeners();
  }

  Future<void> setReminderDays(List<int> days) async {
    _reminderDays = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kReminderDays, days.join(','));
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, mode.name);
    notifyListeners();
  }
}
