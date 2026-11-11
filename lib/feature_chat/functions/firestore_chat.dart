import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/chat_message.dart';
import 'chat_gateway.dart';

/// Pool chat in Firestore. The API keeps `poolChats/{poolId}.memberUids` in
/// sync; the security rules (backend/README.md) only let members read and
/// write, and only while the chat is open.
class FirestoreChat implements ChatGateway {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  String? get myUid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _messages(String poolId) =>
      _db.collection('poolChats').doc(poolId).collection('messages');

  @override
  Stream<List<ChatMessage>> messages(String poolId) => _messages(poolId)
      .orderBy('sentAt')
      .limitToLast(200)
      .snapshots()
      .map(
        (snap) => [
          for (final doc in snap.docs)
            ChatMessage(
              id: doc.id,
              senderUid: (doc.data()['senderUid'] as String?) ?? '',
              senderName: (doc.data()['senderName'] as String?) ?? '',
              text: (doc.data()['text'] as String?) ?? '',
              // Pending writes have no server time yet.
              sentAt:
                  (doc.data()['sentAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
            ),
        ],
      );

  @override
  Future<void> send(
    String poolId, {
    required String text,
    required String senderName,
  }) => _messages(poolId).add({
    'senderUid': myUid,
    'senderName': senderName,
    'text': text,
    'sentAt': FieldValue.serverTimestamp(),
  });
}
