import 'dart:convert';

import '../../constants/app_sizes.dart';
import '../../constants/strings.dart';

/// One answer from the backend, unwrapped from the iMoSyS envelope
/// (`{status, data, msg, code}`). [data] is the envelope's `data`, already
/// decoded. On failure, [code] is what to switch on (e.g. `POOL_FULL`) and
/// [message] is a sentence that can be shown as-is.
class ApiResponse {
  const ApiResponse.success(this.data, {this.statusCode = 200})
    : ok = true,
      message = '',
      code = null;

  const ApiResponse.failure({
    required this.message,
    this.code,
    this.statusCode = 0,
  }) : ok = false,
       data = null;

  /// Reads the map `ImosysAPI` returns. On success its `data` is the raw
  /// response body, whose own `data` is the payload.
  factory ApiResponse.fromImosys(Map<String, dynamic> map) {
    final statusCode = (map['statusCode'] as num?)?.toInt() ?? 0;
    if (map['status'] == AppSizes.apiStatusSuccess) {
      try {
        final body = jsonDecode(map['data'] as String);
        return ApiResponse.success(
          body is Map ? body['data'] : null,
          statusCode: statusCode,
        );
      } on Object {
        return ApiResponse.failure(
          message: Strings.unexpectedResponse,
          code: ApiCodes.badResponse,
          statusCode: statusCode,
        );
      }
    }
    final msg = map['msg'];
    return ApiResponse.failure(
      message: msg is String && msg.isNotEmpty
          ? msg
          : Strings.somethingWentWrong,
      code:
          map['code'] as String? ?? (statusCode == 0 ? ApiCodes.network : null),
      statusCode: statusCode,
    );
  }

  final bool ok;
  final Object? data;
  final String message;
  final String? code;
  final int statusCode;

  /// Turns the payload into a [T]. A payload that doesn't parse means the
  /// app and server disagree on a shape, reported as [ApiCodes.badResponse].
  ApiResult<T> parse<T>(T Function(Object? data) parser) {
    if (!ok) return ApiResult.failed(message, code);
    try {
      return ApiResult.ok(parser(data));
    } on Object {
      return const ApiResult.failed(
        Strings.unexpectedResponse,
        ApiCodes.badResponse,
      );
    }
  }

  /// For calls whose answer doesn't matter beyond working.
  ApiResult<void> get done =>
      ok ? const ApiResult.ok(null) : ApiResult.failed(message, code);
}

/// A parsed answer, or why there isn't one.
class ApiResult<T> {
  const ApiResult.ok(this.value) : message = null, code = null;

  const ApiResult.failed(String this.message, [this.code]) : value = null;

  final T? value;
  final String? message;
  final String? code;

  bool get ok => message == null;
}

/// Error codes the app reacts to (the backend's `code`), plus two of the
/// app's own.
class ApiCodes {
  static const String network = 'NETWORK';
  static const String badResponse = 'BAD_RESPONSE';
  static const String notOnboarded = 'ONBOARDING_REQUIRED';
  static const String verificationRequired = 'VERIFICATION_REQUIRED';
  static const String authRequired = 'AUTH_REQUIRED';
}
