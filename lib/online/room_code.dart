// Códigos de sala privada: cortos, para compartir de boca en boca
// o por mensaje. Sin caracteres ambiguos (sin 0/O, 1/I/L) para que
// no haya confusiones al dictarlos.
import 'dart:math';

/// Alfabeto de los códigos de sala (sin 0, O, 1, I ni L).
const String roomCodeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// Longitud de los códigos de sala.
const int roomCodeLength = 6;

/// Genera un código de sala aleatorio de 6 caracteres.
/// [random] permite inyectar un generador con semilla en tests.
String generateRoomCode({Random? random}) {
  final r = random ?? Random();
  final buffer = StringBuffer();
  for (var i = 0; i < roomCodeLength; i++) {
    buffer.write(roomCodeAlphabet[r.nextInt(roomCodeAlphabet.length)]);
  }
  return buffer.toString();
}

/// ¿El código tiene el formato válido (6 caracteres del alfabeto)?
bool isValidRoomCode(String code) {
  if (code.length != roomCodeLength) return false;
  for (var i = 0; i < code.length; i++) {
    if (!roomCodeAlphabet.contains(code[i])) return false;
  }
  return true;
}

/// Normaliza lo que teclea el usuario: sin espacios y en mayúsculas.
String normalizeRoomCode(String input) => input.trim().toUpperCase();
