import 'package:flutter_test/flutter_test.dart';
import 'package:yesiladim/core/formatters.dart';
import 'package:yesiladim/core/privacy_hasher.dart';

void main() {
  group('formatLira', () {
    test('formats exact kurus values for 10 points = 1,00 TL', () {
      expect(formatLira(0), '0,00 ₺');
      expect(formatLira(5), '0,50 ₺');
      expect(formatLira(75), '7,50 ₺');
      expect(formatLira(1250), '125,00 ₺');
    });
  });

  group('PrivacyHasher', () {
    test('hashStudentNo is deterministic, 12-digit numeric, and unique', () {
      final hash1 = PrivacyHasher.hashStudentNo('220104018');
      final hash2 = PrivacyHasher.hashStudentNo(' 220104018 ');
      final hashOther = PrivacyHasher.hashStudentNo('220104019');

      expect(hash1, hash2);
      expect(hash1, isNot('220104018'));
      expect(hash1, isNot(hashOther));
      expect(RegExp(r'^\d{12}$').hasMatch(hash1), isTrue);
    });

    test('maskFullName handles Turkish characters and is idempotent', () {
      expect(PrivacyHasher.maskFullName('Ahmet Yılmaz'), 'Ah*** Yı***');
      expect(PrivacyHasher.maskFullName('İsmail Öğüt'), 'İs*** Öğ***');
      expect(PrivacyHasher.maskFullName('Ali Şen'), 'Al*** Şe***');
      expect(PrivacyHasher.maskFullName('Ah*** Yı***'), 'Ah*** Yı***');
      expect(PrivacyHasher.maskFullName('A'), 'A');
      expect(PrivacyHasher.maskFullName('Su'), 'S**');
    });

    test('maskStudentNoForDisplay shows only last 3 digits', () {
      expect(PrivacyHasher.maskStudentNoForDisplay('748391026514'), '•••• 514');
      expect(PrivacyHasher.maskStudentNoForDisplay('123'), '123');
    });
  });
}

