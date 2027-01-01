package com.daniel.poleana.game

import kotlin.random.Random

/**
 * Colores en orden de recorrido canónico: Azul (izquierda), Rojo (abajo),
 * Amarillo (derecha), Verde (arriba). [startOffset] es el índice de circuito
 * de la X de cada color (0 = X de Azul en (7,1)).
 */
enum class PlayerColor(val label: String, val startOffset: Int, val protocolName: String) {
    BLUE("Azul", 0, "blue"),
    RED("Rojo", 15, "red"),
    YELLOW("Amarillo", 30, "yellow"),
    GREEN("Verde", 45, "green");
}

class Piece(
    val id: Int,
    val playerIndex: Int,
    /**
     * Movimientos recorridos desde la X por la ruta elegida; -1 en el patio.
     * La posición real es [nodeId]: con desvíos por casas ajenas el mismo
     * progreso puede caer en casillas distintas según las elecciones.
     */
    var progress: Int = -1,
    /** Nodo del grafo canónico: PATIO, PERIMETER:n, SAFE:COLOR:k, META:COLOR:k. */
    var nodeId: String = PoleanaRouteGraph.PATIO_ID
) {
    val inPatio: Boolean get() = nodeId == PoleanaRouteGraph.PATIO_ID
    /** Terminó en el zigzag 7 de su meta; no hay coordenada extra. */
    val isFree: Boolean get() = nodeId.startsWith("META:") && nodeId.endsWith(":7")
    val inMetaZigzag: Boolean get() = nodeId.startsWith("META:")
    val inSafeZone: Boolean get() = nodeId.startsWith("SAFE:")
    val onCircuit: Boolean get() = nodeId.startsWith("PERIMETER:")
    val node: RouteNode get() = PoleanaRouteGraph.node(nodeId)
}

class Player(
    val name: String,
    val color: PlayerColor,
    val isCpu: Boolean,
    val playerIndex: Int
) {
    val pieces: List<Piece> = List(4) { i -> Piece(id = i, playerIndex = playerIndex) }

    val hasWon: Boolean get() = pieces.all { it.isFree }
    val metaCount: Int get() = pieces.count { it.isFree }
    val patioCount: Int get() = pieces.count { it.inPatio }
}

data class PlayerConfig(
    val name: String,
    val color: PlayerColor,
    val isCpu: Boolean = false
)

enum class MoveKind {
    EXIT_START,
    EXIT_THREE,
    EXIT_SIX,
    EXIT_TOWER,
    MOVE,
    BONUS;

    val protocolName: String
        get() = when (this) {
            EXIT_START -> "exitStart"
            EXIT_THREE -> "exitThree"
            EXIT_SIX -> "exitSix"
            EXIT_TOWER -> "exitTower"
            MOVE -> "move"
            BONUS -> "bonus"
        }
}

class Move(
    val pieceIds: List<Int>,
    val kind: MoveKind,
    val steps: Int,
    /** Movimientos totales desde la X al llegar (61 recta / 70 con 3 casas). */
    val targetProgress: Int,
    val targetNodeId: String,
    /** Nodos del camino, sin el origen, para animación y bloqueo. */
    val pathNodeIds: List<String> = listOf(targetNodeId),
    /** Elecciones Ruta Recta / Ruta Segura tomadas en divergencias 14. */
    val routeChoices: List<RouteChoice> = emptyList(),
    val capturedPlayerIndex: Int? = null,
    val capturedPieceId: Int? = null,
    /** El golpe solo genera premio si la captura consumió ambos dados. */
    val captureConsumesBothDice: Boolean = false
) {
    val isCapture: Boolean get() = capturedPieceId != null
    val targetNode: RouteNode get() = PoleanaRouteGraph.node(targetNodeId)
    val reachesMeta: Boolean get() = targetNode.isMetaFinish

    val routeLabel: String?
        get() = routeChoices.takeIf { it.isNotEmpty() }
            ?.joinToString(" + ") { it.label }

    val label: String
        get() {
            val base = when (kind) {
                MoveKind.EXIT_START -> "Salir a la X"
                MoveKind.EXIT_THREE -> "Salir directo a la casilla 3"
                MoveKind.EXIT_SIX -> "Salir a la casilla 6"
                MoveKind.EXIT_TOWER -> "Salir 2 fichas en torre a la X"
                MoveKind.BONUS -> "Bonus +10"
                MoveKind.MOVE -> "Mover $steps"
            }
            val route = routeLabel ?: return base
            return "$base · $route"
        }

    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        if (other !is Move) return false
        return kind == other.kind &&
            steps == other.steps &&
            targetProgress == other.targetProgress &&
            targetNodeId == other.targetNodeId &&
            routeChoices == other.routeChoices &&
            pieceIds.size == other.pieceIds.size &&
            pieceIds.all { it in other.pieceIds } &&
            captureConsumesBothDice == other.captureConsumesBothDice
    }

    override fun hashCode(): Int {
        var result = kind.hashCode()
        result = 31 * result + steps
        result = 31 * result + targetProgress
        result = 31 * result + targetNodeId.hashCode()
        result = 31 * result + routeChoices.hashCode()
        result = 31 * result + pieceIds.toSet().hashCode()
        result = 31 * result + captureConsumesBothDice.hashCode()
        return result
    }
}

class PoleanaGame(
    configs: List<PlayerConfig>,
    private val random: Random = Random.Default
) {
    init {
        require(configs.size in 2..4) { "Se requieren entre 2 y 4 jugadores" }
    }

    val players: List<Player> = configs.mapIndexed { i, cfg ->
        Player(
            name = cfg.name,
            color = cfg.color,
            isCpu = cfg.isCpu,
            playerIndex = i
        )
    }

    var currentPlayerIndex: Int = 0
        private set
    var die1: Int? = null
        private set
    var die2: Int? = null
        private set
    var remainingDice: MutableList<Int> = mutableListOf()
        private set
    var pendingBonus: Int = 0
        private set
    var lastRollWasDouble: Boolean = false
        private set
    var consecutiveDoubles: Int = 0
        private set
    var winnerIndex: Int? = null
        private set

    val currentPlayer: Player get() = players[currentPlayerIndex]
    val isGameOver: Boolean get() = winnerIndex != null
    val canRoll: Boolean get() = !isGameOver && remainingDice.isEmpty() && pendingBonus == 0
    val needsBonusMove: Boolean get() = pendingBonus > 0

    fun isSafeCircuit(circuitIndex: Int): Boolean =
        circuitIndex in PoleanaRouteGraph.safeCircuitCells

    /** Casilla donde no se puede capturar: X, 3, 9, casa o meta. */
    fun isSafeNode(node: RouteNode): Boolean = when (node.kind) {
        RouteNodeKind.PERIMETER -> isSafeCircuit(requireNotNull(node.circuitIndex))
        RouteNodeKind.SAFE, RouteNodeKind.META, RouteNodeKind.PATIO -> true
    }

    /** Fichas de [player] en ese nodo (1 o 2 si hay torre). */
    fun piecesAt(player: Player, nodeId: String): List<Piece> =
        player.pieces.filter { it.nodeId == nodeId }

    /** Grupo (ficha sola o torre) al que pertenece [piece]. */
    fun groupOf(piece: Piece): List<Piece> {
        if (piece.inPatio || piece.isFree) return listOf(piece)
        val group = piecesAt(players[piece.playerIndex], piece.nodeId)
        // Una torre válida contiene exactamente dos fichas.
        if (group.size > 2) return listOf(piece)
        return group
    }

    fun isTower(piece: Piece): Boolean = groupOf(piece).size == 2

    private fun rivalsAtNode(nodeId: String): List<Piece> =
        players
            .filter { it.playerIndex != currentPlayerIndex }
            .flatMap { it.pieces }
            .filter { it.nodeId == nodeId }

    private fun rivalTowerAtNode(nodeId: String): Boolean {
        val byPlayer = rivalsAtNode(nodeId).groupingBy { it.playerIndex }.eachCount()
        return byPlayer.values.any { it >= 2 }
    }

    /** Una torre rival en el perímetro bloquea el paso. */
    private fun pathBlockedByTower(path: List<RouteNode>): Boolean =
        path.dropLast(1).any { node ->
            node.kind == RouteNodeKind.PERIMETER && rivalTowerAtNode(node.id)
        }

    private fun captureAt(target: RouteNode): Piece? {
        if (target.kind != RouteNodeKind.PERIMETER) return null
        if (isSafeNode(target)) return null
        val rivals = rivalsAtNode(target.id)
        if (rivals.size != 1) return null
        return rivals.first()
    }

    private fun destinationOk(
        player: Player,
        target: RouteNode,
        candidateSize: Int,
        candidateIds: Set<Int> = emptySet()
    ): Boolean {
        if (target.kind == RouteNodeKind.PERIMETER && rivalTowerAtNode(target.id)) {
            return false
        }
        // En el zigzag 7 caben las 4 fichas que terminan la partida.
        if (target.isMetaFinish) return true
        val ownThere = piecesAt(player, target.id).count { it.id !in candidateIds }
        // Casa/zona segura: solo reos individuales/solos, uno por casilla.
        // Una torre no entra; debe separarse y entrar de uno en uno.
        if (target.kind == RouteNodeKind.SAFE) {
            return candidateSize == 1 && ownThere == 0 && rivalsAtNode(target.id).isEmpty()
        }
        return ownThere + candidateSize <= 2
    }

    /** Jugadas legales para el jugador en turno. */
    fun legalMoves(): List<Move> {
        if (isGameOver) return emptyList()
        val player = currentPlayer

        if (pendingBonus > 0) {
            // Bono +10 canónico: respeta divergencias (Ruta Recta/Ruta
            // Segura) y puede encadenar otro +10 si captura otra vez.
            val bonus = normalMoves(player, listOf(pendingBonus), MoveKind.BONUS)
            if (bonus.isNotEmpty()) return bonus
            pendingBonus = 0
        }

        // Regla obligatoria existente: mientras haya fichas en el patio, este
        // tiro solo puede utilizarse para sacar una.
        val inPatio = player.pieces.filter { it.inPatio }
        if (inPatio.isNotEmpty()) {
            if (remainingDice.size != 2) return emptyList()
            val d1 = remainingDice[0]
            val d2 = remainingDice[1]
            val exits = mutableListOf<Move>()
            fun exitMove(kind: MoveKind, target: RouteNode, progress: Int, ids: List<Int>) {
                val captured = captureAt(target)
                exits.add(
                    Move(
                        pieceIds = ids,
                        kind = kind,
                        steps = 0,
                        targetProgress = progress,
                        targetNodeId = target.id,
                        capturedPlayerIndex = captured?.playerIndex,
                        capturedPieceId = captured?.id,
                        captureConsumesBothDice = captured != null
                    )
                )
            }
            if (d1 + d2 == 6 && destinationOk(player, PoleanaRouteGraph.xNode(player.color), 1)) {
                exitMove(
                    MoveKind.EXIT_START,
                    PoleanaRouteGraph.xNode(player.color),
                    0,
                    listOf(inPatio.first().id)
                )
            }
            if (((d1 == 6 && d2 == 3) || (d1 == 3 && d2 == 6)) &&
                destinationOk(player, PoleanaRouteGraph.threeNode(player.color), 1)
            ) {
                exitMove(
                    MoveKind.EXIT_THREE,
                    PoleanaRouteGraph.threeNode(player.color),
                    3,
                    listOf(inPatio.first().id)
                )
            }
            if (d1 == 6 && d2 == 6) {
                if (destinationOk(player, PoleanaRouteGraph.sixNode(player.color), 1)) {
                    exitMove(
                        MoveKind.EXIT_SIX,
                        PoleanaRouteGraph.sixNode(player.color),
                        6,
                        listOf(inPatio.first().id)
                    )
                }
                if (inPatio.size >= 2 &&
                    piecesAt(player, PoleanaRouteGraph.xNode(player.color).id).isEmpty()
                ) {
                    exits.add(
                        Move(
                            pieceIds = listOf(inPatio[0].id, inPatio[1].id),
                            kind = MoveKind.EXIT_TOWER,
                            steps = 0,
                            targetProgress = 0,
                            targetNodeId = PoleanaRouteGraph.xNode(player.color).id
                        )
                    )
                }
            }
            return exits
        }

        if (remainingDice.isEmpty()) return emptyList()

        val moves = normalMoves(player, remainingDice, MoveKind.MOVE)

        val captures = moves.filter { it.isCapture }
        if (captures.isNotEmpty()) return captures
        return moves
    }

    private fun normalMoves(player: Player, dice: List<Int>, kind: MoveKind): List<Move> {
        val moves = mutableListOf<Move>()
        val seenGroups = mutableSetOf<String>()
        for (piece in player.pieces) {
            if (piece.inPatio || piece.isFree) continue
            val group = groupOf(piece)
            val candidateGroups = if (group.size == 2) {
                // La torre puede avanzar junta por el perímetro o separarse;
                // separarse es obligatorio para entrar a una casa segura.
                listOf(group, listOf(piece))
            } else {
                listOf(group)
            }
            for (candidate in candidateGroups) {
                val keyText = candidate.map { it.id }.sorted().joinToString(",")
                if (!seenGroups.add(keyText)) continue

                val stepsSet = dice.toMutableSet()
                if (kind == MoveKind.MOVE && dice.size == 2) {
                    stepsSet.add(dice[0] + dice[1])
                }
                for (steps in stepsSet.sorted()) {
                    // El grafo genera Ruta Recta y Ruta Segura en cada 14
                    // ajena, nunca la propia, y exige exacto en el zigzag 7.
                    val walks = PoleanaRouteGraph.walk(player.color, piece.node, steps)
                    for (walk in walks) {
                        val target = walk.target
                        val pathAfterOrigin = walk.path.drop(1)
                        // Ninguna torre entra ni atraviesa una casa/zona
                        // segura: ahí solo reos solos, uno por casilla.
                        if (candidate.size > 1 &&
                            pathAfterOrigin.any { it.kind == RouteNodeKind.SAFE }
                        ) {
                            continue
                        }
                        val safeOccupied = pathAfterOrigin
                            .filter { it.kind == RouteNodeKind.SAFE }
                            .any { node ->
                                players.any { owner ->
                                    owner.pieces.any { other ->
                                        other.nodeId == node.id &&
                                            !(owner.playerIndex == player.playerIndex &&
                                                other.id in candidate.map { it.id })
                                    }
                                }
                            }
                        if (safeOccupied) continue
                        if (pathBlockedByTower(pathAfterOrigin)) continue
                        if (!destinationOk(
                                player,
                                target,
                                candidate.size,
                                candidate.map { it.id }.toSet()
                            )
                        ) {
                            continue
                        }
                        val captured = captureAt(target)
                        moves.add(
                            Move(
                                pieceIds = candidate.map { it.id },
                                kind = kind,
                                steps = steps,
                                targetProgress = piece.progress + steps,
                                targetNodeId = target.id,
                                pathNodeIds = walk.path.drop(1).map { it.id },
                                routeChoices = walk.choices,
                                capturedPlayerIndex = captured?.playerIndex,
                                capturedPieceId = captured?.id,
                                captureConsumesBothDice = captured != null &&
                                    kind == MoveKind.MOVE &&
                                    dice.size == 2 &&
                                    steps == dice[0] + dice[1]
                            )
                        )
                    }
                }
            }
        }
        return moves.distinct()
    }

    fun rollDice(d1: Int? = null, d2: Int? = null) {
        check(canRoll) { "No se puede tirar ahora" }
        val v1 = d1 ?: (random.nextInt(6) + 1)
        val v2 = d2 ?: (random.nextInt(6) + 1)
        die1 = v1
        die2 = v2
        remainingDice = mutableListOf(v1, v2)
        lastRollWasDouble = v1 == v2
        consecutiveDoubles = if (lastRollWasDouble) consecutiveDoubles + 1 else 0
        if (consecutiveDoubles >= 3) {
            // Penalización existente (sin decisión canónica): regresa al
            // patio el reo más adelantado.
            val furthest = currentPlayer.pieces
                .filter { !it.inPatio && !it.isFree }
                .maxByOrNull { it.progress }
            furthest?.let { sendToPatio(it) }
            remainingDice.clear()
            pendingBonus = 0
            consecutiveDoubles = 0
            lastRollWasDouble = false
            endTurn()
        }
    }

    private fun sendToPatio(piece: Piece) {
        piece.progress = -1
        piece.nodeId = PoleanaRouteGraph.PATIO_ID
    }

    /** Aplica una jugada legal. Avanza el turno automáticamente cuando se agotan los dados. */
    fun applyMove(move: Move) {
        val legal = legalMoves()
        val chosen = legal.firstOrNull { it == move }
            ?: error("Jugada no legal: ${move.label}")
        val player = currentPlayer

        for (id in chosen.pieceIds) {
            player.pieces[id].progress = chosen.targetProgress
            player.pieces[id].nodeId = chosen.targetNodeId
        }

        if (chosen.isCapture) {
            val rival = players[chosen.capturedPlayerIndex!!].pieces[chosen.capturedPieceId!!]
            sendToPatio(rival)
            // Cadena canónica: si el propio avance +10 captura otra vez,
            // desencadena otro +10, repetible mientras la captura sea legal.
            if (chosen.captureConsumesBothDice || chosen.kind == MoveKind.BONUS) {
                pendingBonus = CAPTURE_BONUS
            }
        }

        when (chosen.kind) {
            MoveKind.BONUS -> if (!chosen.isCapture) pendingBonus = 0
            MoveKind.EXIT_START, MoveKind.EXIT_THREE, MoveKind.EXIT_SIX, MoveKind.EXIT_TOWER -> {
                remainingDice.clear()
            }
            MoveKind.MOVE -> {
                if (remainingDice.size == 2 && chosen.steps == remainingDice[0] + remainingDice[1]) {
                    remainingDice.clear()
                } else {
                    val idx = remainingDice.indexOf(chosen.steps)
                    if (idx >= 0) remainingDice.removeAt(idx)
                }
            }
        }

        if (player.hasWon) {
            winnerIndex = player.playerIndex
            remainingDice.clear()
            pendingBonus = 0
            return
        }

        if (pendingBonus > 0 && legalMoves().isEmpty()) {
            pendingBonus = 0
        }
        if (remainingDice.isEmpty() && pendingBonus == 0) {
            endTurn()
        } else if (pendingBonus == 0 && legalMoves().isEmpty()) {
            remainingDice.clear()
            endTurn()
        }
    }

    fun passTurn() {
        if (isGameOver) return
        remainingDice.clear()
        pendingBonus = 0
        endTurn()
    }

    private fun endTurn() {
        die1 = null
        die2 = null
        remainingDice.clear()
        if (lastRollWasDouble) {
            lastRollWasDouble = false
            return
        }
        currentPlayerIndex = (currentPlayerIndex + 1) % players.size
    }

    // --- Utilidades para tests ---
    /** Coloca la ficha en el progreso [progress] de la ruta recta (61 = meta 7). */
    fun setPieceProgressForTest(playerIndex: Int, pieceId: Int, progress: Int) {
        val piece = players[playerIndex].pieces[pieceId]
        if (progress < 0) {
            sendToPatio(piece)
            return
        }
        val route = PoleanaRouteGraph.fullRoute(players[playerIndex].color, preferSafe = false)
        require(progress in route.indices) { "Progreso recto fuera de rango: $progress" }
        piece.progress = progress
        piece.nodeId = route[progress].id
    }

    fun setPieceNodeForTest(playerIndex: Int, pieceId: Int, nodeId: String, progress: Int) {
        val piece = players[playerIndex].pieces[pieceId]
        piece.progress = progress
        piece.nodeId = nodeId
    }

    fun setDiceForTest(d1: Int, d2: Int) {
        die1 = d1
        die2 = d2
        remainingDice = mutableListOf(d1, d2)
        lastRollWasDouble = d1 == d2
    }

    fun setCurrentPlayerForTest(index: Int) {
        currentPlayerIndex = index
    }

    companion object {
        const val CIRCUIT_SIZE = 60
        /** Movimientos X → zigzag 7 por la ruta recta. */
        const val STRAIGHT_ROUTE_MOVES = 61
        /** Movimientos X → zigzag 7 entrando a las tres casas ajenas. */
        const val SAFE_ROUTE_MOVES = 70
        const val CAPTURE_BONUS = 10
        /** Policías Corruptos: desactivados por defecto; sin modo en esta app. */
        const val CORRUPT_POLICE_ENABLED_BY_DEFAULT = false
    }
}
