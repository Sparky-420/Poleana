// Geometría canónica de Poleana (reglamento compartido 2026-12-31), espejo
// de PoleanaRouteGraph.kt. Coordenadas (fila, columna) 1–16 con el número
// en el centro de la casilla; casas 2–6 desplazadas en .5.
// META = zigzag 1–7 de cada esquina (sin casilla extra), CASA = zona segura
// 1–7 desplazada, PATIO = 76 casillas del enrejado, CÁRCEL = toda la interfaz.
// Perímetro de 60: X,1,…,14 por lado; Azul izquierda, Rojo abajo,
// Amarillo derecha, Verde arriba. Índice 0 = X de Azul (7,1).

export const COLOR_KEYS = ['blue', 'red', 'yellow', 'green'];

export const COLOR_HEX = {
  blue: 0x1976d2,
  red: 0xd32f2f,
  yellow: 0xf9a825,
  green: 0x388e3c,
};

export const COLOR_CSS = {
  blue: '#1565c0',
  red: '#c62828',
  yellow: '#f2b705',
  green: '#2e7d32',
};

export const COLOR_NAME = {
  blue: 'Azul',
  red: 'Rojo',
  yellow: 'Amarillo',
  green: 'Verde',
};

export const PIECE_TYPE = {
  blue: 'rook',
  red: 'pawn',
  yellow: 'knight',
  green: 'bishop',
};

// Lado del tablero de cada color: 0 abajo, 1 derecha, 2 arriba, 3 izquierda.
export const SIDE = { red: 0, yellow: 1, green: 2, blue: 3 };
export const START_OFFSET = { blue: 0, red: 15, yellow: 30, green: 45 };
export const CIRCUIT_SIZE = 60;
// Movimientos X → zigzag 7: 61 por la recta, 70 por las tres casas ajenas.
export const STRAIGHT_MOVES = 61;
export const SAFE_MOVES = 70;
export const FINISH = STRAIGHT_MOVES;
// X, 3 y 9 de cada lado: no se puede capturar ahí.
export const SAFE_CELLS = new Set([0, 3, 9, 15, 18, 24, 30, 33, 39, 45, 48, 54]);

// Perímetro [fila, columna] por índice de circuito.
export const PERIMETER = (() => {
  const seg = (rows, cols) => rows.map((r, i) => [r, cols[i]]);
  const range = (a, b) => {
    const out = [];
    if (a <= b) for (let v = a; v <= b; v++) out.push(v);
    else for (let v = a; v >= b; v--) out.push(v);
    return out;
  };
  return [
    // Azul (izquierda): X(7,1) … 9 Rojo (16,1) … 14 Rojo (16,6)
    ...seg(range(7, 16), Array(10).fill(1)),
    ...seg(Array(5).fill(16), range(2, 6)),
    // Rojo (abajo): X(16,7) … 9 Amarillo (16,16) … 14 Amarillo (11,16)
    ...seg(Array(10).fill(16), range(7, 16)),
    ...seg(range(15, 11), Array(5).fill(16)),
    // Amarillo (derecha): X(10,16) … 9 Verde (1,16) … 14 Verde (1,11)
    ...seg(range(10, 1), Array(10).fill(16)),
    ...seg(Array(5).fill(1), range(15, 11)),
    // Verde (arriba): X(1,10) … 9 Azul (1,1) … 14 Azul (6,1)
    ...seg(Array(10).fill(1), range(10, 1)),
    ...seg(range(2, 6), Array(5).fill(1)),
  ];
})();

// Etiqueta por posición del lado (0 = X, 1..14).
export const sideLabel = (slot) => (slot === 0 ? 'X' : String(slot));
// Color del lado al que pertenece cada índice del perímetro.
export const perimeterSideColor = (index) => COLOR_KEYS[Math.floor(index / 15)];

// Casa / zona segura 1–7 desplazada [fila, columna] por color.
export const SAFE_ZONE = {
  blue: [[6, 2], [6.5, 3], [7.5, 3], [8.5, 3], [9.5, 3], [10.5, 3], [11, 2]],
  red: [[15, 6], [14, 6.5], [14, 7.5], [14, 8.5], [14, 9.5], [14, 10.5], [15, 11]],
  yellow: [[11, 15], [10.5, 14], [9.5, 14], [8.5, 14], [7.5, 14], [6.5, 14], [6, 15]],
  green: [[2, 11], [3, 10.5], [3, 9.5], [3, 8.5], [3, 7.5], [3, 6.5], [2, 6]],
};

// Meta: zigzag 1–7 [fila, columna] por color.
export const META_CELLS = {
  blue: [[2, 2], [2, 3], [3, 2], [3, 3], [3, 4], [4, 3], [4, 4]],
  red: [[15, 2], [14, 2], [15, 3], [14, 3], [13, 3], [14, 4], [13, 4]],
  yellow: [[15, 15], [15, 14], [14, 15], [14, 14], [14, 13], [13, 14], [13, 13]],
  green: [[2, 15], [3, 15], [2, 14], [3, 14], [4, 14], [3, 13], [4, 13]],
};

// Patio: 76 casillas dentro del enrejado [fila, columna].
export const PATIO_CELLS = (() => {
  const out = [];
  const row = (r, c1, c2) => { for (let c = c1; c <= c2; c++) out.push([r, c]); };
  row(4, 7, 10);
  row(5, 6, 11);
  row(6, 5, 12);
  for (let r = 7; r <= 10; r++) row(r, 4, 13);
  row(11, 5, 12);
  row(12, 6, 11);
  row(13, 7, 10);
  return out;
})();

// Anclas visuales de las 4 fichas de cada color dentro del patio.
export const PATIO_ANCHORS = {
  blue: [[7, 4], [8, 4], [9, 4], [10, 4]],
  red: [[13, 7], [13, 8], [13, 9], [13, 10]],
  yellow: [[7, 13], [8, 13], [9, 13], [10, 13]],
  green: [[4, 7], [4, 8], [4, 9], [4, 10]],
};

export const divergenceIndex = (color) => (START_OFFSET[color] + 59) % 60;
export const convergenceIndex = (color) => (START_OFFSET[color] + 4) % 60;
export const ownNineIndex = (color) => (START_OFFSET[color] + 54) % 60;

// Nodo del grafo -> [fila, columna]. Nodos: PATIO, PERIMETER:n,
// SAFE:COLOR:k, META:COLOR:k (COLOR en mayúsculas como en Kotlin).
export function nodeCoord(nodeId, color = 'blue', pieceId = 0) {
  if (!nodeId || nodeId === 'PATIO') return PATIO_ANCHORS[color][pieceId % 4];
  const [kind, a, b] = nodeId.split(':');
  if (kind === 'PERIMETER') return PERIMETER[Number(a)];
  if (kind === 'SAFE') return SAFE_ZONE[a.toLowerCase()][Number(b) - 1];
  if (kind === 'META') return META_CELLS[a.toLowerCase()][Number(b) - 1];
  return PATIO_ANCHORS[color][pieceId % 4];
}

const coordWorld = ([row, col]) => ({ x: col - 0.5 - 8, z: row - 0.5 - 8 });

export function nodeWorld(nodeId, color = 'blue', pieceId = 0, freeIndex = 0) {
  const base = coordWorld(nodeCoord(nodeId, color, pieceId));
  if (nodeId && nodeId.startsWith('META:') && nodeId.endsWith(':7')) {
    return {
      x: base.x + (freeIndex % 2 === 0 ? -0.22 : 0.22),
      z: base.z + (freeIndex < 2 ? -0.22 : 0.22),
    };
  }
  return base;
}

export function circuitIndexFor(color, progress) {
  return (START_OFFSET[color] + progress) % CIRCUIT_SIZE;
}

// Recorrido recto X → zigzag 7 como lista de nodos (62 nodos, 61 movimientos).
export function straightRouteNodes(color) {
  const nodes = [];
  for (let p = 0; p <= 54; p++) nodes.push(`PERIMETER:${circuitIndexFor(color, p)}`);
  for (let k = 1; k <= 7; k++) nodes.push(`META:${color.toUpperCase()}:${k}`);
  return nodes;
}

// Compatibilidad: posición por progreso de la ruta recta (-1 = patio).
export function progressWorld(color, progress, pieceId = 0, freeIndex = 0) {
  if (progress < 0) return nodeWorld('PATIO', color, pieceId);
  const nodes = straightRouteNodes(color);
  const node = nodes[Math.min(progress, nodes.length - 1)];
  return nodeWorld(node, color, pieceId, freeIndex);
}

// Ángulo de la cámara detrás de cada lado (coordenadas esféricas).
export const SIDE_THETA = {
  red: 0,
  yellow: Math.PI / 2,
  green: Math.PI,
  blue: -Math.PI / 2,
};

// Rotación del texto por lado: 0 abajo, 1 derecha, 2 arriba, 3 izquierda.
export const SIDE_TEXT_ROT = [0, -Math.PI / 2, Math.PI, Math.PI / 2];

// Siguientes nodos para una ficha de `color` en `nodeId`, con elección
// 'Ruta Recta' / 'Ruta Segura' en cada 14 ajena (nunca la propia).
export function nextNodes(color, nodeId) {
  if (!nodeId || nodeId === 'PATIO') return [];
  const [kind, a, b] = nodeId.split(':');
  if (kind === 'SAFE') {
    const owner = a.toLowerCase();
    const slot = Number(b);
    return slot < 7
      ? [[`SAFE:${a}:${slot + 1}`, null]]
      : [[`PERIMETER:${convergenceIndex(owner)}`, null]];
  }
  if (kind === 'META') {
    const slot = Number(b);
    return slot < 7 ? [[`META:${a}:${slot + 1}`, null]] : [];
  }
  const index = Number(a);
  if (index === ownNineIndex(color)) {
    return [[`META:${color.toUpperCase()}:1`, null]];
  }
  const foreign = COLOR_KEYS.find((c) => c !== color && divergenceIndex(c) === index);
  if (foreign) {
    return [
      [`PERIMETER:${(index + 1) % 60}`, 'Ruta Recta'],
      [`SAFE:${foreign.toUpperCase()}:1`, 'Ruta Segura'],
    ];
  }
  return [[`PERIMETER:${(index + 1) % 60}`, null]];
}

// Todos los caminos de exactamente `steps` movimientos desde `fromNode`.
export function walk(color, fromNode, steps) {
  let walks = [{ path: [fromNode], choices: [] }];
  for (let i = 0; i < steps; i++) {
    walks = walks.flatMap((w) =>
      nextNodes(color, w.path[w.path.length - 1]).map(([next, choice]) => ({
        path: [...w.path, next],
        choices: choice ? [...w.choices, choice] : w.choices,
      })));
    if (!walks.length) return [];
  }
  return walks;
}
