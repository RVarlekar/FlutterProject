import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'encryption_service.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> instance(EncryptionService enc) async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'docs_date_reminder.db');
    final password = await enc.getDatabasePassword();
    _db = await openDatabase(
      path,
      password: password,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE documents (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            holderName TEXT,
            documentNumber TEXT,
            issueDate TEXT,
            expiryDate TEXT NOT NULL,
            notes TEXT,
            reminderDaysBefore TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_expiry ON documents(expiryDate)');
      },
    );
    return _db!;
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
