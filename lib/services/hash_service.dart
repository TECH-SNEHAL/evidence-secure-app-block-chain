import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class HashService {
  HashService._();
  static final HashService instance = HashService._();

  /// Compute SHA256 of a file, returns hex string.
  Future<String> hashFile(File file) async {
    final bytes = await file.readAsBytes();
    return hashBytes(bytes);
  }

  /// Compute SHA256 of raw bytes, returns hex string.
  String hashBytes(Uint8List bytes) {
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify that bytes match the expected hash.
  bool verify(Uint8List bytes, String expectedHash) {
    final computed = hashBytes(bytes);
    return computed.toLowerCase() == expectedHash.toLowerCase();
  }
}