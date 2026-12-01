import 'dart:typed_data';

// Used on Android / iOS, where downloading through the browser doesn't apply.
void downloadPng(Uint8List bytes, String fileName) {
  throw UnsupportedError('Browser download is only available on the web.');
}
