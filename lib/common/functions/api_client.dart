import 'package:imosys_flutter_package/imosys_flutter_package.dart';

import '../models/api_response.dart';

/// Everything the app sends to the backend goes through one of these, so the
/// demo backend can stand in for the real one. Bodies are JSON objects.
abstract class ApiClient {
  Future<ApiResponse> get(String path);
  Future<ApiResponse> post(String path, [Map<String, dynamic> body = const {}]);
  Future<ApiResponse> put(String path, [Map<String, dynamic> body = const {}]);
  Future<ApiResponse> patch(
    String path, [
    Map<String, dynamic> body = const {},
  ]);
  Future<ApiResponse> delete(String path, [Map<String, dynamic>? body]);
}

/// The real backend, through `ImosysAPI`. Before each call it asks [token]
/// for a fresh Firebase ID token (they last an hour; Firebase caches and
/// refreshes them) and hands it to `ImosysConfig`.
class ImosysApiClient implements ApiClient {
  ImosysApiClient({required this.token, this.log = false});

  final Future<String?> Function() token;

  /// Off by default: bodies hold people's profiles and locations.
  final bool log;

  Future<void> _authorize() async {
    ImosysConfig.token = await token();
  }

  @override
  Future<ApiResponse> get(String path) async {
    await _authorize();
    return ApiResponse.fromImosys(
      await ImosysAPI.getWithAuthorization(path, enableLog: log),
    );
  }

  @override
  Future<ApiResponse> post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async {
    await _authorize();
    return ApiResponse.fromImosys(
      await ImosysAPI.postWithAuthorizationWithObjectBody(
        path,
        body,
        enableLog: log,
      ),
    );
  }

  @override
  Future<ApiResponse> put(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async {
    await _authorize();
    return ApiResponse.fromImosys(
      await ImosysAPI.putWithAuthorizationWithObjectBody(
        path,
        body,
        enableLog: log,
      ),
    );
  }

  @override
  Future<ApiResponse> patch(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async {
    await _authorize();
    return ApiResponse.fromImosys(
      await ImosysAPI.patchWithAuthorizationWithObjectBody(
        path,
        body,
        enableLog: log,
      ),
    );
  }

  @override
  Future<ApiResponse> delete(String path, [Map<String, dynamic>? body]) async {
    await _authorize();
    return ApiResponse.fromImosys(
      body == null
          ? await ImosysAPI.deleteWithAuthorization(path, enableLog: log)
          : await ImosysAPI.deleteWithAuthorizationWithObjectBody(
              path,
              body,
              enableLog: log,
            ),
    );
  }
}
