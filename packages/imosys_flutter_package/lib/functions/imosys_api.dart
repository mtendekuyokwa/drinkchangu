import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:imosys_flutter_package/constants/imosys_strings.dart';
import 'package:imosys_flutter_package/util/imosys_app_wrapper.dart';

/// Default timeout applied to every JSON request (get/post/put/patch/delete).
/// Override per call via the optional `timeout` parameter.
const Duration _kDefaultRequestTimeout = Duration(seconds: 15);

/// Default timeout for multipart/file upload requests. Override per call
/// via the optional `timeout` parameter.
const Duration _kUploadRequestTimeout = Duration(seconds: 30);

class ImosysAPI {
  static Future<Map<String, dynamic>> getWithoutAuthorization(String endpoint,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      final response = await http
          .get(Uri.parse("${ImosysConfig.baseUrl}$endpoint"), headers: {
        "Accept": "application/json",
      }).timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) log(response.body);
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> getWithAuthorization(String endpoint,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      final token = ImosysConfig.token;
      final response = await http
          .get(Uri.parse("${ImosysConfig.baseUrl}$endpoint"), headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token"
      }).timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) log(response.body);
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        if (result["message"] != null) {
          responseMap = {
            "status": result["status"] ?? 0,
            "data": null,
            "statusCode": response.statusCode,
            "code": result["code"],
            "msg": result["message"]
          };
        } else {
          responseMap = {
            "status": result["status"] ?? 0,
            "data": null,
            "statusCode": response.statusCode,
            "code": result["code"],
            "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
          };
        }
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> postWithoutAuthorization(
      String endpoint, Map<String, dynamic>? body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      final response = await http
          .post(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) log(response.body);
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> postWithAuthorization(
      String endpoint, Map<String, dynamic>? body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .post(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> putWithAuthorization(
      String endpoint, Map<String, dynamic>? body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .put(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> patchWithAuthorization(
      String endpoint, Map<String, dynamic>? body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .patch(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> postWithAuthorizationWithObjectBody(
      String endpoint, dynamic body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .post(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> putWithAuthorizationWithObjectBody(
      String endpoint, dynamic body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .put(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> patchWithAuthorizationWithObjectBody(
      String endpoint, dynamic body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .patch(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: body != null ? jsonEncode(body) : {})
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> postMultipartFileWithAuthorization(
    String endpoint, {
    Map<String, String?>? fields,
    Map<String, File?>? files,
    bool enableLog = true,
    Duration? timeout,
  }) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': 'Something went wrong'
    };

    try {
      if (enableLog) {
        log("-------$endpoint");
        log("Fields-------$fields");
        log("Files-------$files");
      }

      final token = ImosysConfig.token;
      final uri = Uri.parse("${ImosysConfig.baseUrl}$endpoint");

      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          "Accept": "application/json",
          "Authorization": "Bearer $token",
        });

      if (fields != null) {
        fields.forEach((key, value) {
          if (value != null) {
            request.fields[key] = value;
          }
        });
      }

      if (files != null) {
        files.forEach((key, file) {
          if (file != null && file.existsSync()) {
            request.files.add(http.MultipartFile(
              key,
              file.readAsBytes().asStream(),
              file.lengthSync(),
              filename: file.path.split('/').last,
              contentType: MediaType('image', 'jpeg'),
            ));
          }
        });
      }

      final response =
          await request.send().timeout(timeout ?? _kUploadRequestTimeout);
      final responseBody = await response.stream.bytesToString();

      if (enableLog) {
        log("response body---------------");
        log(responseBody);
      }

      final result = jsonDecode(responseBody);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": responseBody,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> putMultipartFileWithAuthorization(
    String endpoint, {
    Map<String, String?>? fields,
    Map<String, File?>? files,
    bool enableLog = true,
    Duration? timeout,
  }) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': 'Something went wrong'
    };

    try {
      if (enableLog) {
        log("-------$endpoint");
        log("Fields-------$fields");
        log("Files-------$files");
      }

      final token = ImosysConfig.token;
      final uri = Uri.parse("${ImosysConfig.baseUrl}$endpoint");

      final request = http.MultipartRequest('PUT', uri)
        ..headers.addAll({
          "Accept": "application/json",
          "Authorization": "Bearer $token",
        });

      if (fields != null) {
        fields.forEach((key, value) {
          if (value != null) {
            request.fields[key] = value;
          }
        });
      }

      if (files != null) {
        files.forEach((key, file) {
          if (file != null && file.existsSync()) {
            request.files.add(http.MultipartFile(
              key,
              file.readAsBytes().asStream(),
              file.lengthSync(),
              filename: file.path.split('/').last,
              contentType: MediaType('image', 'jpeg'),
            ));
          }
        });
      }

      final response =
          await request.send().timeout(timeout ?? _kUploadRequestTimeout);
      final responseBody = await response.stream.bytesToString();

      if (enableLog) {
        log("response body---------------");
        log(responseBody);
      }

      final result = jsonDecode(responseBody);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": responseBody,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> patchMultipartFileWithAuthorization(
    String endpoint, {
    Map<String, String?>? fields,
    Map<String, File?>? files,
    bool enableLog = true,
    Duration? timeout,
  }) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': 'Something went wrong'
    };

    try {
      if (enableLog) {
        log("-------$endpoint");
        log("Fields-------$fields");
        log("Files-------$files");
      }

      final token = ImosysConfig.token;
      final uri = Uri.parse("${ImosysConfig.baseUrl}$endpoint");

      final request = http.MultipartRequest('PATCH', uri)
        ..headers.addAll({
          "Accept": "application/json",
          "Authorization": "Bearer $token",
        });

      if (fields != null) {
        fields.forEach((key, value) {
          if (value != null) {
            request.fields[key] = value;
          }
        });
      }

      if (files != null) {
        files.forEach((key, file) {
          if (file != null && file.existsSync()) {
            request.files.add(http.MultipartFile(
              key,
              file.readAsBytes().asStream(),
              file.lengthSync(),
              filename: file.path.split('/').last,
              contentType: MediaType('image', 'jpeg'),
            ));
          }
        });
      }

      final response =
          await request.send().timeout(timeout ?? _kUploadRequestTimeout);
      final responseBody = await response.stream.bytesToString();

      if (enableLog) {
        log("response body---------------");
        log(responseBody);
      }

      final result = jsonDecode(responseBody);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": responseBody,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  static Future<Map<String, dynamic>> deleteWithAuthorization(String endpoint,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .delete(Uri.parse("${ImosysConfig.baseUrl}$endpoint"), headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json"
      }).timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }

  /// Like [deleteWithAuthorization], with a JSON body (for endpoints that
  /// ask for a confirmation, e.g. deleting an account).
  static Future<Map<String, dynamic>> deleteWithAuthorizationWithObjectBody(
      String endpoint, dynamic body,
      {bool enableLog = true, Duration? timeout}) async {
    Map<String, dynamic> responseMap = {
      'status': 0,
      'data': null,
      'statusCode': 0,
      'msg': ImosysStrings.somethingWentWrong
    };
    try {
      if (enableLog) log("-------$endpoint");
      //log(body.toString());
      final token = ImosysConfig.token;
      final response = await http
          .delete(Uri.parse("${ImosysConfig.baseUrl}$endpoint"),
              headers: {
                "Accept": "application/json",
                "Authorization": "Bearer $token",
                "Content-Type": "application/json"
              },
              body: jsonEncode(body ?? const {}))
          .timeout(timeout ?? _kDefaultRequestTimeout);
      if (enableLog) {
        log("response body---------------");
        log(response.body);
      }
      final result = jsonDecode(response.body);
      if (result["status"] != null && result["status"] == 1) {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": response.body,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      } else {
        responseMap = {
          "status": result["status"] ?? 0,
          "data": null,
          "statusCode": response.statusCode,
          "code": result["code"],
          "msg": result["msg"] ?? ImosysStrings.somethingWentWrong
        };
      }
      return responseMap;
    } on SocketException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.noInternetConnection
      };
      return responseMap;
    } on TimeoutException catch (_) {
      Map<String, dynamic> responseMap = {
        'status': 0,
        'data': null,
        'statusCode': 0,
        'msg': ImosysStrings.requestTimedOut
      };
      return responseMap;
    } catch (e) {
      if (enableLog) log(e.toString());
      return responseMap;
    }
  }
}
