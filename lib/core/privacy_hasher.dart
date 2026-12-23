import 'dart:convert';

import 'package:crypto/crypto.dart';

class PrivacyHasher {
  PrivacyHasher._();

  static const String _studentNoPepper = 'yesiladim:student_no:v1:';
  static final BigInt _range = BigInt.from(900000000000);
  static final BigInt _offset = BigInt.from(100000000000);

  /// Computes a deterministic 12-digit numeric SHA-256 hash of [rawStudentNo]
  /// so the real student number is never sent to or stored in the database
  /// while still satisfying the backend's 6-12 digit validation rule.
  static String hashStudentNo(String rawStudentNo) {
    final normalized = rawStudentNo.trim();
    final digest = sha256.convert(utf8.encode('$_studentNoPepper$normalized'));
    var value = BigInt.zero;
    for (var i = 0; i < 8; i++) {
      value = (value << 8) | BigInt.from(digest.bytes[i]);
    }
    final numericHash = (value % _range) + _offset;
    return numericHash.toString();
  }

  /// Masks each word of [fullName] in a Unicode/Turkish-safe and idempotent way
  /// (e.g. `Ahmet Yılmaz` -> `Ah*** Yı***`).
  static String maskFullName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.map((word) {
      if (word.contains('*')) return word;
      final runes = word.runes.toList();
      if (runes.length <= 1) return word;
      if (runes.length == 2) {
        return '${String.fromCharCode(runes.first)}**';
      }
      return '${String.fromCharCodes(runes.take(2))}***';
    }).join(' ');
  }

  /// Returns a short masked identifier suitable for display on the İMÜKart.
  static String maskStudentNoForDisplay(String studentNo) {
    final trimmed = studentNo.trim();
    if (trimmed.length <= 3) return trimmed;
    return '•••• ${trimmed.substring(trimmed.length - 3)}';
  }
}

