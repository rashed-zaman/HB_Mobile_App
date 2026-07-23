import 'package:flutter_test/flutter_test.dart';
import 'package:hb_sales/utils/express_than_qty.dart';

void main() {
  group('computeExpressThanQty', () {
    test('converts Lungi pcs to than using qty / 4', () {
      expect(computeExpressThanQty(quantity: 5, subGroupName: 'Lungi'), 1.25);
      expect(computeExpressThanQty(quantity: 8, subGroupName: 'Lungi'), 2.0);
      expect(computeExpressThanQty(quantity: 4, subGroupName: 'lungi'), 1.0);
    });

    test('returns zero for non-Lungi or invalid qty', () {
      expect(computeExpressThanQty(quantity: 5, subGroupName: 'Fabric'), 0);
      expect(computeExpressThanQty(quantity: 5, subGroupName: null), 0);
      expect(computeExpressThanQty(quantity: 0, subGroupName: 'Lungi'), 0);
    });
  });
}
