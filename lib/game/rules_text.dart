/// Texto de las reglas de la casa v1 (se muestra en la app).
const String rulesText = '''
REGLAS DE LA CASA — POLEANA v1

• 4 fichas por jugador, 2 dados, 2 a 4 jugadores.
  Colores: Rojo, Azul, Verde y Amarillo.

• El tablero es el de madera tradicional: un circuito de 60
  casillas, 15 por lado. Cada lado se lee: 9 (esquina), 10 a
  14, la SALIDA (de color), 1, 2 y 3 (metidas un escalón hacia
  dentro, la 3 de color) y 4 a 8. Se avanza en sentido
  contrario a las manecillas del reloj.
  Lados: Rojo abajo, Azul a la derecha, Verde arriba y
  Amarillo a la izquierda.

• Al completar la vuelta llegas a la esquina 9 de tu lado.
  De ahí subes tu escalera en zigzag (7 casillas de tu color)
  y cruzas la zona segura blanca 1 a 7 que va encima de tu
  cárcel hasta el hueco del centro (la meta). Para entrar a
  la meta hace falta el número exacto.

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
  NO segura, la devuelve a su cárcel. En esta versión de la casa,
  el premio de +10 solo se obtiene cuando el golpe consume los
  dos dados en una misma jugada. Si se golpea usando un solo dado,
  no se genera el premio.

• Casillas seguras (no se puede comer ahí): la salida y la
  casilla 3 de cada lado, y las 4 esquinas 9 del circuito.
  La escalera y la zona blanca son solo tuyas.

• Torre / tapón: 2 fichas del mismo jugador en la misma
  casilla forman torre: no se pueden comer y ningún rival
  puede pasar por esa casilla. Una torre se mueve junta,
  con un dado o con la suma.

• Prioridad de cárcel: mientras tengas fichas encarceladas,
  la tirada se usa para intentar sacar una de ellas. Si la
  combinación no permite una salida válida, no puedes capturar
  ni avanzar con las fichas que ya están fuera y el turno pasa.

• Prioridad de captura: cuando ya no tengas fichas en cárcel,
  si una tirada permite capturar, esa captura tiene prioridad
  sobre los movimientos normales.

• Gana quien mete primero sus 4 fichas en la meta.

Simplificaciones declaradas en v1:
• En partidas de 2-3 jugadores NO hay policías: los lados
  vacíos simplemente quedan libres.
• El puente NO está en v1.
''';
