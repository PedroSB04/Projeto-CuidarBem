import 'package:cuidarbem/application/treatment_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'datas da captura em formato brasileiro recebem orientação explícita',
    () {
      expect(
        () => validateTreatmentDates('04-12-2026', '04-01-2027'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'mensagem',
            contains('Início: use AAAA-MM-DD'),
          ),
        ),
      );
    },
  );
  test('datas ISO da captura, fim opcional e ano bissexto são aceitos', () {
    validateTreatmentDates('2026-12-04', '2027-01-04');
    validateTreatmentDates('2026-12-04', '');
    validateTreatmentDates('2028-02-29', '2028-02-29');
  });
  test(
    'não normaliza silenciosamente datas inexistentes ou intervalo invertido',
    () {
      for (final date in [
        '2026-02-29',
        '2026-04-31',
        '2026-13-01',
        '2026-01-00',
        '0000-01-01',
      ]) {
        expect(() => validateTreatmentDates(date, ''), throwsFormatException);
      }
      expect(
        () => validateTreatmentDates('2026-12-04', '2026-12-03'),
        throwsFormatException,
      );
      expect(
        () => validateTreatmentDates('2026-12-04', '04-01-2027'),
        throwsFormatException,
      );
    },
  );
}
