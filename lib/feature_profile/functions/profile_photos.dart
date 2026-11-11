import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Where profile photos go. Answers the URL to save as `photoUrl`.
abstract class ProfilePhotos {
  Future<String> upload(Uint8List jpeg);
}

/// Firebase Storage at `profilePhotos/{uid}/avatar.jpg` (see the storage
/// rules in backend/README.md: owners write, everyone signed in reads).
class FirebaseProfilePhotos implements ProfilePhotos {
  @override
  Future<String> upload(Uint8List jpeg) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final ref = FirebaseStorage.instance.ref('profilePhotos/$uid/avatar.jpg');
    await ref.putData(jpeg, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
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
