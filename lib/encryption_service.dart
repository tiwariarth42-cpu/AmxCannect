 import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class EncryptionService {
  EncryptionService._();

  static final EncryptionService instance = EncryptionService._();

  final Cipher _cipher = AesGcm.with256bits();

  // फिलहाल development key
  // Production me isko Flutter code me hardcode nahi rakhenge.
  final SecretKey _secretKey = SecretKey(
    Uint8List.fromList([
      21,
      88,
      43,
      190,
      72,
      15,
      203,
      61,
      154,
      32,
      97,
      11,
      246,
      80,
      124,
      39,
      177,
      52,
      9,
      214,
      68,
      133,
      28,
      201,
      44,
      119,
      76,
      235,
      8,
      165,
      91,
      142,
    ]),
  );  

  Future<String> encrypt(String plainText) async {
    final secretBox = await _cipher.encrypt(
      utf8.encode(plainText),
      secretKey: _secretKey,
    );

    final combined = <int>[
      ...secretBox.nonce,
      ...secretBox.cipherText,
      ...secretBox.mac.bytes,
    ];

    return base64Encode(combined); 
  }

  Future<String> decrypt(String encryptedText) async {
    try {
      final combined = base64Decode(encryptedText);

      const nonceLength = 12;
      const macLength = 16;

      final nonce = combined.sublist(0, nonceLength);

      final cipherText = combined.sublist(
        nonceLength,
        combined.length - macLength,
      );

      final mac = Mac(combined.sublist(combined.length - macLength));

      final secretBox = SecretBox(cipherText, nonce: nonce, mac: mac);

      final decryptedBytes = await _cipher.decrypt(
        secretBox,
        secretKey: _secretKey,
      );

      return utf8.decode(decryptedBytes);
    } catch (e) {
      return '🔒 Unable to decrypt message';
    }
  }
}
