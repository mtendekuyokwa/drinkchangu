import 'dart:typed_data';

import 'package:drinkchangu/common/functions/demo/demo_server.dart';
import 'package:drinkchangu/common/models/upload_link.dart';
import 'package:drinkchangu/feature_profile/functions/profile_photos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a Cloudinary upload link', () {
    final link = UploadLink.fromJson({
      'url': 'https://api.cloudinary.com/v1_1/c/image/upload',
      'method': 'POST',
      'headers': <String, String>{},
      'fields': {'public_id': 'profilePhotos/u/1', 'timestamp': 1},
      'fileField': 'file',
    });
    expect(link.isMultipart, isTrue);
    expect(link.fields, {'public_id': 'profilePhotos/u/1', 'timestamp': '1'});
  });

  test('reads a Firebase Storage PUT link', () {
    final link = UploadLink.fromJson({
      'url': 'https://storage.test/upload/x.jpg',
      'method': 'PUT',
      'headers': {'Content-Type': 'image/jpeg'},
    });
    expect(link.isMultipart, isFalse);
    expect(link.headers, {'Content-Type': 'image/jpeg'});
  });

  test('profile photos upload to the signed link and answer secure_url', () async {
    UploadLink? sentTo;
    final photos = ApiProfilePhotos(
      api: DemoServer(),
      send: (link, bytes) async {
        sentTo = link;
        return '{"secure_url":"https://res.cloudinary.com/c/image/upload/a.jpg"}';
      },
    );
    final url = await photos.upload(Uint8List.fromList([1, 2, 3]));
    expect(url, 'https://res.cloudinary.com/c/image/upload/a.jpg');
    expect(sentTo!.fields['public_id'], 'profilePhotos/demo/photo');
  });

  test('a failed upload is an error, not an empty photo', () async {
    final photos = ApiProfilePhotos(
      api: DemoServer(),
      send: (link, bytes) async => null,
    );
    await expectLater(photos.upload(Uint8List(1)), throwsStateError);
  });
}
