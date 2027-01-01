package com.daniel.poleana.game

/**
 * Geometría de dibujo derivada del grafo canónico. Las coordenadas del grafo
 * son `(fila, columna)` 1–16 con centro en la casilla; aquí se exponen como
 * punto de tablero con x = columna − 0.5, y = fila − 0.5 (0.5–15.5).
 */
object BoardGeometry {
    data class BoardPoint(val x: Double, val y: Double)

    /** Lado de dibujo: 0 abajo (Rojo), 1 derecha (Amarillo), 2 arriba (Verde), 3 izquierda (Azul). */
    fun sideOf(color: PlayerColor): Int = when (color) {
        PlayerColor.RED -> 0
        PlayerColor.YELLOW -> 1
        PlayerColor.GREEN -> 2
        PlayerColor.BLUE -> 3
    }

    val perimeter: List<RouteNode> get() = PoleanaRouteGraph.perimeter
    val safeCells: Map<PlayerColor, List<RouteNode>> get() = PoleanaRouteGraph.safeCells
    val metaCells: Map<PlayerColor, List<RouteNode>> get() = PoleanaRouteGraph.metaCells
    val patioCells: List<BoardCoord> get() = PoleanaRouteGraph.patioCells

    fun pointOf(coord: BoardCoord): BoardPoint =
        BoardPoint(x = coord.col - 0.5, y = coord.row - 0.5)

    /**
     * Centro de dibujo de una ficha según su nodo. En el patio usa el ancla
     * de su color; en el zigzag 7 se reparte con [freeIndex] para que quepan
     * las 4 fichas que terminan.
     */
    fun nodeCenter(
        color: PlayerColor,
        nodeId: String,
        pieceId: Int,
        freeIndex: Int = 0
    ): BoardPoint {
        if (nodeId == PoleanaRouteGraph.PATIO_ID) {
            val anchor = PoleanaRouteGraph.patioAnchors.getValue(color)[pieceId % 4]
            return pointOf(anchor)
        }
        val node = PoleanaRouteGraph.node(nodeId)
        val base = pointOf(node.coord)
        if (!node.isMetaFinish) return base
        val dx = if (freeIndex % 2 == 0) -0.22 else 0.22
        val dy = if (freeIndex < 2) -0.22 else 0.22
        return BoardPoint(base.x + dx, base.y + dy)
    }
}
