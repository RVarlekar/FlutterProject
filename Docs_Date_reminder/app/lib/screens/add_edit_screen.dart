import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../ai/learning_store.dart';
import '../ai/ocr_service.dart';
import '../models/document.dart';
import '../services/settings_service.dart';
import '../state/document_provider.dart';
import '../utils/date_utils.dart';

class AddEditScreen extends StatefulWidget {
  const AddEditScreen({super.key, this.existing});
  final DocumentItem? existing;

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _title;
  late TextEditingController _holder;
  late TextEditingController _docNum;
  late TextEditingController _notes;
  late DocumentType _type;
  DateTime? _issue;
  DateTime? _expiry;
  bool _scanning = false;
  String? _lastRawOcrText;
  final OcrService _ocr = OcrService();
  final LearningStore _learn = LearningStore();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _holder = TextEditingController(text: e?.holderName ?? '');
    _docNum = TextEditingController(text: e?.documentNumber ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _type = e?.type ?? DocumentType.passport;
    _issue = e?.issueDate;
    _expiry = e?.expiryDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _holder.dispose();
    _docNum.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool issue) async {
    final initial = (issue ? _issue : _expiry) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (issue) {
          _issue = picked;
        } else {
          _expiry = picked;
        }
      });
    }
  }

  Future<void> _scan(ImageSource source) async {
    if (!_ocr.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('OCR not supported on this platform.'),
      ));
      return;
    }
    setState(() => _scanning = true);
    try {
      OcrResult result;
      if (kIsWeb) {
        final res = await FilePicker.platform.pickFiles(
          type: FileType.image,
          withData: true,
        );
        if (res == null || res.files.isEmpty) {
          setState(() => _scanning = false);
          return;
        }
        final bytes = res.files.single.bytes;
        if (bytes == null) {
          setState(() => _scanning = false);
          return;
        }
        result = await _ocr.scanBytes(bytes);
      } else {
        final picker = ImagePicker();
        final file =
            await picker.pickImage(source: source, imageQuality: 90);
        if (file == null) {
          setState(() => _scanning = false);
          return;
        }
        result = await _ocr.scanImage(file.path);
      }
      _lastRawOcrText = result.rawText;
      final suggestions = await _learn.suggest(result.rawText);
      setState(() {
        final f = result.fields;
        if (f.title != null && _title.text.isEmpty) _title.text = f.title!;
        if (f.type != null) _type = f.type!;
        if (f.holderName != null && _holder.text.isEmpty) {
          _holder.text = suggestions['holderName'] ?? f.holderName!;
        }
        if (f.documentNumber != null && _docNum.text.isEmpty) {
          _docNum.text = suggestions['documentNumber'] ?? f.documentNumber!;
        }
        if (f.issueDate != null) _issue = f.issueDate;
        if (f.expiryDate != null) _expiry = f.expiryDate;
        if (_notes.text.isEmpty && (f.notes ?? '').isNotEmpty) {
          _notes.text = f.notes!;
        }
      });
      if (mounted) {
        if (result.fields.hasAny) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Auto-filled from scan. Please review.'),
          ));
        } else {
          _showOcrPreview(result.rawText);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Scan failed: $e'),
        ));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _showOcrPreview(String raw) {
    final preview = raw.trim().isEmpty
        ? '(OCR returned no text — the image may be too blurry, low contrast, or rotated.)'
        : raw.trim();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan result'),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'No structured fields detected, but here is the raw text OCR extracted. You can use it as notes or copy parts into the form.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    preview,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (raw.trim().isNotEmpty)
            FilledButton(
              onPressed: () {
                setState(() {
                  if (_notes.text.isEmpty) _notes.text = raw.trim();
                });
                Navigator.pop(ctx);
              },
              child: const Text('Use as Notes'),
            ),
        ],
      ),
    );
  }

  void _showScanSheet() {
    if (kIsWeb) {
      _scan(ImageSource.gallery);
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _scan(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pick from gallery'),
              onTap: () {
                Navigator.pop(context);
                _scan(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_expiry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expiry date is required')),
      );
      return;
    }
    final prov = context.read<DocumentProvider>();
    final e = widget.existing;
    if (_lastRawOcrText != null) {
      await _learn.record(rawText: _lastRawOcrText!, corrections: {
        if (_holder.text.trim().isNotEmpty) 'holderName': _holder.text.trim(),
        if (_docNum.text.trim().isNotEmpty) 'documentNumber': _docNum.text.trim(),
      });
    }
    if (e == null) {
      final defaults =
          context.read<SettingsService>().defaultReminderDays;
      await prov.add(DocumentItem(
        title: _title.text.trim(),
        type: _type,
        holderName: _holder.text.trim().isEmpty ? null : _holder.text.trim(),
        documentNumber:
            _docNum.text.trim().isEmpty ? null : _docNum.text.trim(),
        issueDate: _issue,
        expiryDate: _expiry!,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        reminderDaysBefore: defaults,
      ));
    } else {
      await prov.update(e.copyWith(
        title: _title.text.trim(),
        type: _type,
        holderName: _holder.text.trim(),
        documentNumber: _docNum.text.trim(),
        issueDate: _issue,
        expiryDate: _expiry!,
        notes: _notes.text.trim(),
      ));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Document' : 'Add Document')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!isEdit) ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: ListTile(
                  leading: _scanning
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.document_scanner),
                  title: const Text('Scan document'),
                  subtitle: const Text(
                      'Camera or gallery — auto-fills fields using on-device OCR'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _scanning ? null : _showScanSheet,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<DocumentType>(
              value: _type,
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
              items: DocumentType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _holder,
              decoration: const InputDecoration(
                labelText: 'Holder Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _docNum,
              decoration: const InputDecoration(
                labelText: 'Document Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _DateField(
              label: 'Issue Date',
              value: _issue,
              onTap: () => _pickDate(true),
              onClear: () => setState(() => _issue = null),
            ),
            const SizedBox(height: 12),
            _DateField(
              label: 'Expiry Date *',
              value: _expiry,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(isEdit ? 'Save Changes' : 'Add Document'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: value != null && onClear != null
              ? IconButton(icon: const Icon(Icons.clear), onPressed: onClear)
              : const Icon(Icons.calendar_today),
        ),
        child: Text(value == null ? 'Select date' : formatDate(value)),
      ),
    );
  }
}
