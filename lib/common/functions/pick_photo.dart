import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Takes or picks a JPEG. Null if the user backed out.
typedef PickPhoto = Future<Uint8List?> Function({
  required bool camera,
  bool front,
});

Future<Uint8List?> imagePickerPhoto({
  required bool camera,
  bool front = false,
}) async {
  final file = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}
