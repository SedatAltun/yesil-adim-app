class AppConfig {
  AppConfig._();

  static const String supabaseUrl = 'https://appddyvhyjcjqezoiots.supabase.co';

  /// Legacy anon (JWT) key. Safe to embed: it only grants the `anon` role.
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFwcGRkeXZoeWpjanFlem9pb3RzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY5ODk1MjgsImV4cCI6MjExMjU2NTUyOH0.sx420RvsFVICreH9VCaiC_TUq0rX9gRK7EQ8Khfm2js';

  static const String emailDomain = 'ismu.edu.tr';
  static const String photoBucket = 'report-photos';

  static const String appName = 'Yeşil Adım';
  static const String campusName = 'İMÜ Yeşil Kampüs';

  static const String firebaseProjectId = 'surdurulebilir-kampus';
  static const String firebaseAppId = '1:30426502896:android:2b18717008e46b91fed435';
  static const String firebaseApiKey = 'AIzaSyA4SwG8nVC9VMfWczkzNe-zgYnsnCgwcEw';
  static const String firebaseSenderId = '30426502896';
  static const String firebaseStorageBucket =
      'surdurulebilir-kampus.firebasestorage.app';

  static String emailForStudentNo(String studentNo) =>
      '${studentNo.trim()}@$emailDomain';

  static String publicPhotoUrl(String path) {
    final encoded = path
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .map(Uri.encodeComponent)
        .join('/');
    return '$supabaseUrl/storage/v1/object/public/$photoBucket/$encoded';
  }
}
