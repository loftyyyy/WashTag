import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/utils/masking.dart';

void main() {
  test('masks a Philippine mobile number', () {
    expect(maskPhone('09171234521'), '09XX-XXX-**21');
  });

  test('ignores spaces and dashes', () {
    expect(maskPhone('0917 123 4521'), '09XX-XXX-**21');
    expect(maskPhone('+63 917 123 4521'), '09XX-XXX-**21');
  });

  test('keeps very short numbers fully hidden', () {
    expect(maskPhone('123'), '***');
  });
}
