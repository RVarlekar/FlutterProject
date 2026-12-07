import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ai/learning_store.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Reminders'),
          ListTile(
            title: const Text('Default reminder days before expiry'),
            subtitle: Text(
                settings.defaultReminderDays.map((d) => '$d').join(', ') +
                    ' days'),
            trailing: const Icon(Icons.edit),
            onTap: () => _editReminderDays(context, settings),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: const Text('Cancel all scheduled notifications'),
            onTap: () async {
              await NotificationService.cancelAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cancelled all reminders')),
                );
              }
            },
          ),
          const _SectionHeader('Appearance'),
          RadioListTile<ThemeMode>(
            title: const Text('System'),
            value: ThemeMode.system,
            groupValue: settings.themeMode,
            onChanged: (v) => settings.setThemeMode(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Light'),
            value: ThemeMode.light,
            groupValue: settings.themeMode,
            onChanged: (v) => settings.setThemeMode(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark'),
            value: ThemeMode.dark,
            groupValue: settings.themeMode,
            onChanged: (v) => settings.setThemeMode(v!),
          ),
          const _SectionHeader('AI / OCR'),
          FutureBuilder<int>(
            future: LearningStore().exampleCount,
            builder: (_, snap) => ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Learned OCR patterns'),
              subtitle: Text('${snap.data ?? 0} examples stored locally'),
              trailing: TextButton(
                onPressed: () async {
                  await LearningStore().clear();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Learning data cleared')),
                    );
                  }
                },
                child: const Text('Clear'),
              ),
            ),
          ),
          const _SectionHeader('Security'),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Full database encryption'),
            subtitle: Text(
                'SQLCipher AES-256 • Every field encrypted on disk • Key generated on-device, stored in Android Keystore (hardware-backed). No part of the key exists in app code.'),
            isThreeLine: true,
          ),
          const _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Document Date Reminder'),
            subtitle: Text('Version 1.0.0 • Offline & open-source'),
          ),
        ],
      ),
    );
  }

  Future<void> _editReminderDays(
      BuildContext context, SettingsService settings) async {
    final controller = TextEditingController(
        text: settings.defaultReminderDays.join(','));
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reminder days before expiry'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'e.g. 30,14,7,1',
            helperText: 'Comma-separated days',
          ),
          keyboardType: TextInputType.text,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (result == null) return;
    try {
      final days = result
          .split(',')
          .map((s) => int.parse(s.trim()))
          .where((d) => d >= 0)
          .toList()
        ..sort((a, b) => b.compareTo(a));
      if (days.isEmpty) throw const FormatException();
      await settings.setReminderDays(days);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid format. Use e.g. 30,7,1')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
