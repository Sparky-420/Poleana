/// Texto del Reglamento v3.3 de juegopoleana.com (se muestra en la app).
const String rulesText = '''
REGLAMENTO v3.3 — POLEANA

• 4 fichas por jugador, 2 dados, 2 a 4 jugadores.
  Colores en orden de turno: Azul, Amarillo, Rojo, Verde.

• El tablero es un perímetro de 60 casillas (15 por lado).
  Cada color sale de su casilla 0:
  Azul 7, Amarillo 22, Rojo 37, Verde 52.
  La casilla 9 de cada color es la entrada a su recta final.

• Sorteo inicial: todos tiran los dados, el mayor total empieza.
  Si hay empate, repiten solo los empatados.

• Salir de la cárcel es OBLIGATORIO si es legal:
  - Suma 6: 1 ficha a tu casilla 0 (usa los dos dados).
  - 6+3: 1 ficha directo a tu casilla 3 (usa los dos dados).
  - 6+6: hasta 2 fichas a tu casilla 0 (una por cada 6).
  Un 6 solo con otro dado NO saca ficha.
  Si tu entrada tiene un tope rival, no puedes salir.

• Jugar los dados: una ficha puede mover la suma, o cada dado
  por separado (misma ficha o dos fichas). DEBES jugar ambos
  dados cuando se pueda; si solo se puede uno, juegas ese; si
  ninguno, pierdes el turno. Si puedes mover, debes mover.

• Captura: caer exacto sobre una ficha rival sola en el perímetro
  la devuelve a la cárcel. La captura es OBLIGATORIA: si hay una
  captura legal, debes elegirla antes que cualquier jugada sin
  captura. Ignorarla es un error y la ficha que moviste vuelve
  a la cárcel. No se tumba en zona segura, en su propia casilla 0
  ni en un tope.

• +10: cada tumbo da +10 casillas, que se juegan JUNTAS en una
  sola ficha (a tu elección), solos o sumados a un dado, en ese
  mismo turno, antes de volver a tirar o terminar. Si no se
  usan, se pierden. Si el +10 o el dado que queda permite otro
  tumbo, ganas otro +10. Tumbar NO da tiro extra.

• Dobles: vuelves a tirar con CUALQUIER par, sin límite, SOLO si
  jugaste la tirada completa (ambos dados, o la salida que usa
  la tirada completa). Si solo pudiste jugar uno, pierdes el
  tiro extra. Si con el par no hay jugada, pierdes el turno.

• Recorrido: tu casilla 0, todo el perímetro, tu casilla 9 y tu
  recta final hasta la meta. La entrada a tu recta final es
  OBLIGATORIA al llegar a tu 9 con movimiento sobrante. La meta
  es exacta: pasarse no vale (ese dado se pierde o se usa en
  otra ficha).

• Desvío por inmunidad (opcional): en tu casilla 14, junto a la
  base de un rival, puedes desviarte por sus 7 casillas de
  inmunidad y reincorporarte en su casilla 4. Es más largo (8
  pasos en vez de 5), pero ahí nadie te tumba ni te rebasa.

• Topes: 2 fichas del mismo color en una casilla del perímetro
  (o 2 o más en tu propia casilla 0). NADIE lo rebasa, ni su
  dueño; no se puede tumbar, ni con policías. Se puede mantener
  todo el tiempo que se quiera, hasta que la obligación de
  jugar obligue a mover una.

• Casilla segura: SOLO tu propia casilla 0 protege (ahí no te
  tumban, ni fichas ni policías). Las rivales pueden PASAR por
  ahí si no hay tope, pero NO pueden terminar ahí. Ninguna otra
  casilla del perímetro protege, tampoco la 3.

• Zona segura (61..116: inmunidad, rectas y metas): nadie te
  tumba, nadie te rebasa y nadie cae en tu casilla. La ficha de
  atrás no puede hacer esa jugada hasta que la de adelante
  avance. En la recta final solo entran fichas de su color.

• Errores: jugada no válida, omitir una captura obligatoria, o
  pasar teniendo jugada = termina tu turno y la ficha culpable
  vuelve a tu cárcel (si el error no involucra ficha, ninguna
  vuelve). 1.er error: advertencia. 5.º error: descalificación.

• Reloj: 40 s de inactividad con una acción pendiente. Si vencen,
  pierdes el turno, consumes un error y tu ficha activa más
  adelantada vuelve a la cárcel. Si ya tiraste y no hay jugada
  legal: 20 s para pasar, sin error ni penalización.

• Policías (opcional, apagadas por defecto): tus policías están
  en tu casilla 3. En tu turno puedes gastar el valor de UN dado
  sin usar para tumbar a una rival sola a esa distancia de tu
  casilla 3, hacia adelante o atrás. Ese dado cuenta como jugado.
  No dan +10 ni tiro extra, no tumban en zona segura, en su
  propia casilla 0 ni en topes.

• Gana quien mete primero sus 4 fichas en la meta.
''';
