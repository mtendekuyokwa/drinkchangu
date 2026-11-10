import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/functions/photo_upload.dart';
import '../../common/models/api_response.dart';
import '../../constants/strings.dart';
import '../functions/verification_api.dart';
import '../models/verification_state.dart';

/// Getting verified: add an ID photo, take a live selfie, send both. The ID
/// is kept on the phone until the selfie is taken, so the upload links
/// (15 minutes) are only asked for at the end.
class VerificationProvider extends ChangeNotifier {
  VerificationProvider({required ApiClient api, required this.upload})
    : _api = VerificationApi(api);

  final VerificationApi _api;
  final PhotoUpload upload;

  VerificationState? _state;
  Uint8List? _idPhoto;
  bool _loading = false;
  bool _sending = false;
  String? _error;

  VerificationState? get state => _state;
  bool get hasId => _idPhoto != null;
  bool get loading => _loading;
  bool get sending => _sending;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final result = await _api.status();
    _loading = false;
    if (result.ok) {
      _state = result.value;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  void setIdPhoto(Uint8List bytes) {
    _idPhoto = bytes;
    notifyListeners();
  }

  /// Uploads both photos and sends them for review.
  Future<ApiResult<VerificationState>> send(
    Uint8List selfie,
    DateTime takenAt,
  ) async {
    final id = _idPhoto;
    if (id == null) return const ApiResult.failed(Strings.addMyId);
    _sending = true;
    notifyListeners();
    try {
      final links = await _api.start();
      if (!links.ok) return ApiResult.failed(links.message!, links.code);
      final l = links.value!;
      final uploaded = await Future.wait([
        upload(l.id.url, l.id.headers, id),
        upload(l.selfie.url, l.selfie.headers, selfie),
      ]);
      if (uploaded.contains(false)) {
        return const ApiResult.failed(Strings.uploadFailed);
      }
      final result = await _api.submit(l.requestId, takenAt);
      if (result.ok) {
        _state = result.value;
        _idPhoto = null;
      }
      return result;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }
}
