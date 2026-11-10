/// The badge on a profile.
enum VerificationStatus {
  unverified('UNVERIFIED'),
  pending('PENDING'),
  verified('VERIFIED'),
  rejected('REJECTED');

  const VerificationStatus(this.wire);

  final String wire;

  static VerificationStatus fromWire(Object? value) => values.firstWhere(
    (s) => s.wire == value,
    orElse: () => VerificationStatus.unverified,
  );
}
