import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/chat_id.dart';
import '../services/chat_service.dart';
import '../services/crypto_service.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final String otherUid;
  final String otherEmail;
  final String otherName;

  const ChatScreen({
    super.key,
    required this.otherUid,
    required this.otherEmail,
    required this.otherName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chat = ChatService();
  final _crypto = CryptoService();
  final _me = FirebaseAuth.instance.currentUser!;

  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final t = _text.text;
    if (t.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await _chat.sendMessage(
        otherUid: widget.otherUid,
        otherEmail: widget.otherEmail,
        text: t,
      );
      _text.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = chatIdFor(_me.uid, widget.otherUid);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.otherName),
            Text(
              widget.otherEmail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chat.messagesStream(otherUid: widget.otherUid),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text('Напишите первое сообщение'));
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i].data();
                    final senderId = d['senderId'] as String? ?? '';
                    final isMe = senderId == _me.uid;
                    final ts = d['createdAt'];
                    final dt = (ts is Timestamp) ? ts.toDate() : DateTime.now();
                    final time = DateFormat.Hm().format(dt);

                    final c = d['c'] as String?;
                    final n = d['n'] as String?;
                    final m = d['m'] as String?;

                    return FutureBuilder<String>(
                      future: () async {
                        if (c == null || n == null || m == null) return '🔒';
                        try {
                          return await _crypto.decryptText(
                            chatId: id,
                            cipherTextB64: c,
                            nonceB64: n,
                            macB64: m,
                          );
                        } catch (_) {
                          return '🔒';
                        }
                      }(),
                      builder: (context, s) {
                        final text = s.data ?? '...';
                        return MessageBubble(isMe: isMe, text: text, time: time);
                      },
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Сообщение...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

