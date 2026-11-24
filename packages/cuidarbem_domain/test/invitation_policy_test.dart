import 'package:cuidarbem_domain/cuidarbem_domain.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 11, 24, 12);
  test('CT-02: normaliza caixa e espaços externos do código alfanumérico', () {
    expect(InvitationPolicy.normalizeCode(' cd78x2 '), 'CD78X2');
  });
  for (final input in [
    '',
    'ABC12',
    'ABC1234',
    'AB C12',
    'AB/123',
    'ÁB1234',
    'ß1234',
    'AB\n123',
  ]) {
    test('rejeita código malformado ${input.codeUnits}', () {
      expect(
        () => InvitationPolicy.normalizeCode(input),
        throwsFormatException,
      );
    });
  }
  test('convite expira no instante limite, não somente depois', () {
    expect(InvitationPolicy.canRedeem(expiresAt: now, now: now), isFalse);
    expect(
      InvitationPolicy.canRedeem(
        expiresAt: now.add(const Duration(seconds: 1)),
        now: now,
      ),
      isTrue,
    );
  });
  test('convite usado ou revogado não pode ser reutilizado', () {
    final expiration = now.add(const Duration(minutes: 10));
    expect(
      InvitationPolicy.canRedeem(
        expiresAt: expiration,
        now: now,
        consumedAt: now,
      ),
      isFalse,
    );
    expect(
      InvitationPolicy.canRedeem(
        expiresAt: expiration,
        now: now,
        revoked: true,
      ),
      isFalse,
    );
  });
  test('validação de convite rejeita instante local ambíguo', () {
    expect(
      () => InvitationPolicy.canRedeem(
        expiresAt: DateTime(2026, 11, 24),
        now: now,
      ),
      throwsArgumentError,
    );
  });
}
