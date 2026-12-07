bool isSupported() => false;

Future<String> runOcr(String pathOrDataUrl) async =>
    throw UnsupportedError('OCR not supported on this platform.');

Future<String> runOcrBytes(List<int> bytes) async =>
    throw UnsupportedError('OCR not supported on this platform.');
