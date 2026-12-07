import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/document_repository.dart' show DocumentRepository;
import 'data/repository_factory.dart';
import 'screens/home_screen.dart';
import 'services/encryption_service.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'state/document_provider.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await NotificationService.init();
  }
  final settings = SettingsService();
  await settings.load();
  final repo = await buildRepository(EncryptionService());
  runApp(DocsDateReminderApp(settings: settings, repo: repo));
}

class DocsDateReminderApp extends StatelessWidget {
  const DocsDateReminderApp({
    super.key,
    required this.settings,
    required this.repo,
  });
  final SettingsService settings;
  final DocumentRepository repo;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(
          create: (_) => DocumentProvider(repo),
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (_, s, __) => MaterialApp(
          title: 'Document Reminders',
          debugShowCheckedModeBanner: false,
          themeMode: s.themeMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
