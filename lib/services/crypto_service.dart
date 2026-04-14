import 'dart:convert';

import 'package:cryptography/cryptography.dart';

class CryptoService {
  static const String _appSecret = 'PR11_SEM2_AES_SECRET_CHANGE_ME';

  final AesGcm _cipher = AesGcm.with256bits();
  final Hmac _hmac = Hmac.sha256();

  Future<SecretKey> _keyForChat(String chatId) async {
    final secretKey = SecretKey(utf8.encode(_appSecret));
    final mac = await _hmac.calculateMac(
      utf8.encode(chatId),
      secretKey: secretKey,
    );
    return SecretKey(mac.bytes); 
  }

  Future<Map<String, String>> encryptText({
    required String chatId,
    required String plaintext,
  }) async {
    final key = await _keyForChat(chatId);
    final nonce = _cipher.newNonce();
    final secretBox = await _cipher.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
    );

    return {
      'c': base64Encode(secretBox.cipherText),
      'n': base64Encode(secretBox.nonce),
      'm': base64Encode(secretBox.mac.bytes),
    };
  }

  Future<String> decryptText({
    required String chatId,
    required String cipherTextB64,
    required String nonceB64,
    required String macB64,
  }) async {
    final key = await _keyForChat(chatId);
    final box = SecretBox(
      base64Decode(cipherTextB64),
      nonce: base64Decode(nonceB64),
      mac: Mac(base64Decode(macB64)),
    );

    final clearBytes = await _cipher.decrypt(box, secretKey: key);
    return utf8.decode(clearBytes);
  }
}

