import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/online/room_code.dart';

void main() {
  test('el código tiene 6 caracteres del alfabeto sin ambiguos', () {
    final code = generateRoomCode(random: Random(42));
    expect(code.length, roomCodeLength);
    for (var i = 0; i < code.length; i++) {
      expect(roomCodeAlphabet.contains(code[i]), isTrue);
      expect('01OIL'.contains(code[i]), isFalse);
    }
  });

  test('el código es determinista con semilla (fake de Random)', () {
    final a = generateRoomCode(random: Random(7));
    final b = generateRoomCode(random: Random(7));
    expect(a, b);
  });

  test('generar muchos códigos casi no repite', () {
    final codes = <String>{};
    for (var i = 0; i < 1000; i++) {
      codes.add(generateRoomCode());
    }
    // 32^6 combinaciones: 1000 al azar no deberían chocar.
    expect(codes.length, greaterThan(990));
  });

  test('isValidRoomCode acepta solo códigos bien formados', () {
    expect(isValidRoomCode('ABC234'), isTrue);
    expect(isValidRoomCode('K7M9Q2'), isTrue);
    expect(isValidRoomCode('ABC12'), isFalse); // corto
    expect(isValidRoomCode('ABC2345'), isFalse); // largo
    expect(isValidRoomCode('ABC123'), isFalse); // 1 ambiguo
    expect(isValidRoomCode('ABC120'), isFalse); // 0 ambiguo
    expect(isValidRoomCode('ABCI23'), isFalse); // I ambigua
    expect(isValidRoomCode('ABCL23'), isFalse); // L ambigua
    expect(isValidRoomCode('ABCO23'), isFalse); // O ambigua
    expect(isValidRoomCode('abc234'), isFalse); // minúsculas
    expect(isValidRoomCode('AB C23'), isFalse); // espacio
    expect(isValidRoomCode(''), isFalse);
  });

  test('normalizeRoomCode quita espacios y pasa a mayúsculas', () {
    expect(normalizeRoomCode('  abc123 '), 'ABC123');
    expect(normalizeRoomCode('k7m9q2'), 'K7M9Q2');
  });
}
