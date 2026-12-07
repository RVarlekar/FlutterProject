import 'package:flutter/foundation.dart';
import '../data/document_repository.dart';
import '../models/document.dart';
import '../services/notification_service.dart';

enum DocFilter { all, expiringSoon, expired }

class DocumentProvider extends ChangeNotifier {
  DocumentProvider(this._repo) {
    _load();
  }

  final DocumentRepository _repo;
  List<DocumentItem> _items = [];
  DocFilter _filter = DocFilter.all;
  String _query = '';
  bool _loading = false;

  List<DocumentItem> get items => _filtered();
  DocFilter get filter => _filter;
  String get query => _query;
  bool get loading => _loading;

  int get expiringSoonCount =>
      _items.where((d) => d.status == ExpiryStatus.soon || d.status == ExpiryStatus.critical).length;
  int get expiredCount =>
      _items.where((d) => d.status == ExpiryStatus.expired).length;

  Future<void> _load() async {
    _loading = true;
    notifyListeners();
    _items = await _repo.getAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> refresh() => _load();

  Future<void> add(DocumentItem doc) async {
    await _repo.add(doc);
    await NotificationService.scheduleFor(doc);
    await _load();
  }

  Future<void> update(DocumentItem doc) async {
    await _repo.update(doc);
    await NotificationService.scheduleFor(doc);
    await _load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await NotificationService.cancelFor(id);
    await _load();
  }

  Future<void> renew(DocumentItem doc, DateTime newExpiry, {DateTime? newIssue}) async {
    final updated = doc.copyWith(
      issueDate: newIssue ?? DateTime.now(),
      expiryDate: newExpiry,
    );
    await _repo.update(updated);
    await NotificationService.scheduleFor(updated);
    await _load();
  }

  Future<void> rescheduleAll() async {
    for (final d in _items) {
      await NotificationService.scheduleFor(d);
    }
  }

  void setFilter(DocFilter f) {
    _filter = f;
    notifyListeners();
  }

  void setQuery(String q) {
    _query = q.trim().toLowerCase();
    notifyListeners();
  }

  List<DocumentItem> _filtered() {
    Iterable<DocumentItem> it = _items;
    switch (_filter) {
      case DocFilter.expiringSoon:
        it = it.where((d) =>
            d.status == ExpiryStatus.soon || d.status == ExpiryStatus.critical);
        break;
      case DocFilter.expired:
        it = it.where((d) => d.status == ExpiryStatus.expired);
        break;
      case DocFilter.all:
        break;
    }
    if (_query.isNotEmpty) {
      it = it.where((d) =>
          d.title.toLowerCase().contains(_query) ||
          (d.documentNumber?.toLowerCase().contains(_query) ?? false) ||
          (d.holderName?.toLowerCase().contains(_query) ?? false));
    }
    return it.toList();
  }
}
