// Geometría del tablero real de Poleana (cuadrícula 16x16), igual a la
// del tablero de madera y la del prototipo Muse:
// * Circuito de 60 casillas, 15 por lado, en sentido antihorario.
//   Cada lado: 9 (esquina), 10..14, SALIDA, 1, 2, 3 (un escalón hacia
//   dentro), 4..8.
// * Escalera en zigzag de 7 junto a la esquina 9 propia, después la zona
//   segura blanca 1..7 encima de la cárcel y la meta en el hueco central.
// Progreso (motor Flutter v1): -1 cárcel, 0 salida, 1..54 circuito
// (54 = esquina 9 propia), 55..61 escalera, 62..68 zona segura, 69 meta.
// Coordenadas "de borde": 0..16; mundo = borde - 8.

export const COLOR_KEYS = ['red', 'blue', 'green', 'yellow'];

export const COLOR_HEX = {
  red: 0xd32f2f,
  blue: 0x1976d2,
  green: 0x388e3c,
  yellow: 0xf9a825,
};

export const COLOR_CSS = {
  red: '#c62828',
  blue: '#1565c0',
  green: '#2e7d32',
  yellow: '#f2b705',
};

export const COLOR_NAME = {
  red: 'Rojo',
  blue: 'Azul',
  green: 'Verde',
  yellow: 'Amarillo',
};

export const PIECE_TYPE = {
  red: 'pawn',
  blue: 'rook',
  green: 'bishop',
  yellow: 'knight',
};

// Lado del tablero de cada color: 0 abajo, 1 derecha, 2 arriba, 3 izquierda.
export const SIDE = { red: 0, blue: 3, green: 2, yellow: 1 };
export const START_OFFSET = { red: 0, blue: 45, green: 30, yellow: 15 };

// Salidas: rojo abajo, azul izquierda, verde arriba, amarillo derecha.
export const START_CELLS = [[6, 15], [15, 9], [9, 0], [0, 6]];
export const JAIL = [
 [[6.32,15.32],[6.68,15.32],[6.32,15.68],[6.68,15.68]],
 [[15.32,9.32],[15.68,9.32],[15.32,9.68],[15.68,9.68]],
 [[9.32,0.32],[9.68,0.32],[9.32,0.68],[9.68,0.68]],
 [[0.32,6.32],[0.68,6.32],[0.32,6.68],[0.68,6.68]],
];
export const CIRCUIT_SIZE = 60;
export const LAST_CIRCUIT = 54;
export const STAIRS_START = 55;
export const ROW_START = 62;
export const FINISH = 69;
export const SAFE_CELLS = new Set([0, 3, 9, 15, 18, 24, 30, 33, 39, 45, 48, 54]);

// Etiqueta de cada posición de un lado (null = salida).
export const SIDE_LABELS = ['9', '10', '11', '12', '13', '14', null, '1', '2', '3', '4', '5', '6', '7', '8'];

// Rotación del texto para que se lea desde el lado de cada jugador.
export const SIDE_TEXT_ROT = [0, -Math.PI / 2, Math.PI, Math.PI / 2];

// t: 0..59 antihorario desde la esquina inferior izquierda.
function trackXY(t) {
  if (t < 15) return [t, 15];
  if (t < 30) return [15, 30 - t];
  if (t < 45) return [45 - t, 0];
  return [0, t - 45];
}

const JOG = 0.35;
// Celda (col, fila) posiblemente fraccional de la posición t del circuito.
export function trackCell(t) {
  const c = trackXY(t);
  const pos = t % 15;
  const side = Math.floor(t / 15);
  if (pos >= 7 && pos <= 9) {
    if (side === 0) return [c[0], c[1] - JOG];
    if (side === 1) return [c[0] - JOG, c[1]];
    if (side === 2) return [c[0], c[1] + JOG];
    return [c[0] + JOG, c[1]];
  }
  return c;
}

// Índice del circuito (0 = salida de Rojo) -> posición t.
export function circuitToT(ci) { return (ci + 6) % 60; }

// Escaleras en zigzag (índice = lado).
export const STAIRS = [
  [[1, 14], [1, 13], [2, 14], [2, 13], [2, 12], [3, 13], [3, 12]],
  [[14, 14], [13, 14], [14, 13], [13, 13], [12, 13], [13, 12], [12, 12]],
  [[14, 1], [14, 2], [13, 1], [13, 2], [13, 3], [12, 2], [12, 3]],
  [[1, 1], [2, 1], [1, 2], [2, 2], [3, 2], [2, 3], [3, 3]],
];

// Zona segura blanca 1..7 encima de cada cárcel (índice = lado).
export const ROWS = [
  [[5, 14], [5.1, 13], [6.3, 13], [7.5, 13], [8.7, 13], [9.9, 13], [10, 14]],
  [[14, 10], [13, 9.9], [13, 8.7], [13, 7.5], [13, 6.3], [13, 5.1], [14, 5]],
  [[10, 1], [9.9, 2], [8.7, 2], [7.5, 2], [6.3, 2], [5.1, 2], [5, 1]],
  [[1, 5], [2, 5.1], [2, 6.3], [2, 7.5], [2, 8.7], [2, 9.9], [1, 10]],
];

// Cárcel: 4 huecos en el bloque de color (índice = lado).
export const YARD = [
  [[4, 10], [5, 10], [4, 11], [5, 11]],
  [[11, 10], [10, 10], [11, 11], [10, 11]],
  [[11, 5], [10, 5], [11, 4], [10, 4]],
  [[4, 5], [5, 5], [4, 4], [5, 4]],
];

// Bloques de cárcel (polígonos en coordenadas de borde, índice = lado).
export const BLOCKS = [
  [[2.55, 9.2], [6, 9.2], [6, 15], [1, 15], [1, 10.55], [2.55, 10.55]],
  [[13.45, 9.2], [10, 9.2], [10, 15], [15, 15], [15, 10.55], [13.45, 10.55]],
  [[13.45, 6.8], [10, 6.8], [10, 1], [15, 1], [15, 5.45], [13.45, 5.45]],
  [[2.55, 6.8], [6, 6.8], [6, 1], [1, 1], [1, 5.45], [2.55, 5.45]],
];

// Barra de color pegada al circuito bajo la zona segura (x, y, w, h en borde).
export const BARS = [
  [5.55, 14, 4.9, 1],
  [14, 5.55, 1, 4.9],
  [5.55, 1, 4.9, 1],
  [1, 5.55, 1, 4.9],
];

// Hueco central (meta) en coordenadas de borde.
export const GOAL_OUTER = [5.9, 10.1];
export const GOAL_INNER = [6.73, 9.27];
const GOAL_Q = [[-0.72, 0.72], [0.72, 0.72], [0.72, -0.72], [-0.72, -0.72]];

const cellWorld = ([c, r]) => ({ x: c + 0.5 - 8, z: r + 0.5 - 8 });

export function circuitIndexFor(color, progress) {
  return (START_OFFSET[color] + progress) % CIRCUIT_SIZE;
}

export function progressWorld(color, progress, pieceId = 0, freeIndex = 0) {
  const side = SIDE[color];
  if (progress < 0) return cellWorld(JAIL[side][pieceId % 4]);
  if (progress >= FINISH) {
    const q = GOAL_Q[side];
    return {
      x: q[0] + (freeIndex % 2 === 0 ? -0.2 : 0.2),
      z: q[1] + (freeIndex < 2 ? -0.2 : 0.2),
    };
  }
  if (progress <= LAST_CIRCUIT) {
    return cellWorld(trackCell(circuitToT(circuitIndexFor(color, progress))));
  }
  if (progress < ROW_START) return cellWorld(STAIRS[side][progress - STAIRS_START]);
  return cellWorld(ROWS[side][progress - ROW_START]);
}

// Ángulo de la cámara detrás de cada lado (coordenadas esféricas).
export const SIDE_THETA = {
  red: 0,
  blue: -Math.PI / 2,
  green: Math.PI,
  yellow: Math.PI / 2,
};
