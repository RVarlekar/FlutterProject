import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

bool isSupported() => Platform.isAndroid || Platform.isIOS;

String? _tessParent;

Future<String> _ensureTessdata() async {
  if (_tessParent != null) return _tessParent!;
  final dir = await getApplicationSupportDirectory();
  final tessDir = Directory(p.join(dir.path, 'tessdata'));
  if (!await tessDir.exists()) await tessDir.create(recursive: true);
  final dest = File(p.join(tessDir.path, 'eng.traineddata'));
  if (!await dest.exists()) {
    final bytes = await rootBundle.load('assets/tessdata/eng.traineddata');
    await dest.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  }
  _tessParent = dir.path;
  return _tessParent!;
}

Future<String> runOcr(String imagePath) async {
  final parent = await _ensureTessdata();
  return FlutterTesseractOcr.extractText(
    imagePath,
    language: 'eng',
    args: {
      'psm': '4',
      'preserve_interword_spaces': '1',
      'tessdata': p.join(parent, 'tessdata'),
    },
  );
}

Future<String> runOcrBytes(List<int> bytes) async {
  final tmp = await getTemporaryDirectory();
  final f = File(p.join(tmp.path, 'ocr_input_${DateTime.now().millisecondsSinceEpoch}.png'));
  await f.writeAsBytes(bytes, flush: true);
  return runOcr(f.path);
}
