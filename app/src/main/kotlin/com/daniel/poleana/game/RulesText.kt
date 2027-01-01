package com.daniel.poleana.game

const val RULES_TEXT = """REGLAMENTO CANÓNICO — POLEANA

• 4 fichas por jugador, 2 dados, 2 a 4 jugadores.
  Colores y lados: Azul a la izquierda, Rojo abajo,
  Amarillo a la derecha y Verde arriba. El recorrido
  avanza Azul → Rojo → Amarillo → Verde.

• El perímetro tiene 60 casillas. Cada lado se lee:
  X, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14.
  Coordenadas (fila, columna) 1–16, con el número en
  el centro de la casilla.

• Conceptos:
  - META: las 7 posiciones zigzag 1–7 de tu esquina.
    Se entra desde tu 9 propio al zigzag 1 y se termina
    en el zigzag 7, con número exacto. No hay casilla
    extra después del 7.
  - CASA / ZONA SEGURA: las casillas 1–7 desplazadas
    de cada color (las 2–6 van corridas media casilla).
  - PATIO: las 76 casillas dentro del enrejado. Al
    capturar, el reo regresa al patio.
  - CÁRCEL: toda la interfaz.
  Las cuatro posiciones antes moradas no son nada.

• Salir del patio:
  - Suma de dados = 6: 1 ficha a la X.
  - Dados 6 y 3 (en cualquier orden): 1 ficha directo
    a la casilla 3 de tu color.
  - Par de 6: torre de 2 fichas en la X, o 1 ficha a
    la casilla 6 de tu color.

• Divergencias: en cada casilla 14 ajena eliges
  Ruta Recta o Ruta Segura. La segura entra a la casa
  de ese color: 14 → 1 → 2 → 3 → 4 → 5 → 6 → 7 y
  converge en la casilla 4 del perímetro, también
  cuando un solo tiro atraviesa toda la casa. Nunca
  entras a tu propia casa. Cada casa ajena cuesta
  +3 frente a la recta: de la X al zigzag 7 son 61
  movimientos por la recta y 70 por las tres casas
  ajenas.

• Comer: caer exacto sobre una ficha rival sola en
  el perímetro, en casilla no segura, la devuelve al
  patio. No se come en la X, la 3, el 9, en una casa
  ni en la meta.

• Gana quien mete primero sus 4 fichas al zigzag 7
  de su meta.

• Bono +10: al capturar consumiendo los dos dados,
  avanzas 10 (con elección Ruta Recta/Ruta Segura si
  cruzas una divergencia). Si ese avance captura otra
  vez y las condiciones lo permiten, desencadena otro
  +10; la cadena puede repetirse mientras cada captura
  sea legal.

• Torres: dos reos propios en la misma casilla. No
  pueden entrar a la casa/zona segura: ahí solo entran
  reos individuales/solos, uno por casilla. Una torre
  que quiera usar la Ruta Segura debe separarse y
  entrar de uno en uno.

• Policías Corruptos: desactivados por defecto; solo
  actuarían si se decide activarlos. En esta app no
  hay modo jugable de Policías Corruptos.

Pendientes sin decisión de Daniel (no son reglamento
canónico; se conservan como estaban): dobles con
turno extra y penalización al tercer par, y prioridad
obligatoria de golpe/salida."""
