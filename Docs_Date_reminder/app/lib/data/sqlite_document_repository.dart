import '../models/document.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import 'document_repository.dart';

class SqliteDocumentRepository implements DocumentRepository {
  SqliteDocumentRepository(this._enc);
  final EncryptionService _enc;

  @override
  Future<List<DocumentItem>> getAll() async {
    final db = await DatabaseService.instance(_enc);
    final rows = await db.query('documents', orderBy: 'expiryDate ASC');
    return rows.map(DocumentItem.fromMap).toList();
  }

  @override
  Future<DocumentItem?> getById(String id) async {
    final db = await DatabaseService.instance(_enc);
    final rows = await db.query('documents', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return DocumentItem.fromMap(rows.first);
  }

  @override
  Future<void> add(DocumentItem doc) async {
    final db = await DatabaseService.instance(_enc);
    await db.insert('documents', doc.toMap());
  }

  @override
  Future<void> update(DocumentItem doc) async {
    final db = await DatabaseService.instance(_enc);
    await db.update('documents', doc.toMap(),
        where: 'id = ?', whereArgs: [doc.id]);
  }

  @override
  Future<void> delete(String id) async {
    final db = await DatabaseService.instance(_enc);
    await db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }
}
