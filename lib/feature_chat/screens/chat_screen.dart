import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/endpoints.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_party/functions/party_api.dart';
import '../../feature_pools/models/pool_card.dart';
import '../models/chat_message.dart';

/// The pool's chat. A party keeps using its first round's chat.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.chatId,
    required this.card,
    this.closed = false,
  });

  /// The pool whose chat this is.
  final String chatId;
  final PoolCard card;
  final bool closed;

  /// Opens the chat for [card], resolving a party round to the party's chat.
  static Future<void> openFor(BuildContext context, PoolCard card) async {
    var chatId = card.id;
    final party = card.party;
    if (party != null && party.round > 1) {
      final detail = await PartyApi(context.read<AppServices>().api)
          .detail(party.id);
      chatId = detail.value?.rounds.firstOrNull?.card.id ?? chatId;
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ChatScreen(chatId: chatId, card: card, closed: card.isClosed),
      ),
    );
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final Stream<List<ChatMessage>> _messages = context
      .read<AppServices>()
      .chat
      .messages(widget.chatId);
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final message = text.trim();
    if (message.isEmpty || _sending) return;
    final services = context.read<AppServices>();
    final name = context.read<SessionProvider>().me?.name ?? '';
    setState(() => _sending = true);
    try {
      await services.chat.send(widget.chatId, text: message, senderName: name);
      _input.clear();
      // Lets the server push it to everyone else (rate limited there).
      services.api.post('${Endpoints.pool(widget.chatId)}/chat/ping', {
        'preview': message.length > 80
            ? '${message.substring(0, 80)}…'
            : message,
      });
    } on Object {
      if (mounted) showSnack(context, Strings.chatFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final myUid = context.read<AppServices>().chat.myUid;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                14,
                AppSizes.gutter,
                10,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: Strings.back,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          Strings.chatPeople(
                            card.people.count,
                            whenLabel(card.meetupAt),
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AvatarStack(
                    people: [
                      for (final p in card.crew.take(3)) (p.name, p.photoUrl),
                    ],
                    size: 30,
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: _messages,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(
                      child: Text(
                        Strings.chatClosed,
                        style: TextStyle(color: AppTheme.muted),
                      ),
                    );
                  }
                  final messages = snap.data;
                  if (messages == null) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.ink),
                    );
                  }
                  if (messages.isEmpty) {
                    return const Center(
                      child: Text(
                        Strings.chatEmpty,
                        style: TextStyle(color: AppTheme.muted),
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: _scroll,
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.gutter,
                      8,
                      AppSizes.gutter,
                      8,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final m = messages[messages.length - 1 - i];
                      final previous = i + 1 < messages.length
                          ? messages[messages.length - 2 - i]
                          : null;
                      return _Bubble(
                        message: m,
                        mine: m.senderUid == myUid,
                        showName: previous?.senderUid != m.senderUid,
                      );
                    },
                  );
                },
              ),
            ),
            if (widget.closed)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  Strings.chatClosed,
                  style: TextStyle(color: AppTheme.muted),
                ),
              )
            else
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSizes.gutter,
                  6,
                  AppSizes.gutter,
                  12,
                ),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.celebration_outlined,
                      tooltip: Strings.sendCheers,
                      onPressed: _sending ? null : () => _send(Strings.cheers),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 1000,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: Strings.messageHint,
                          counterText: '',
                          filled: true,
                          fillColor: AppTheme.card,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppTheme.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppTheme.line),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: Icons.arrow_upward_rounded,
                      tooltip: Strings.send,
                      filled: true,
                      onPressed: _sending ? null : () => _send(_input.text),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.showName,
  });

  final ChatMessage message;
  final bool mine;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.72,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? AppTheme.ink : AppTheme.card,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(mine ? 20 : 6),
          bottomRight: Radius.circular(mine ? 6 : 20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showName && !mine)
            Text(
              message.senderName.split(' ').first,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          Text(
            message.text,
            style: TextStyle(
              fontSize: 15,
              height: 1.35,
              color: mine ? AppTheme.card : AppTheme.ink,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: showName ? 10 : 3),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            Opacity(
              opacity: showName ? 1 : 0,
              child: Avatar(name: message.senderName, size: 28, ringWidth: 0),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}
