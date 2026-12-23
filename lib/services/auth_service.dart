import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/app_error.dart';
import '../core/privacy_hasher.dart';

class AuthService {
  AuthService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static Session? get session => _client.auth.currentSession;
  static User? get user => _client.auth.currentUser;
  static bool get isSignedIn => session != null;

  static Future<void> signIn({
    required String studentNo,
    required String password,
  }) async {
    final hashedStudentNo = PrivacyHasher.hashStudentNo(studentNo);
    try {
      await _client.auth.signInWithPassword(
        email: AppConfig.emailForStudentNo(hashedStudentNo),
        password: password,
      );
    } on AuthException catch (error) {
      if (!error.message.toLowerCase().contains('invalid login credentials')) {
        rethrow;
      }
      // Fallback for legacy accounts created before student number hashing.
      await _client.auth.signInWithPassword(
        email: AppConfig.emailForStudentNo(studentNo),
        password: password,
      );
    }
  }

  static Future<void> register({
    required String fullName,
    required String studentNo,
    required int? facultyId,
    required String password,
  }) async {
    final hashedStudentNo = PrivacyHasher.hashStudentNo(studentNo);
    final maskedFullName = PrivacyHasher.maskFullName(fullName);
    try {
      final response = await _client.functions.invoke(
        'register-user',
        body: {
          'full_name': maskedFullName,
          'student_no': hashedStudentNo,
          'faculty_id': facultyId,
          'password': password,
        },
      );
      if (response.status < 200 || response.status >= 300) {
        throw AuthFailure(_codeOf(response.data) ?? 'create_failed');
      }
    } on FunctionException catch (error) {
      final data = error.details;
      throw AuthFailure(_codeOf(data) ?? 'create_failed');
    }

    await signIn(studentNo: studentNo, password: password);
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static String? _codeOf(dynamic data) {
    if (data is Map) {
      final error = data['error'];
      if (error is String) return error;
    }
    return null;
  }
}
