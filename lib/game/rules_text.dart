/// Texto de las reglas de la casa v1 (se muestra en la app).
const String rulesText = '''
REGLAS DE LA CASA — POLEANA v1

• 4 fichas por jugador, 2 dados y de 2 a 4 jugadores.
  Colores: Rojo, Azul, Verde y Amarillo.

• El tablero tiene un circuito de 60 casillas, 15 por lado.
  Cada lado se lee: 9 (esquina), 10 a 14, SALIDA (X),
  1, 2 y 3 (la 3 es de color), y 4 a 8. Se avanza en sentido
  contrario a las manecillas del reloj.
  Lados: Rojo abajo, Azul a la derecha, Verde arriba y
  Amarillo a la izquierda.

• Al completar la vuelta llegas a la esquina 9 de tu lado.
  Desde ahí subes tu escalera en zigzag, formada por 7
  casillas de tu color. Después recorres tu camino seguro
  blanco, numerado del 1 al 7, que pasa encima de tu cárcel
  y conduce al hueco central (la meta). Para entrar a la meta
  necesitas obtener el número exacto.

• En la casilla 14 eliges una de las dos rutas señaladas en
  el tablero: por debajo (14-X-1-2-3) o por arriba
  (14-1-2-3). La elección debe respetar el recorrido marcado.

• Salir de la cárcel:
  - Suma de dados = 6 (5+1, 4+2 o 3+3): 1 ficha a la casilla 0.
  - Dados 6 y 3 (en cualquier orden): 1 ficha directo a la
    casilla 3.
  - Doble 6: 1 ficha a la casilla 6, o 2 fichas en torre
    a la casilla 0.

• Dobles: cualquier par igual da turno extra; vuelves a tirar.

• Mover: con los dos dados puedes mover una ficha la suma,
  o dos fichas, un dado cada una. Selecciona una ficha con
  borde dorado y elige una jugada legal.

• Comer: caer exactamente sobre una ficha rival en una casilla
  no segura la devuelve a su cárcel. El premio de +10 solo se
  obtiene cuando la captura consume los dos dados en una
  misma jugada. Si capturas usando un solo dado, no hay +10.

• Casillas seguras: la salida X, la casilla 3 de cada lado y
  las cuatro esquinas 9 del circuito. En ellas no se puede
  comer. En las casillas seguras pueden coincidir reos de
  distinto color; fuera de ellas no pueden convivir colores
  diferentes en una misma casilla.

• Escalera y camino blanco: las casillas 1 a 7 que van encima
  de cada salida pertenecen exclusivamente a ese color.
  Ningún rival puede pasar por ellas ni comer ahí.

• Torre / tapón: dos fichas del mismo jugador en una casilla
  forman una torre. No se puede comer una torre y ningún rival
  puede pasar por esa casilla. La torre se mueve junta usando
  un dado o la suma de los dos dados; también puede separarse
  cuando el motor ofrezca esa jugada legal.

• Cárcel y prioridad: tener fichas encarceladas no bloquea las
  jugadas de las fichas que ya están en el tablero. Si la tirada
  permite una salida legal de cárcel, primero se resuelve esa
  salida; después se priorizan las capturas legales y al final
  los movimientos normales.

• Prioridad de captura: cuando ya no tienes fichas en cárcel,
  si una tirada permite capturar, debes elegir una captura
  antes que un movimiento normal.

• Gana quien mete primero sus 4 fichas en la meta.

Simplificaciones declaradas en v1:
• En partidas de 2-3 jugadores no hay policías: los lados
  vacíos simplemente quedan libres.
• El puente no está incluido en v1.
''';
