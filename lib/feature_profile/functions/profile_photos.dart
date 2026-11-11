import 'dart:convert';
import 'dart:typed_data';

import '../../common/functions/api_client.dart';
import '../../common/functions/photo_upload.dart';
import '../../common/models/upload_link.dart';
import '../../constants/endpoints.dart';

/// Where profile photos go. Answers the URL to save as `photoUrl`.
abstract class ProfilePhotos {
  Future<String> upload(Uint8List jpeg);
}

/// Asks the API for a signed Cloudinary upload (`POST /v1/me/photo`), sends
/// the photo, and answers Cloudinary's `secure_url`.
class ApiProfilePhotos implements ProfilePhotos {
  const ApiProfilePhotos({required this.api, required this.send});

  final ApiClient api;
  final PhotoUpload send;

  @override
  Future<String> upload(Uint8List jpeg) async {
    final target = (await api.post(Endpoints.myPhoto))
        .parse((d) => UploadLink.fromJson(d! as Map));
    if (!target.ok) throw StateError(target.message ?? 'No upload link');
    final body = await send(target.value!, jpeg);
    if (body == null) throw StateError('Upload failed');
    final url = (jsonDecode(body) as Map)['secure_url'];
    if (url is! String) throw StateError('No photo URL');
    return url;
  }
}

/// Keeps photos in memory; `demo://` URLs resolve through [bytesFor].
class DemoProfilePhotos implements ProfilePhotos {
  static final Map<String, Uint8List> _photos = {};
  static int _next = 0;

  static Uint8List? bytesFor(String url) => _photos[url];

  @override
  Future<String> upload(Uint8List jpeg) async {
    final url = 'demo://photo/${_next++}';
    _photos[url] = jpeg;
    return url;
  }
}
