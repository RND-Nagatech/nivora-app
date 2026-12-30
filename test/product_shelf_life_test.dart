import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/products/domain/entities/product.dart';

void main() {
  test('shelf life uses calendar dates across year and leap boundaries', () {
    expect(ProductShelfLife.minDays, 3);
    expect(
      ProductShelfLife.daysBetween(
        DateTime(2026, 12, 29),
        DateTime(2037, 12, 29),
      ),
      4018,
    );
    expect(
      ProductShelfLife.daysBetween(
        DateTime(2026, 12, 29),
        DateTime(2027, 1, 1),
      ),
      3,
    );
    expect(
      ProductShelfLife.daysBetween(DateTime(2028, 2, 25), DateTime(2028, 3, 3)),
      7,
    );
    expect(
      ProductShelfLife.daysBetween(
        DateTime(2026, 12, 29),
        DateTime(2026, 12, 29),
      ),
      0,
    );
  });
}
