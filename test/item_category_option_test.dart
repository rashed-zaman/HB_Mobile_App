import 'package:flutter_test/flutter_test.dart';
import 'package:hb_sales/models/item_category_option.dart';

void main() {
  group('ItemCategoryOption.fromJson', () {
    test('parses mobile POS category sub-group DTO', () {
      final option = ItemCategoryOption.fromJson({
        'id': 12,
        'categoryCode': '01.01.03',
        'categoryName': 'Lungi',
        'itemCount': 45,
      });

      expect(option.id, 12);
      expect(option.categoryCode, '01.01.03');
      expect(option.name, 'Lungi');
      expect(option.itemCount, 45);
    });
  });
}
