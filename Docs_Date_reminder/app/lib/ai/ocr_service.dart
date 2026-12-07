import 'field_extractor.dart';
import 'ocr_service_stub.dart'
    if (dart.library.io) 'ocr_service_mobile.dart'
    if (dart.library.js_interop) 'ocr_service_web.dart' as impl;

class OcrResult {
  final String rawText;
  final ExtractedFields fields;
  OcrResult(this.rawText, this.fields);
}

class OcrService {
  final FieldExtractor _extractor = FieldExtractor();

  bool get isSupported => impl.isSupported();

  Future<OcrResult> scanImage(String pathOrDataUrl) async {
    final text = await impl.runOcr(pathOrDataUrl);
    return OcrResult(text, _extractor.extract(text));
  }

  Future<OcrResult> scanBytes(List<int> bytes) async {
    final text = await impl.runOcrBytes(bytes);
    return OcrResult(text, _extractor.extract(text));
  }
}
