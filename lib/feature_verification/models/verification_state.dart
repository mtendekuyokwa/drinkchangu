import '../../common/models/verification_status.dart';

/// `GET /v1/me/verification`: the badge, and the latest try.
class VerificationState {
  const VerificationState({
    required this.status,
    this.latestStatus,
    this.rejectReason,
  });

  factory VerificationState.fromJson(Map json) {
    final latest = json['latest'] as Map?;
    return VerificationState(
      status: VerificationStatus.fromWire(json['status']),
      latestStatus: latest?['status'] as String?,
      rejectReason: latest?['rejectReason'] as String?,
    );
  }

  final VerificationStatus status;

  /// AWAITING_UPLOAD, PENDING, APPROVED or REJECTED.
  final String? latestStatus;
  final String? rejectReason;
}

/// `POST /v1/me/verification`: where to put the two photos.
class UploadLinks {
  const UploadLinks({
    required this.requestId,
    required this.id,
    required this.selfie,
  });

  factory UploadLinks.fromJson(Map json) {
    final uploads = json['uploads'] as Map;
    return UploadLinks(
      requestId: json['id'] as String,
      id: UploadLink.fromJson(uploads['id'] as Map),
      selfie: UploadLink.fromJson(uploads['selfie'] as Map),
    );
  }

  final String requestId;
  final UploadLink id;
  final UploadLink selfie;
}

class UploadLink {
  const UploadLink({required this.url, required this.headers});

  factory UploadLink.fromJson(Map json) => UploadLink(
    url: Uri.parse(json['url'] as String),
    headers: {
      for (final MapEntry(:key, :value)
          in ((json['headers'] as Map?) ?? const {}).entries)
        '$key': '$value',
    },
  );

  final Uri url;
  final Map<String, String> headers;
}
