/// Where to send one photo, signed by the API (`POST /v1/me/verification`,
/// `POST /v1/me/photo`). Cloudinary: a multipart `POST` of [fields] with the
/// bytes in [fileField]. Firebase Storage: a `PUT` of the bytes with [headers].
class UploadLink {
  const UploadLink({
    required this.url,
    this.method = 'PUT',
    this.headers = const {},
    this.fields = const {},
    this.fileField = 'file',
  });

  factory UploadLink.fromJson(Map json) => UploadLink(
    url: Uri.parse(json['url'] as String),
    method: (json['method'] as String?) ?? 'PUT',
    headers: _strings(json['headers']),
    fields: _strings(json['fields']),
    fileField: (json['fileField'] as String?) ?? 'file',
  );

  final Uri url;
  final String method;
  final Map<String, String> headers;
  final Map<String, String> fields;
  final String fileField;

  bool get isMultipart => method == 'POST';

  static Map<String, String> _strings(Object? map) => {
    for (final MapEntry(:key, :value) in ((map as Map?) ?? const {}).entries)
      '$key': '$value',
  };
}
