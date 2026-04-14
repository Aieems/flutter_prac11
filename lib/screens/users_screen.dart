import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/chat_id.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _auth = AuthService();
  final _chat = ChatService();
  final _db = FirebaseFirestore.instance;
  final _me = FirebaseAuth.instance.currentUser!;

  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Пользователи'),
        actions: [
          IconButton(
            tooltip: 'Выйти',
            onPressed: () => _auth.logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск по email / имени',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('users').snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final q = _search.text.trim().toLowerCase();
                final docs = snap.data!.docs.where((d) => d.id != _me.uid);

                final filtered = q.isEmpty
                    ? docs.toList()
                    : docs.where((d) {
                        final data = d.data();
                        final email =
                            (data['email'] as String?)?.toLowerCase() ?? '';
                        final name =
                            (data['displayName'] as String?)?.toLowerCase() ??
                                '';
                        return email.contains(q) || name.contains(q);
                      }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('Никого не найдено'));
                }

                filtered.sort((a, b) {
                  final ea = (a.data()['email'] as String?) ?? '';
                  final eb = (b.data()['email'] as String?) ?? '';
                  return ea.compareTo(eb);
                });

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final doc = filtered[i];
                    final data = doc.data();
                    final uid = doc.id;
                    final email = (data['email'] as String?) ?? '';
                    final name = (data['displayName'] as String?) ?? email;
                    final chatId = chatIdFor(_me.uid, uid);

                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          (name.isNotEmpty ? name[0] : '?').toUpperCase(),
                        ),
                      ),
                      title: Text(name),
                      subtitle: _LastMessagePreview(chatId: chatId, chat: _chat),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await _chat.ensureChat(otherUid: uid, otherEmail: email);
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              otherUid: uid,
                              otherEmail: email,
                              otherName: name,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LastMessagePreview extends StatelessWidget {
  final String chatId;
  final ChatService chat;

  const _LastMessagePreview({
    required this.chatId,
    required this.chat,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('chats').doc(chatId).snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || !snap.data!.exists) {
          return const Text('Нет сообщений');
        }
        final data = snap.data!.data();
        final last = data?['last'] as Map<String, dynamic>?;
        return FutureBuilder<String?>(
          future: chat.tryDecryptPreview(chatId: chatId, last: last),
          builder: (context, s) {
            final text = s.data;
            return Text(
              text == null || text.isEmpty ? 'Нет сообщений' : text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            );
          },
        );
      },
    );
  }
}

