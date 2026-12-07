import '../services/encryption_service.dart';
import 'document_repository.dart';
import 'repository_factory_stub.dart'
    if (dart.library.io) 'repository_factory_io.dart'
    if (dart.library.js_interop) 'repository_factory_web.dart' as impl;

Future<DocumentRepository> buildRepository(EncryptionService enc) =>
    impl.build(enc);
