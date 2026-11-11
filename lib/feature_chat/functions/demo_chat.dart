import 'dart:async';

import '../models/chat_message.dart';
import 'chat_gateway.dart';

/// Chats that live in memory, with a couple of opening lines per pool.
class DemoChat implements ChatGateway {
  final Map<String, List<ChatMessage>> _chats = {};
  final Map<String, StreamController<List<ChatMessage>>> _streams = {};
  int _next = 0;

  @override
  String get myUid => 'me';

  List<ChatMessage> _chat(String poolId) => _chats.putIfAbsent(poolId, () {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: 'seed-1',
        senderUid: 'p-tiwonge',
        senderName: 'Tiwonge Phiri',
        text: "I'll be at the entrance in a black cap.",
        sentAt: now.subtract(const Duration(minutes: 25)),
      ),
      ChatMessage(
        id: 'seed-2',
        senderUid: 'p-chisomo',
        senderName: 'Chisomo Mwale',
        text: 'Can we grab tonic there too? I can add 2k for it.',
        sentAt: now.subtract(const Duration(minutes: 12)),
      ),
    ];
  });

  @override
  Stream<List<ChatMessage>> messages(String poolId) {
    final controller = _streams.putIfAbsent(
      poolId,
      StreamController<List<ChatMessage>>.broadcast,
    );
    return Stream.multi((sink) {
      sink.add(List.unmodifiable(_chat(poolId)));
      final sub = controller.stream.listen(sink.add);
      sink.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> send(
    String poolId, {
    required String text,
    required String senderName,
  }) async {
    final chat = _chat(poolId)
      ..add(
        ChatMessage(
          id: 'demo-${_next++}',
          senderUid: myUid,
          senderName: senderName,
          text: text,
          sentAt: DateTime.now(),
        ),
      );
    _streams[poolId]?.add(List.unmodifiable(chat));
  }
}
