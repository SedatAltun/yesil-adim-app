import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

String friendlyError(Object error) {
  if (error is AuthFailure) return error.message;
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'Okul numarası veya şifre hatalı.';
    }
    if (message.contains('email not confirmed')) {
      return 'Hesabın henüz doğrulanmamış.';
    }
    if (message.contains('user already registered')) {
      return 'Bu okul numarasıyla bir hesap zaten var.';
    }
    if (message.contains('password') && message.contains('least')) {
      return 'Şifre en az 6 karakter olmalı.';
    }
    if (message.contains('rate limit')) {
      return 'Çok fazla deneme yaptın. Biraz bekleyip tekrar dene.';
    }
    return 'Giriş yapılamadı. Bilgilerini kontrol et.';
  }
  if (error is FunctionException) {
    final data = error.details;
    final code = _errorCode(data);
    if (code != null) return _codeMessage(code) ?? 'İşlem tamamlanamadı.';
    return 'İşlem tamamlanamadı (${error.status}).';
  }
  if (error is PostgrestException) {
    final code = _codeMessage(error.message);
    if (code != null) return code;
    if (error.code == '23505') return 'Bu kayıt zaten mevcut.';
    if (error.code == '42501') return 'Bu işlem için yetkin yok.';
    if (error.code == 'PGRST301') return 'Oturumun sona erdi. Tekrar giriş yap.';
    return 'Sunucu isteği tamamlanamadı.';
  }
  if (error is StorageException) {
    return 'Fotoğraf yüklenemedi. Tekrar dene.';
  }
  if (error is TimeoutException) {
    return 'İşlem zaman aşımına uğradı. Tekrar dene.';
  }
  final raw = error.toString();
  if (raw.contains('SocketException') ||
      raw.contains('Failed host lookup') ||
      raw.contains('ClientException') ||
      raw.contains('XMLHttpRequest')) {
    return 'Bağlantı kurulamadı. İnternetini kontrol et.';
  }
  final mapped = _codeMessage(raw);
  if (mapped != null) return mapped;
  return 'Beklenmeyen bir hata oluştu.';
}

String? _errorCode(dynamic data) {
  try {
    dynamic decoded = data;
    if (decoded is String) {
      decoded = jsonDecode(decoded);
    }
    if (decoded is Map) {
      final value = decoded['error'];
      if (value is String) return value;
    }
  } catch (_) {
    return null;
  }
  return null;
}

String? _codeMessage(String code) {
  const messages = {
    'user_exists': 'Bu okul numarasıyla bir hesap zaten var.',
    'invalid_student_no': 'Okul numarası 6-12 haneli olmalı.',
    'weak_password': 'Şifre en az 6 karakter olmalı.',
    'invalid_full_name': 'Ad ve soyadını gir.',
    'invalid_faculty': 'Fakülte seçimi geçersiz.',
    'create_failed': 'Hesap oluşturulamadı. Tekrar dene.',
    'not_authenticated': 'Oturumun sona erdi. Tekrar giriş yap.',
    'report_not_found': 'İhbar bulunamadı.',
    'report_not_confirmable': 'Bu ihbar artık doğrulanamıyor.',
    'cannot_confirm_own_report': 'Kendi ihbarını doğrulayamazsın.',
    'already_confirmed': 'Bu ihbarı zaten doğruladın.',
    'not_allowed': 'Bu işlem için yetkin yok.',
    'invalid_amount': 'Geçersiz puan miktarı.',
    'insufficient_points': 'Yeterli puanın yok.',
  };
  return messages[code];
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final String code;

  String get message => _codeMessage(code) ?? 'İşlem tamamlanamadı.';
}
