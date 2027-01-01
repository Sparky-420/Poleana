package com.daniel.poleana.game

/**
 * Grafo canónico jugable de Poleana (reglamento compartido 2026-12-31).
 *
 * Coordenadas `(fila, columna)`, ejes 1–16 con el número en el centro de la
 * casilla. Las casas/zonas seguras 2–6 tienen centro desplazado en `.5`.
 *
 * - META = zigzag 1–7 de cada esquina; no hay coordenada extra tras el 7.
 * - CASA / ZONA SEGURA = casillas 1–7 desplazadas de cada color.
 * - PATIO = 76 casillas dentro del enrejado; la captura regresa ahí.
 * - CÁRCEL = toda la interfaz (terminología, no un nodo).
 * - Las posiciones antes moradas (6,6), (6,11), (11,11), (11,6) no son nada.
 *
 * El índice de circuito 0 es la X de Azul (izquierda) y el recorrido avanza
 * Azul → Rojo → Amarillo → Verde. Cada lado repite X,1,…,14.
 */

enum class RouteChoice(val label: String) {
    STRAIGHT("Ruta Recta"),
    SAFE("Ruta Segura")
}

data class BoardCoord(val row: Double, val col: Double)

enum class RouteNodeKind { PATIO, PERIMETER, SAFE, META }

data class RouteNode(
    val id: String,
    val kind: RouteNodeKind,
    /** Centro canónico (fila, columna); en el patio es el ancla visual. */
    val coord: BoardCoord,
    /** Color dueño de la casilla (casa/meta) o del lado (perímetro). */
    val color: PlayerColor? = null,
    /** 1–7 en casa/meta; posición del lado en el perímetro (0 = X). */
    val slot: Int? = null,
    /** Índice 0–59 si es casilla del perímetro. */
    val circuitIndex: Int? = null
) {
    val isMetaFinish: Boolean get() = kind == RouteNodeKind.META && slot == 7
    val label: String
        get() = when (kind) {
            RouteNodeKind.PATIO -> "Patio"
            RouteNodeKind.PERIMETER -> if (slot == 0) "X" else slot.toString()
            RouteNodeKind.SAFE -> "Casa ${color?.label} $slot"
            RouteNodeKind.META -> "Meta ${color?.label} $slot"
        }
}

/** Camino concreto de un tiro: nodos visitados y elecciones tomadas. */
data class RouteWalk(
    val path: List<RouteNode>,
    val choices: List<RouteChoice> = emptyList()
) {
    val target: RouteNode get() = path.last()
}

object PoleanaRouteGraph {

    const val PATIO_ID = "PATIO"

    // --- Perímetro: 60 casillas, patrón X,1,…,14 por lado -----------------
    // Segmento Azul (izquierda): X(7,1) … 9 de Rojo (16,1) … 14 de Rojo (16,6)
    // Segmento Rojo (abajo):     X(16,7) … 9 de Amarillo (16,16) … 14 (11,16)
    // Segmento Amarillo (derecha): X(10,16) … 9 de Verde (1,16) … 14 (1,11)
    // Segmento Verde (arriba):   X(1,10) … 9 de Azul (1,1) … 14 de Azul (6,1)
    private val segmentCoords: List<Pair<PlayerColor, List<BoardCoord>>> = listOf(
        PlayerColor.BLUE to (
            (7..16).map { BoardCoord(it.toDouble(), 1.0) } +
                (2..6).map { BoardCoord(16.0, it.toDouble()) }
            ),
        PlayerColor.RED to (
            (7..16).map { BoardCoord(16.0, it.toDouble()) } +
                (15 downTo 11).map { BoardCoord(it.toDouble(), 16.0) }
            ),
        PlayerColor.YELLOW to (
            (10 downTo 1).map { BoardCoord(it.toDouble(), 16.0) } +
                (15 downTo 11).map { BoardCoord(1.0, it.toDouble()) }
            ),
        PlayerColor.GREEN to (
            (10 downTo 1).map { BoardCoord(1.0, it.toDouble()) } +
                (2..6).map { BoardCoord(it.toDouble(), 1.0) }
            )
    )

    val perimeter: List<RouteNode> = segmentCoords.flatMapIndexed { segment, (color, coords) ->
        coords.mapIndexed { slot, coord ->
            val index = segment * 15 + slot
            RouteNode(
                id = "PERIMETER:$index",
                kind = RouteNodeKind.PERIMETER,
                coord = coord,
                color = color,
                slot = slot,
                circuitIndex = index
            )
        }
    }

    // --- Casa / zona segura 1–7 desplazada ---------------------------------
    val safeCells: Map<PlayerColor, List<RouteNode>> = mapOf(
        PlayerColor.BLUE to coordsOf(
            6.0 to 2.0, 6.5 to 3.0, 7.5 to 3.0, 8.5 to 3.0,
            9.5 to 3.0, 10.5 to 3.0, 11.0 to 2.0
        ),
        PlayerColor.RED to coordsOf(
            15.0 to 6.0, 14.0 to 6.5, 14.0 to 7.5, 14.0 to 8.5,
            14.0 to 9.5, 14.0 to 10.5, 15.0 to 11.0
        ),
        PlayerColor.YELLOW to coordsOf(
            11.0 to 15.0, 10.5 to 14.0, 9.5 to 14.0, 8.5 to 14.0,
            7.5 to 14.0, 6.5 to 14.0, 6.0 to 15.0
        ),
        PlayerColor.GREEN to coordsOf(
            2.0 to 11.0, 3.0 to 10.5, 3.0 to 9.5, 3.0 to 8.5,
            3.0 to 7.5, 3.0 to 6.5, 2.0 to 6.0
        )
    ).mapValues { (color, coords) ->
        coords.mapIndexed { i, coord ->
            RouteNode("SAFE:${color.name}:${i + 1}", RouteNodeKind.SAFE, coord, color, i + 1)
        }
    }

    // --- Meta: zigzag 1–7 de cada esquina -----------------------------------
    val metaCells: Map<PlayerColor, List<RouteNode>> = mapOf(
        PlayerColor.BLUE to coordsOf(
            2.0 to 2.0, 2.0 to 3.0, 3.0 to 2.0, 3.0 to 3.0,
            3.0 to 4.0, 4.0 to 3.0, 4.0 to 4.0
        ),
        PlayerColor.RED to coordsOf(
            15.0 to 2.0, 14.0 to 2.0, 15.0 to 3.0, 14.0 to 3.0,
            13.0 to 3.0, 14.0 to 4.0, 13.0 to 4.0
        ),
        PlayerColor.YELLOW to coordsOf(
            15.0 to 15.0, 15.0 to 14.0, 14.0 to 15.0, 14.0 to 14.0,
            14.0 to 13.0, 13.0 to 14.0, 13.0 to 13.0
        ),
        PlayerColor.GREEN to coordsOf(
            2.0 to 15.0, 3.0 to 15.0, 2.0 to 14.0, 3.0 to 14.0,
            4.0 to 14.0, 3.0 to 13.0, 4.0 to 13.0
        )
    ).mapValues { (color, coords) ->
        coords.mapIndexed { i, coord ->
            RouteNode("META:${color.name}:${i + 1}", RouteNodeKind.META, coord, color, i + 1)
        }
    }

    // --- Patio: 76 casillas dentro del enrejado ------------------------------
    val patioCells: List<BoardCoord> = buildList {
        addAll((7..10).map { BoardCoord(4.0, it.toDouble()) })
        addAll((6..11).map { BoardCoord(5.0, it.toDouble()) })
        addAll((5..12).map { BoardCoord(6.0, it.toDouble()) })
        for (row in 7..10) addAll((4..13).map { BoardCoord(row.toDouble(), it.toDouble()) })
        addAll((5..12).map { BoardCoord(11.0, it.toDouble()) })
        addAll((6..11).map { BoardCoord(12.0, it.toDouble()) })
        addAll((7..10).map { BoardCoord(13.0, it.toDouble()) })
    }

    /** Anclas visuales de las 4 fichas de cada color dentro del patio. */
    val patioAnchors: Map<PlayerColor, List<BoardCoord>> = mapOf(
        PlayerColor.BLUE to coordsOf(7.0 to 4.0, 8.0 to 4.0, 9.0 to 4.0, 10.0 to 4.0),
        PlayerColor.RED to coordsOf(13.0 to 7.0, 13.0 to 8.0, 13.0 to 9.0, 13.0 to 10.0),
        PlayerColor.YELLOW to coordsOf(7.0 to 13.0, 8.0 to 13.0, 9.0 to 13.0, 10.0 to 13.0),
        PlayerColor.GREEN to coordsOf(4.0 to 7.0, 4.0 to 8.0, 4.0 to 9.0, 4.0 to 10.0)
    )

    val patioNode: RouteNode =
        RouteNode(PATIO_ID, RouteNodeKind.PATIO, BoardCoord(8.5, 8.5))

    private val nodesById: Map<String, RouteNode> =
        (perimeter + safeCells.values.flatten() + metaCells.values.flatten() + patioNode)
            .associateBy { it.id }

    fun node(id: String): RouteNode =
        requireNotNull(nodesById[id]) { "Nodo desconocido: $id" }

    // --- Índices clave por color ---------------------------------------------
    fun xIndex(color: PlayerColor): Int = color.startOffset
    fun threeIndex(color: PlayerColor): Int = (color.startOffset + 3) % 60
    fun sixIndex(color: PlayerColor): Int = (color.startOffset + 6) % 60

    /** 9 propio: desde ahí se entra al zigzag meta 1. */
    fun ownNineIndex(color: PlayerColor): Int = (color.startOffset + 54) % 60

    /** 14 de divergencia hacia la casa de [color]. */
    fun divergenceIndex(color: PlayerColor): Int = (color.startOffset + 59) % 60

    /** 4 perimetral donde converge la casa de [color] al salir por su 7. */
    fun convergenceIndex(color: PlayerColor): Int = (color.startOffset + 4) % 60

    fun xNode(color: PlayerColor): RouteNode = perimeter[xIndex(color)]
    fun threeNode(color: PlayerColor): RouteNode = perimeter[threeIndex(color)]
    fun sixNode(color: PlayerColor): RouteNode = perimeter[sixIndex(color)]

    /** Casillas perimetrales donde no se puede capturar: X, 3 y 9 de cada lado. */
    val safeCircuitCells: Set<Int> = PlayerColor.entries.flatMap { color ->
        listOf(xIndex(color), threeIndex(color), ownNineIndex(color))
    }.toSet()

    /**
     * Siguientes nodos para una ficha de [playerColor] en [node], con la
     * elección que representa cada salida. En cada 14 ajena hay Ruta Recta y
     * Ruta Segura; en la propia nunca se ofrece entrar. En el 9 propio la
     * única salida es al zigzag meta 1.
     */
    fun nextNodes(
        playerColor: PlayerColor,
        node: RouteNode
    ): List<Pair<RouteNode, RouteChoice?>> = when (node.kind) {
        RouteNodeKind.PATIO -> emptyList()
        RouteNodeKind.SAFE -> {
            val owner = requireNotNull(node.color)
            val slot = requireNotNull(node.slot)
            if (slot < 7) {
                listOf(safeCells.getValue(owner)[slot] to null)
            } else {
                listOf(perimeter[convergenceIndex(owner)] to null)
            }
        }
        RouteNodeKind.META -> {
            val owner = requireNotNull(node.color)
            val slot = requireNotNull(node.slot)
            if (slot < 7) listOf(metaCells.getValue(owner)[slot] to null) else emptyList()
        }
        RouteNodeKind.PERIMETER -> {
            val index = requireNotNull(node.circuitIndex)
            if (index == ownNineIndex(playerColor)) {
                listOf(metaCells.getValue(playerColor).first() to null)
            } else {
                val options = mutableListOf<Pair<RouteNode, RouteChoice?>>()
                val foreignOwner = PlayerColor.entries.firstOrNull { color ->
                    color != playerColor && divergenceIndex(color) == index
                }
                if (foreignOwner != null) {
                    options += perimeter[(index + 1) % 60] to RouteChoice.STRAIGHT
                    options += safeCells.getValue(foreignOwner).first() to RouteChoice.SAFE
                } else {
                    options += perimeter[(index + 1) % 60] to null
                }
                options
            }
        }
    }

    /**
     * Todos los caminos de exactamente [steps] movimientos desde [from],
     * incluyendo atravesar una casa completa y converger en el 4 (o pasar
     * de ahí) en un solo tiro. Un camino que necesitaría pasar del zigzag 7
     * no existe: la meta exige número exacto.
     */
    fun walk(playerColor: PlayerColor, from: RouteNode, steps: Int): List<RouteWalk> {
        require(steps >= 0)
        var walks = listOf(RouteWalk(path = listOf(from)))
        repeat(steps) {
            walks = walks.flatMap { walk ->
                nextNodes(playerColor, walk.target).map { (next, choice) ->
                    RouteWalk(
                        path = walk.path + next,
                        choices = if (choice == null) walk.choices else walk.choices + choice
                    )
                }
            }
            if (walks.isEmpty()) return emptyList()
        }
        return walks
    }

    /**
     * Recorrido completo X → zigzag 7. Con [preferSafe] entra a las tres
     * casas ajenas (70 movimientos); sin él va por la recta (61).
     */
    fun fullRoute(playerColor: PlayerColor, preferSafe: Boolean): List<RouteNode> {
        val path = mutableListOf(xNode(playerColor))
        while (!path.last().isMetaFinish) {
            val options = nextNodes(playerColor, path.last())
            check(options.isNotEmpty()) { "Recorrido sin salida en ${path.last().id}" }
            val chosen = if (preferSafe) {
                options.firstOrNull { it.second == RouteChoice.SAFE } ?: options.first()
            } else {
                options.firstOrNull { it.second == RouteChoice.STRAIGHT } ?: options.first()
            }
            path += chosen.first
            check(path.size <= 72) { "Recorrido canónico demasiado largo" }
        }
        return path
    }

    fun validate(): Boolean =
        perimeter.size == 60 &&
            perimeter.map { it.coord }.toSet().size == 60 &&
            patioCells.size == 76 &&
            patioCells.toSet().size == 76 &&
            PlayerColor.entries.all { color ->
                safeCells.getValue(color).size == 7 &&
                    metaCells.getValue(color).size == 7 &&
                    fullRoute(color, preferSafe = false).size - 1 == 61 &&
                    fullRoute(color, preferSafe = true).size - 1 == 70
            }

    private fun coordsOf(vararg pairs: Pair<Double, Double>): List<BoardCoord> =
        pairs.map { BoardCoord(it.first, it.second) }
}
