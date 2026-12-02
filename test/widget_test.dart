import 'package:canteen_pre_order/utils/order_rules.dart';
import 'package:canteen_pre_order/utils/student_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('student ID must be xx-xxxx-xxx', () {
    expect(StudentId.isValid('24-7804-474'), isTrue);
    expect(StudentId.isValid('2478044744'), isFalse);
    expect(StudentId.isValid('24-780-4744'), isFalse);
    expect(StudentId.isValid('ab-cdef-ghi'), isFalse);
    expect(StudentId.isValid(''), isFalse);
  });

  test('formatter adds dashes and ignores letters', () {
    final result = StudentIdFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '24a7804474999'),
    );
    expect(result.text, '24-7804-474');
  });

  test('large orders take longer', () {
    expect(OrderRules.isLarge(5), isFalse);
    expect(OrderRules.isLarge(6), isTrue);
    expect(OrderRules.estimatedMinutes(3), 11);
    expect(OrderRules.estimatedMinutes(6), 27);
  });
}