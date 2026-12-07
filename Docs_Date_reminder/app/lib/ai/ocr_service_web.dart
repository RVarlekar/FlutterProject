import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

@JS('runOcr')
external JSPromise<JSString?> _runOcrJs(JSString imageDataUrl);

bool isSupported() => true;

Future<String> runOcr(String dataUrl) async {
  final result = await _runOcrJs(dataUrl.toJS).toDart;
  final text = result?.toDart ?? '';
  if (text.startsWith('OCR_ERROR:')) {
    throw Exception(text.substring('OCR_ERROR:'.length));
  }
  return text;
}

Future<String> runOcrBytes(List<int> bytes) async {
  final b64 = base64Encode(bytes);
  return runOcr('data:image/png;base64,$b64');
}
