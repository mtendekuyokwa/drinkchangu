import 'dart:async';

import '../models/chat_message.dart';

/// Where pool chats live. Firestore when Firebase is configured; in memory
/// for the demo.
abstract class ChatGateway {
  /// The signed-in person's chat id (their Firebase uid).
  String? get myUid;

  /// Newest last, live.
  Stream<List<ChatMessage>> messages(String poolId);

  Future<void> send(
    String poolId, {
    required String text,
    required String senderName,
  });
}
