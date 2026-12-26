import 'package:flutter_test/flutter_test.dart';
import 'package:garden_manager/util.dart';

void main() {
  test('bag numbers and dates', () {
    expect(bagNo(1), '001');
    expect(day(DateTime(2026, 3, 5)), '2026-03-05');
  });
}
