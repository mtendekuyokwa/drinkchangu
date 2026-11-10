import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Sends photo bytes to a signed upload link. True when storage took them.
typedef PhotoUpload = Future<bool> Function(
  Uri url,
  Map<String, String> headers,
  Uint8List bytes,
);

Future<bool> httpPhotoUpload(
  Uri url,
  Map<String, String> headers,
  Uint8List bytes,
) async {
  try {
    final response = await http
        .put(url, headers: headers, body: bytes)
        .timeout(const Duration(seconds: 60));
    return response.statusCode >= 200 && response.statusCode < 300;
  } on Object {
    return false;
  }
}

/// The demo has nowhere to put photos; pretend they arrived.
Future<bool> demoPhotoUpload(
  Uri url,
  Map<String, String> headers,
  Uint8List bytes,
) async => true;
