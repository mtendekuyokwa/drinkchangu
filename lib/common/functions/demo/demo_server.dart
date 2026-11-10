import 'dart:convert';

import '../../../constants/strings.dart';
import '../../models/api_response.dart';
import '../api_client.dart';
import 'demo_routes.dart';
import 'demo_store.dart';

/// A stand-in backend that lives in memory. It answers the same paths with
/// the same payload shapes as the NestJS server, so every parser in the app
/// runs against it. Data resets when the app restarts.
class DemoServer implements ApiClient {
  DemoServer({
    DemoStore? store,
    this.latency = const Duration(milliseconds: 220),
  }) : store = store ?? DemoStore.seeded() {
    _routes = demoRoutes(this.store);
  }

  final DemoStore store;
  final Duration latency;
  late final List<DemoRoute> _routes;

  Future<ApiResponse> _handle(
    String method,
    String path,
    Map<String, dynamic> body,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final uri = Uri.parse(path);
    for (final route in _routes) {
      if (route.method != method) continue;
      final match = route.pattern.firstMatch(uri.path);
      if (match == null) continue;
      try {
        final data = route.handler(
          DemoRequest(
            params: [
              for (var i = 1; i <= match.groupCount; i++) match.group(i)!,
            ],
            query: uri.queryParameters,
            body: body,
          ),
        );
        // Round-trip through JSON so the app only ever sees plain maps, as
        // it would from the network.
        return ApiResponse.success(jsonDecode(jsonEncode(data)));
      } on DemoFailure catch (f) {
        return ApiResponse.failure(
          message: f.message,
          code: f.code,
          statusCode: f.status,
        );
      }
    }
    return const ApiResponse.failure(
      message: Strings.notInDemo,
      code: 'NOT_FOUND',
      statusCode: 404,
    );
  }

  @override
  Future<ApiResponse> get(String path) => _handle('GET', path, const {});

  @override
  Future<ApiResponse> post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) => _handle('POST', path, body);

  @override
  Future<ApiResponse> put(
    String path, [
    Map<String, dynamic> body = const {},
  ]) => _handle('PUT', path, body);

  @override
  Future<ApiResponse> patch(
    String path, [
    Map<String, dynamic> body = const {},
  ]) => _handle('PATCH', path, body);

  @override
  Future<ApiResponse> delete(String path, [Map<String, dynamic>? body]) =>
      _handle('DELETE', path, body ?? const {});
}

class DemoRequest {
  const DemoRequest({
    required this.params,
    required this.query,
    required this.body,
  });

  /// The pattern's capture groups, in order (e.g. the pool id).
  final List<String> params;
  final Map<String, String> query;
  final Map<String, dynamic> body;
}

class DemoRoute {
  DemoRoute(this.method, String pattern, this.handler)
    : pattern = RegExp('^$pattern\$');

  final String method;
  final RegExp pattern;
  final Object? Function(DemoRequest request) handler;
}

/// A rule the demo enforces the way the server would.
class DemoFailure implements Exception {
  const DemoFailure(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;
}
