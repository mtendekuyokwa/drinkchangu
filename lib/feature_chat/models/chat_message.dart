/// One message in a pool's chat (`poolChats/{poolId}/messages`).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  final String id;

  /// The sender's Firebase uid (the security rules check it).
  final String senderUid;
  final String senderName;
  final String text;
  final DateTime sentAt;
}
