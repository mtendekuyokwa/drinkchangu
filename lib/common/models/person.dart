/// Someone shown in a crew row, member list or chat: just enough for an
/// avatar and a name.
class Person {
  const Person({
    required this.id,
    required this.name,
    this.photoUrl,
    this.verified = false,
  });

  factory Person.fromJson(Map json) => Person(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    photoUrl: json['photoUrl'] as String?,
    verified:
        json['verified'] == true || json['verificationStatus'] == 'VERIFIED',
  );

  final String id;
  final String name;
  final String? photoUrl;
  final bool verified;

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
