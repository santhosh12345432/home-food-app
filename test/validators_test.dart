import 'package:flutter_test/flutter_test.dart';
import 'package:food_marketplace/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts a valid email', () {
      expect(Validators.email('user@example.com'), isNull);
    });

    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('user@'), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('rejects short passwords', () {
      expect(Validators.password('12345'), isNotNull);
    });

    test('accepts passwords of 6+ characters', () {
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.phone', () {
    test('accepts a 10-digit mobile number', () {
      expect(Validators.phone('9876543210'), isNull);
    });

    test('rejects invalid phone numbers', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('123456789012'), isNotNull);
    });
  });

  group('Validators.otp', () {
    test('requires a 6-digit OTP', () {
      expect(Validators.otp('123'), isNotNull);
      expect(Validators.otp('123456'), isNull);
    });
  });
}
