/// Validação de formato compartilhável. O resgate deve continuar sendo validado
/// por servidor autenticado, com uso único, expiração e limitação de tentativas.
abstract final class InvitationPolicy {
  static final RegExp _format = RegExp(r'^[A-Za-z0-9]{6}$');

  static String normalizeCode(String input) {
    final code = input.trim();
    if (!_format.hasMatch(code)) {
      throw const FormatException('Informe seis caracteres alfanuméricos.');
    }
    return code.toUpperCase();
  }

  static bool canRedeem({
    required DateTime expiresAt,
    required DateTime now,
    DateTime? consumedAt,
    bool revoked = false,
  }) {
    if (!expiresAt.isUtc ||
        !now.isUtc ||
        (consumedAt != null && !consumedAt.isUtc)) {
      throw ArgumentError('Os instantes do convite devem estar em UTC.');
    }
    return !revoked && consumedAt == null && now.isBefore(expiresAt);
  }
}
