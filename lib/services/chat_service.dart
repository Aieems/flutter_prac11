import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'chat_id.dart';
import 'crypto_service.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CryptoService _crypto = CryptoService();

  String requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Not authenticated');
    return uid;
  }

  Future<void> ensureChat({
    required String otherUid,
    required String otherEmail,
  }) async {
    final myUid = requireUid();
    final myEmail = _auth.currentUser?.email ?? '';
    final id = chatIdFor(myUid, otherUid);

    await _db.collection('chats').doc(id).set({
      'id': id,
      'members': [myUid, otherUid],
      'memberEmails': {myUid: myEmail, otherUid: otherEmail},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> chatsStream() {
    final myUid = requireUid();
    return _db
        .collection('chats')
        .where('members', arrayContains: myUid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream({
    required String otherUid,
  }) {
    final myUid = requireUid();
    final id = chatIdFor(myUid, otherUid);
    return _db
        .collection('chats')
        .doc(id)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> sendMessage({
    required String otherUid,
    required String otherEmail,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final myUid = requireUid();
    final chatId = chatIdFor(myUid, otherUid);
    await ensureChat(otherUid: otherUid, otherEmail: otherEmail);

    final enc = await _crypto.encryptText(chatId: chatId, plaintext: trimmed);
    final now = FieldValue.serverTimestamp();
    final msgRef =
        _db.collection('chats').doc(chatId).collection('messages').doc();

    await _db.runTransaction((tx) async {
      tx.set(msgRef, {
        'senderId': myUid,
        'receiverId': otherUid,
        'c': enc['c'],
        'n': enc['n'],
        'm': enc['m'],
        'createdAt': now,
      });

      tx.set(_db.collection('chats').doc(chatId), {
        'updatedAt': now,
        'last': {
          'senderId': myUid,
          'c': enc['c'],
          'n': enc['n'],
          'm': enc['m'],
          'createdAt': now,
        },
      }, SetOptions(merge: true));
    });
  }

  Future<String?> tryDecryptPreview({
    required String chatId,
    required Map<String, dynamic>? last,
  }) async {
    if (last == null) return null;
    final c = last['c'] as String?;
    final n = last['n'] as String?;
    final m = last['m'] as String?;
    if (c == null || n == null || m == null) return null;

    try {
      return await _crypto.decryptText(
        chatId: chatId,
        cipherTextB64: c,
        nonceB64: n,
        macB64: m,
      );
    } catch (_) {
      return '🔒';
    }
  }
}

