import 'package:flutter_test/flutter_test.dart';
import 'package:human_heal/app/utils/amount_helper.dart';

void main() {
  group('AmountHelper.parse', () {
    test('parses formatted currency strings with Rs and commas', () {
      expect(AmountHelper.parse('Rs.999'), 999.0);
      expect(AmountHelper.parse('Rs. 200'), 200.0);
      expect(AmountHelper.parse('₹1,250'), 1250.0);
    });

    test('preserves decimal values', () {
      expect(AmountHelper.parse('Rs. 499.50'), 499.5);
      expect(AmountHelper.parse('₹19.99'), 19.99);
    });

    test('returns 0.0 for null, empty, or non-numeric strings', () {
      expect(AmountHelper.parse(null), 0.0);
      expect(AmountHelper.parse(''), 0.0);
      expect(AmountHelper.parse('Free'), 0.0);
    });
  });

  group('AmountHelper.formatForApi', () {
    test('formats integer amounts without trailing decimals', () {
      expect(AmountHelper.formatForApi(200.0), '200');
      expect(AmountHelper.formatForApi(999.0), '999');
    });

    test('preserves two decimals for fractional amounts', () {
      expect(AmountHelper.formatForApi(199.5), '199.50');
    });
  });

  group('AmountHelper.toPaise', () {
    test('converts rupee amounts cleanly without float truncation', () {
      expect(AmountHelper.toPaise(100.0), 10000);
      expect(AmountHelper.toPaise(19.99), 1999);
    });
  });

  group('AmountHelper.isValidRazorpayOrderId', () {
    test('accepts Razorpay order_ IDs and rejects internal HL receipt IDs', () {
      expect(AmountHelper.isValidRazorpayOrderId('order_RbdQizpsWeWsOX'), isTrue);
      expect(
        AmountHelper.isValidRazorpayOrderId('HL202612031534027621'),
        isFalse,
      );
      expect(AmountHelper.isValidRazorpayOrderId(''), isFalse);
      expect(AmountHelper.isValidRazorpayOrderId(null), isFalse);
    });
  });
}
