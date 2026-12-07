import '../models/document.dart';

abstract class DocumentRepository {
  Future<List<DocumentItem>> getAll();
  Future<DocumentItem?> getById(String id);
  Future<void> add(DocumentItem doc);
  Future<void> update(DocumentItem doc);
  Future<void> delete(String id);
}

class InMemoryDocumentRepository implements DocumentRepository {
  final Map<String, DocumentItem> _store = {};

  InMemoryDocumentRepository() {
    final now = DateTime.now();
    for (final d in [
      DocumentItem(
        title: 'My Passport',
        type: DocumentType.passport,
        documentNumber: 'P1234567',
        expiryDate: now.add(const Duration(days: 45)),
      ),
      DocumentItem(
        title: 'Driving License',
        type: DocumentType.drivingLicense,
        expiryDate: now.add(const Duration(days: 5)),
      ),
      DocumentItem(
        title: 'Car Insurance',
        type: DocumentType.insurance,
        expiryDate: now.subtract(const Duration(days: 3)),
      ),
    ]) {
      _store[d.id] = d;
    }
  }

  @override
  Future<List<DocumentItem>> getAll() async {
    final list = _store.values.toList();
    list.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return list;
  }

  @override
  Future<DocumentItem?> getById(String id) async => _store[id];

  @override
  Future<void> add(DocumentItem doc) async => _store[doc.id] = doc;

  @override
  Future<void> update(DocumentItem doc) async => _store[doc.id] = doc;

  @override
  Future<void> delete(String id) async => _store.remove(id);
}
