import '../services/encryption_service.dart';
import 'document_repository.dart';
import 'sqlite_document_repository.dart';

Future<DocumentRepository> build(EncryptionService enc) async =>
    SqliteDocumentRepository(enc);
