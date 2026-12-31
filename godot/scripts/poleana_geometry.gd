extends RefCounted
class_name PoleanaGeometry

# Geometría canónica Poleana. Coordenadas (fila, columna), base 0.
# Las coordenadas .5 representan centros de casillas desplazadas medio módulo.
const SIZE := 16
const TRACK_SIZE := 60
const COLORS := ["blue", "green", "yellow", "red"] # índices de asiento
const TRACK_COORDS := [
 [0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0],[10,0],[11,0],[12,0],[13,0],[14,0],
 [15,0],[15,1],[15,2],[15,3],[15,4],[15,5],[15,6],[15,7],[15,8],[15,9],[15,10],[15,11],[15,12],[15,13],[15,14],
 [15,15],[14,15],[13,15],[12,15],[11,15],[10,15],[9,15],[8,15],[7,15],[6,15],[5,15],[4,15],[3,15],[2,15],[1,15],
 [0,15],[0,14],[0,13],[0,12],[0,11],[0,10],[0,9],[0,8],[0,7],[0,6],[0,5],[0,4],[0,3],[0,2],[0,1]
]
# Índices de salida X por asiento: Azul, Verde, Amarillo, Rojo.
const START_INDEX := [6, 51, 36, 21]
const COLORED3_INDEX := [9, 54, 39, 24]
# Casa / zona segura lateral (7 casillas), por asiento.
const SAFE_ZONES := [
 [[5,1],[5.5,2],[6.5,2],[7.5,2],[8.5,2],[9.5,2],[10,1]],
 [[1,10],[2,9.5],[2,8.5],[2,7.5],[2,6.5],[2,5.5],[1,5]],
 [[10,14],[9.5,13],[8.5,13],[7.5,13],[6.5,13],[5.5,13],[5,14]],
 [[14,5],[13,5.5],[13,6.5],[13,7.5],[13,8.5],[13,9.5],[14,10]]
]
# Zigzag de escape / META; distinto de Casa/zona segura.
const ESCAPE_ZIGZAGS := [
 [[1,1],[1,2],[2,1],[2,2],[2,3],[3,2],[3,3]],
 [[1,14],[2,14],[1,13],[2,13],[3,13],[2,12],[3,12]],
 [[14,14],[14,13],[13,14],[13,13],[13,12],[12,13],[12,12]],
 [[14,1],[13,1],[14,2],[13,2],[12,2],[13,3],[12,3]]
]
# Entrada y salida de cada zona segura: índice de perímetro (0-based).
const DIVERGENCE_INDEX := [5, 50, 35, 20]
const CONVERGENCE_INDEX := [10, 55, 40, 25]
# Patio: 76 casillas interiores, expresadas como [fila, columna] base 0.
static func build_yard() -> Array:
 var cells: Array = []
 for col in range(6,10): cells.append([3,col])
 for col in range(5,11): cells.append([4,col])
 for col in range(4,12): cells.append([5,col])
 for row in range(6,10):
  for col in range(3,13): cells.append([row,col])
 for col in range(4,12): cells.append([10,col])
 for col in range(5,11): cells.append([11,col])
 for col in range(6,10): cells.append([12,col])
 return cells

const YARD_COORDS := build_yard()
