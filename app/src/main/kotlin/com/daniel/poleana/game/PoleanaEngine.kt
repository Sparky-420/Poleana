package com.daniel.poleana.game

import kotlin.random.Random

enum class PlayerColor(val label: String, val startOffset: Int, val protocolName: String) {
    RED("Rojo", 0, "red"),
    BLUE("Azul", 15, "blue"),
    GREEN("Verde", 30, "green"),
    YELLOW("Amarillo", 45, "yellow");
}

data class Piece(
    val id: Int,
    val playerIndex: Int,
    /** -1 cárcel, 0..54 circuito, 55..68 escalera y zona segura, 69 libre. */
    var progress: Int = -1
) {
    val inJail: Boolean get() = progress == -1
    val isFree: Boolean get() = progress == PoleanaGame.FINISH_PROGRESS
    val inLadder: Boolean get() = progress in PoleanaGame.HOME_START until PoleanaGame.FINISH_PROGRESS
    val onCircuit: Boolean get() = progress in 0..PoleanaGame.LAST_CIRCUIT_PROGRESS
}

class Player(
    val name: String,
    val color: PlayerColor,
    val isCpu: Boolean,
    val playerIndex: Int
) {
    val pieces: List<Piece> = List(4) { i -> Piece(id = i, playerIndex = playerIndex) }

    val hasWon: Boolean get() = pieces.all { it.isFree }
    val freeCount: Int get() = pieces.count { it.isFree }
    val jailCount: Int get() = pieces.count { it.inJail }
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
    val targetProgress: Int,
    val capturedPlayerIndex: Int? = null,
    val capturedPieceId: Int? = null,
    /** El golpe solo genera premio si la captura consumió ambos dados. */
    val captureConsumesBothDice: Boolean = false
) {
    val isCapture: Boolean get() = capturedPieceId != null

    val label: String
        get() = when (kind) {
            MoveKind.EXIT_START -> "Salir a la casilla 0"
            MoveKind.EXIT_THREE -> "Salir directo a la casilla 3"
            MoveKind.EXIT_SIX -> "Salir a la casilla 6"
            MoveKind.EXIT_TOWER -> "Salir 2 fichas en torre a la casilla 0"
            MoveKind.BONUS -> "Bonus +10"
            MoveKind.MOVE -> "Mover $steps"
        }

    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        if (other !is Move) return false
        return kind == other.kind &&
            steps == other.steps &&
            targetProgress == other.targetProgress &&
            pieceIds.size == other.pieceIds.size &&
            pieceIds.all { it in other.pieceIds } &&
            captureConsumesBothDice == other.captureConsumesBothDice
    }

    override fun hashCode(): Int {
        var result = kind.hashCode()
        result = 31 * result + steps
        result = 31 * result + targetProgress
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

    fun circuitIndexFor(player: Player, progress: Int): Int {
        require(progress in 0..LAST_CIRCUIT_PROGRESS)
        return (player.color.startOffset + progress) % CIRCUIT_SIZE
    }

    fun isSafeCircuit(circuitIndex: Int): Boolean = circuitIndex in safeCircuitCells

    fun isSafeProgress(player: Player, progress: Int): Boolean {
        if (progress !in 0..LAST_CIRCUIT_PROGRESS) return false
        return isSafeCircuit(circuitIndexFor(player, progress))
    }

    /** Fichas de [player] con ese progreso (1 o 2 si hay torre). */
    fun piecesAt(player: Player, progress: Int): List<Piece> =
        player.pieces.filter { it.progress == progress }

    /** Grupo (ficha sola o torre) al que pertenece [piece]. */
    fun groupOf(piece: Piece): List<Piece> {
        if (piece.inJail || piece.isFree) return listOf(piece)
        val group = piecesAt(players[piece.playerIndex], piece.progress)
        // Una torre válida contiene exactamente dos fichas.
        if (group.size > 2) return listOf(piece)
        return group
    }

    fun isTower(piece: Piece): Boolean = groupOf(piece).size == 2

    private fun rivalsAtCircuit(circuitIndex: Int): List<Piece> {
        val out = mutableListOf<Piece>()
        for (p in players) {
            if (p.playerIndex == currentPlayerIndex) continue
            for (piece in p.pieces) {
                if (piece.onCircuit && circuitIndexFor(p, piece.progress) == circuitIndex) {
                    out.add(piece)
                }
            }
        }
        return out
    }

    private fun rivalTowerAtCircuit(circuitIndex: Int): Boolean {
        val rivals = rivalsAtCircuit(circuitIndex)
        val byPlayer = mutableMapOf<Int, Int>()
        for (r in rivals) {
            byPlayer[r.playerIndex] = (byPlayer[r.playerIndex] ?: 0) + 1
        }
        return byPlayer.values.any { it >= 2 }
    }

    private fun pathBlockedByTower(player: Player, from: Int, steps: Int): Boolean {
        for (i in 1 until steps) {
            val intermediate = from + i
            if (intermediate in 0..LAST_CIRCUIT_PROGRESS) {
                if (rivalTowerAtCircuit(circuitIndexFor(player, intermediate))) {
                    return true
                }
            }
        }
        return false
    }

    private fun captureAt(player: Player, targetProgress: Int): Piece? {
        if (targetProgress !in 0..LAST_CIRCUIT_PROGRESS) return null
        if (isSafeProgress(player, targetProgress)) return null
        val circuit = circuitIndexFor(player, targetProgress)
        val rivals = rivalsAtCircuit(circuit)
        if (rivals.isEmpty()) return null
        if (rivals.size >= 2) return null
        return rivals.first()
    }

    private fun destinationOk(player: Player, targetProgress: Int): Boolean {
        if (targetProgress > FINISH_PROGRESS) return false
        if (targetProgress == FINISH_PROGRESS) return true
        if (targetProgress >= HOME_START) {
            return piecesAt(player, targetProgress).size < 2
        }
        if (targetProgress < 0) return false
        val circuit = circuitIndexFor(player, targetProgress)
        if (rivalTowerAtCircuit(circuit)) return false
        if (piecesAt(player, targetProgress).size >= 2) return false
        return true
    }

    /** Jugadas legales para el jugador en turno. */
    fun legalMoves(): List<Move> {
        if (isGameOver) return emptyList()
        val player = currentPlayer

        if (pendingBonus > 0) {
            val bonus = normalMoves(player, listOf(pendingBonus), MoveKind.BONUS)
            if (bonus.isNotEmpty()) return bonus
            pendingBonus = 0
        }

        // Regla obligatoria: mientras haya fichas en la cárcel, este tiro
        // solo puede utilizarse para sacar una.
        val jailed = player.pieces.filter { it.inJail }
        if (jailed.isNotEmpty()) {
            if (remainingDice.size != 2) return emptyList()
            val d1 = remainingDice[0]
            val d2 = remainingDice[1]
            val exits = mutableListOf<Move>()
            if (d1 + d2 == 6 && destinationOk(player, 0)) {
                exits.add(
                    Move(
                        pieceIds = listOf(jailed.first().id),
                        kind = MoveKind.EXIT_START,
                        steps = 0,
                        targetProgress = 0
                    )
                )
            }
            if (((d1 == 6 && d2 == 3) || (d1 == 3 && d2 == 6)) && destinationOk(player, 3)) {
                exits.add(
                    Move(
                        pieceIds = listOf(jailed.first().id),
                        kind = MoveKind.EXIT_THREE,
                        steps = 0,
                        targetProgress = 3
                    )
                )
            }
            if (d1 == 6 && d2 == 6) {
                if (destinationOk(player, 6)) {
                    val captured = captureAt(player, 6)
                    exits.add(
                        Move(
                            pieceIds = listOf(jailed.first().id),
                            kind = MoveKind.EXIT_SIX,
                            steps = 0,
                            targetProgress = 6,
                            capturedPlayerIndex = captured?.playerIndex,
                            capturedPieceId = captured?.id,
                            captureConsumesBothDice = captured != null
                        )
                    )
                }
                if (jailed.size >= 2 && piecesAt(player, 0).isEmpty()) {
                    exits.add(
                        Move(
                            pieceIds = listOf(jailed[0].id, jailed[1].id),
                            kind = MoveKind.EXIT_TOWER,
                            steps = 0,
                            targetProgress = 0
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
        val exits = moves.filter {
            it.kind == MoveKind.EXIT_START ||
                it.kind == MoveKind.EXIT_THREE ||
                it.kind == MoveKind.EXIT_SIX ||
                it.kind == MoveKind.EXIT_TOWER
        }
        if (exits.isNotEmpty()) return exits
        return moves.filter { it.kind == MoveKind.MOVE }
    }

    private fun normalMoves(player: Player, dice: List<Int>, kind: MoveKind): List<Move> {
        val moves = mutableListOf<Move>()
        val seenGroups = mutableSetOf<String>()
        for (piece in player.pieces) {
            if (piece.inJail || piece.isFree) continue
            val group = groupOf(piece)
            val candidateGroups = if (group.size == 2) {
                // La bonificación +10 mueve una torre completa; nunca la divide.
                if (kind == MoveKind.BONUS) listOf(group) else listOf(group, listOf(piece))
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
                    val target = piece.progress + steps
                    if (target > FINISH_PROGRESS) continue
                    if (pathBlockedByTower(player, piece.progress, steps)) continue
                    if (!destinationOk(player, target)) continue
                    if (candidate.size == 2 && target < FINISH_PROGRESS && piecesAt(player, target).isNotEmpty()) {
                        continue
                    }
                    val captured = captureAt(player, target)
                    moves.add(
                        Move(
                            pieceIds = candidate.map { it.id },
                            kind = kind,
                            steps = steps,
                            targetProgress = target,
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
        return moves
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
            // Regresa a prisión el reo más adelantado, no necesariamente el último movido.
            val furthest = currentPlayer.pieces
                .filter { !it.inJail && !it.isFree }
                .maxByOrNull { it.progress }
            furthest?.progress = -1
            remainingDice.clear()
            pendingBonus = 0
            consecutiveDoubles = 0
            lastRollWasDouble = false
            endTurn()
        }
    }

    /** Aplica una jugada legal. Avanza el turno automáticamente cuando se agotan los dados. */
    fun applyMove(move: Move) {
        val legal = legalMoves()
        val chosen = legal.firstOrNull { it == move }
            ?: error("Jugada no legal: ${move.label}")
        val player = currentPlayer

        for (id in chosen.pieceIds) {
            player.pieces[id].progress = chosen.targetProgress
        }

        if (chosen.isCapture) {
            val rival = players[chosen.capturedPlayerIndex!!].pieces[chosen.capturedPieceId!!]
            rival.progress = -1
            if (chosen.captureConsumesBothDice) pendingBonus = CAPTURE_BONUS
        }

        when (chosen.kind) {
            MoveKind.BONUS -> pendingBonus = 0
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
    fun setPieceProgressForTest(playerIndex: Int, pieceId: Int, progress: Int) {
        players[playerIndex].pieces[pieceId].progress = progress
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
        const val LAST_CIRCUIT_PROGRESS = 54
        const val HOME_START = 55
        const val STAIRS_SIZE = 7
        const val SAFE_ROW_SIZE = 7
        const val FINISH_PROGRESS = 69
        const val CAPTURE_BONUS = 10

        val safeCircuitCells: Set<Int> = setOf(
            0, 3, 9, 15, 18, 24, 30, 33, 39, 45, 48, 54
        )
    }
}
