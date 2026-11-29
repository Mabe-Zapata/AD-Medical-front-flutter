import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/policies/history_policy.dart';

void main() {
  test('a quantity goes from 0.1 to 10000, with at most five whole digits and two decimals', () {
    expect(validateDoseParts('0.1', 'mg'), isEmpty);
    expect(validateDoseParts('0.25', 'tableta(s) / cápsula(s)'), isEmpty);
    expect(validateDoseParts('10000', 'mg'), isEmpty);
    expect(validateDoseParts('10000.50', 'mg'), isEmpty);
    expect(validateDoseParts('0', 'mg'), ['doseQuantity']);
    expect(validateDoseParts('10000.51', 'mg'), ['doseQuantity']);
    expect(validateDoseParts('100000', 'mg'), ['doseQuantity']);
    expect(validateDoseParts('1.234', 'mg'), ['doseQuantity']);
    expect(validateDoseParts('5.', 'mg'), ['doseQuantity']);
  });

  test('a quantity needs a unit, and a unit needs a quantity', () {
    expect(validateDoseParts('2.5', null), ['doseUnit']);
    expect(validateDoseParts('', 'mg'), ['doseQuantity']);
    expect(validateDoseParts('', null), isEmpty);
  });

  test('the dose sent is the quantity and the unit; an unknown unit sends only the quantity', () {
    expect(composeDose('500', 'mg'), '500 mg');
    expect(composeDose('2.5', 'ml'), '2.5 ml');
    expect(composeDose('2.5', 'No sé / No recuerdo'), '2.5');
    expect(composeDose('', 'mg'), isNull);
  });
}
