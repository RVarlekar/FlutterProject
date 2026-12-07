import 'dart:convert';
import 'dart:js_interop';
import '../models/document.dart';
import 'document_repository.dart';

@JS('secureDb.getAll')
external JSPromise<JSString> _getAllJs();

@JS('secureDb.put')
external JSPromise<JSAny?> _putJs(JSString id, JSString json);

@JS('secureDb.remove')
external JSPromise<JSAny?> _removeJs(JSString id);

class WebSecureRepository implements DocumentRepository {
  @override
  Future<List<DocumentItem>> getAll() async {
    final jsonStr = (await _getAllJs().toDart).toDart;
    final list = (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
    final docs = list.map(DocumentItem.fromMap).toList();
    docs.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return docs;
  }

  @override
  Future<DocumentItem?> getById(String id) async {
    final all = await getAll();
    try {
      return all.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> add(DocumentItem doc) async {
    await _putJs(doc.id.toJS, jsonEncode(doc.toMap()).toJS).toDart;
  }

  @override
  Future<void> update(DocumentItem doc) async {
    await _putJs(doc.id.toJS, jsonEncode(doc.toMap()).toJS).toDart;
  }

  @override
  Future<void> delete(String id) async {
    await _removeJs(id.toJS).toDart;
  }
}
