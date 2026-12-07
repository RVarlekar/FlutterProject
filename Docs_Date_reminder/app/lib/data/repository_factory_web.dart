import '../services/encryption_service.dart';
import 'document_repository.dart';
import 'web_secure_repository.dart';

Future<DocumentRepository> build(EncryptionService enc) async =>
    WebSecureRepository();
