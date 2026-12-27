import 'package:anotador/utils/date_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateUtils', () {
    final sampleDate = DateTime(2026, 12, 21, 14, 30, 45, 123);

    test('getFormattedDate formats DateTime with default pattern', () {
      final formatted = DateUtils.instance.getFormattedDate(sampleDate);
      expect(formatted, contains('2026'));
      expect(formatted, contains('14:30'));
    });

    test('getFormattedDate formats DateTime with custom pattern', () {
      final formatted =
          DateUtils.instance.getFormattedDate(sampleDate, null, 'yyyy/MM/dd');
      expect(formatted, '2026/12/21');
    });

    test('getFormattedDate formats timestamp when DateTime is null', () {
      final formatted = DateUtils.instance.getFormattedDate(
        null,
        sampleDate.millisecondsSinceEpoch,
        'yyyy-MM-dd HH:mm',
      );
      expect(formatted, '2026-12-21 14:30');
    });

    test('toDB and fromDB round-trip DateTime cleanly', () {
      final dbString = DateUtils.instance.toDB(sampleDate);
      expect(dbString, '2026-12-21 14:30:45.123');
      expect(DateUtils.instance.fromDB(dbString), sampleDate);
    });
  });
}
