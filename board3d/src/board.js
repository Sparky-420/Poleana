// Escenario de Poleana: maqueta penitenciaria 3D.
// Mantiene el contrato público usado por main.js; la lógica de juego
// y el sistema de coordenadas permanecen en geometry.js / Flutter.
import { buildPrisonEnvironment, PRISON_BOARD_TOP } from './prison_environment.js';

export const BOARD_TOP = PRISON_BOARD_TOP;

export function buildBoard(maxAniso, colors = ['red', 'blue', 'green', 'yellow']) {
  return buildPrisonEnvironment(maxAniso, colors);
}
