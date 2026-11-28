import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/validators.dart';

void main() {
  group('validateName', () {
    test('rejects null or empty', () {
      expect(validateName(null), 'Please enter your full name');
      expect(validateName(' '), 'Please enter your full name');
    });

    test('rejects fewer than 3 characters', () {
      expect(validateName('Al'), 'Name must have at least 3 characters');
    });

    test('accepts valid name', () {
      expect(validateName('Ali Hassan'), isNull);
    });
  });

  group('validatePhone', () {
    test('rejects empty or short phone', () {
      expect(validatePhone(''), 'Please enter your phone number');
      expect(validatePhone('12345'), 'Use 10 or 11 digits, numbers only');
    });

    test('accepts 10 or 11 digits', () {
      expect(validatePhone('0123456789'), isNull);
      expect(validatePhone('01234567890'), isNull);
    });
  });

  group('validateCheckIn & validateCheckOut', () {
    test('rejects null dates and invalid checkout order', () {
      final d1 = DateTime(2026, 12, 10);
      expect(validateCheckIn(null), 'Choose a check-in date');
      expect(validateCheckOut(d1, null), 'Choose a check-out date');
      expect(
        validateCheckOut(d1, d1),
        'Check-out must be after check-in date',
      );
    });

    test('accepts valid check-in and check-out dates', () {
      final d1 = DateTime(2026, 12, 10);
      final d2 = DateTime(2026, 12, 12);
      expect(validateCheckIn(d1), isNull);
      expect(validateCheckOut(d1, d2), isNull);
    });
  });

  group('validateAgreement', () {
    test('rejects false and accepts true', () {
      expect(validateAgreement(false), 'Please accept the hotel policy');
      expect(validateAgreement(true), isNull);
    });
  });
}