import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/upload_link.dart';

/// Sends photo bytes to a signed upload. Answers storage's response body when
/// it took them (Cloudinary describes the new image there), null otherwise.
typedef PhotoUpload = Future<String?> Function(
  UploadLink link,
  Uint8List bytes,
);

Future<String?> httpPhotoUpload(UploadLink link, Uint8List bytes) async {
  try {
    final http.BaseResponse response;
    final String body;
    if (link.isMultipart) {
      final request = http.MultipartRequest('POST', link.url)
        ..headers.addAll(link.headers)
        ..fields.addAll(link.fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            link.fileField,
            bytes,
            filename: 'photo.jpg',
          ),
        );
      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      body = await streamed.stream.bytesToString();
      response = streamed;
    } else {
      final put = await http
          .put(link.url, headers: link.headers, body: bytes)
          .timeout(const Duration(seconds: 60));
      body = put.body;
      response = put;
    }
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    return ok ? body : null;
  } on Object {
    return null;
  }
}

/// The demo has nowhere to put photos; pretend they arrived.
Future<String?> demoPhotoUpload(UploadLink link, Uint8List bytes) async => '{}';
