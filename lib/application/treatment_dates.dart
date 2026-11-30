/// Valida datas civis sem converter o dia para o fuso do aparelho.
void validateTreatmentDates(String start, String end) {
  DateTime parse(String input, String field) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
    if (match == null) {
      throw FormatException(
        '$field: use AAAA-MM-DD. Exemplo: 2026-12-04 para 4 de dezembro de 2026.',
      );
    }
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    if (year < 1 ||
        date.year != year ||
        date.month != month ||
        date.day != day) {
      throw FormatException(
        '$field: informe uma data existente em AAAA-MM-DD.',
      );
    }
    return date;
  }

  final first = parse(start, 'Início');
  if (end.trim().isNotEmpty && parse(end, 'Fim').isBefore(first)) {
    throw const FormatException('Fim: a data não pode ser anterior ao início.');
  }
}
