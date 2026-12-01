/// Texto de las reglas de la casa v1 (se muestra en la app).
const String rulesText = '''
REGLAS DE LA CASA — POLEANA v1

• 4 fichas por jugador, 2 dados, 2 a 4 jugadores.
  Piezas: Peones, Torres, Alfiles y Caballos.
  Cada jugador con 4 fichas: 2 blancas y 2 negras.

• El tablero es un circuito de 56 casillas (4 lados x 14).
  Cada jugador sale de su casilla 0:
  Peones 0, Torres 14, Alfiles 28, Caballos 42.

• Después de recorrer el circuito, cada ficha entra a su
  escalera de meta de 7 casillas (zigzag) y sale libre solo
  con el número exacto. Progreso: -1 en la cárcel, 0 en la
  casilla de salida, 1 a 50 en el circuito, 51 a 57 en la
  escalera y 58 libre.

• Salir de la cárcel:
  - Suma de dados = 6 (5+1, 4+2, 3+3): 1 ficha a la casilla 0.
  - Dados 6 y 3 (en cualquier orden): 1 ficha directo a la
    casilla 3.
  - Doble 6: 1 ficha a la casilla 6, o 2 fichas en torre
    a la casilla 0.

• Dobles: cualquier par igual da turno extra (se vuelve
  a tirar).

• Mover: con los dos dados se puede mover una ficha la suma,
  o dos fichas un dado cada una. Toca una ficha con borde
  dorado y elige el movimiento.

• Comer: caer exacto sobre una ficha rival sola, en casilla
  NO segura, la devuelve a su cárcel. El atacante gana +10
  con UNA sola ficha (los 10 juntos, no repartidos).

• Casillas seguras (no se puede comer ahí): la casilla 0 y
  la casilla 3 de cada jugador, y las 4 esquinas/estrellas
  del circuito (7, 21, 35 y 49).

• Torre / tapón: 2 fichas del mismo jugador en la misma
  casilla forman torre: no se pueden comer y ningún rival
  puede pasar por esa casilla. Una torre se mueve junta,
  con un dado o con la suma.

• Orden sugerido (pista, no es obligatorio): golpear
  (comer) > salir > avanzar.

• Gana quien saca primero sus 4 fichas (todas libres).

Simplificaciones declaradas en v1:
• En partidas de 2-3 jugadores NO hay policías: los lados
  vacíos simplemente quedan libres.
• El puente NO está en v1.
''';
