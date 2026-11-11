import '../../constants/endpoints.dart';

/// The share code in a pool link, or null if [uri] isn't one.
/// Accepts `https://<share host>/p/<code>` and `drinkchangu://p/<code>`.
String? shareCodeFrom(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (uri.scheme == Endpoints.appScheme) {
    // drinkchangu://p/CODE parses with host "p".
    if (uri.host == 'p' && segments.length == 1) return segments.first;
    if (segments.length == 2 && segments.first == 'p') return segments.last;
    return null;
  }
  if ((uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host == Endpoints.shareHost &&
      segments.length == 2 &&
      segments.first == 'p') {
    return segments.last;
  }
  return null;
}
