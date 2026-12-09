package com.daniel.poleana.game

fun chooseCpuMove(game: PoleanaGame): Move? {
    val moves = game.legalMoves()
    if (moves.isEmpty()) return null
    val player = game.currentPlayer

    fun score(m: Move): Int {
        var s = 0
        if (m.isCapture) s += 100
        when (m.kind) {
            MoveKind.EXIT_TOWER -> s += 80
            MoveKind.EXIT_THREE -> s += 70
            MoveKind.EXIT_START -> s += 60
            MoveKind.EXIT_SIX -> s += 50
            MoveKind.BONUS -> s += 40
            MoveKind.MOVE -> Unit
        }
        if (m.targetProgress == PoleanaGame.FINISH_PROGRESS) s += 90
        s += m.targetProgress
        if (m.targetProgress in 0..PoleanaGame.LAST_CIRCUIT_PROGRESS &&
            game.isSafeProgress(player, m.targetProgress)
        ) {
            s += 30
        }
        if (m.targetProgress in 0 until PoleanaGame.FINISH_PROGRESS) {
            val ownThere = game.piecesAt(player, m.targetProgress).size
            if (ownThere == 1) s += 25
        }
        if (m.targetProgress in 0..PoleanaGame.LAST_CIRCUIT_PROGRESS &&
            !game.isSafeProgress(player, m.targetProgress)
        ) {
            val myCircuit = game.circuitIndexFor(player, m.targetProgress)
            for (rival in game.players) {
                if (rival.playerIndex == player.playerIndex) continue
                for (rp in rival.pieces) {
                    if (!rp.onCircuit) continue
                    val rivalCircuit = game.circuitIndexFor(rival, rp.progress)
                    val behind = Math.floorMod(myCircuit - rivalCircuit, PoleanaGame.CIRCUIT_SIZE)
                    if (behind in 1..6) s -= 15
                }
            }
        }
        return s
    }

    return moves.maxByOrNull { score(it) }
}
