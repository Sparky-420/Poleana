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
        if (m.reachesMeta) s += 90
        s += m.targetProgress
        val target = m.targetNode
        if (game.isSafeNode(target)) s += 30
        // La Ruta Segura protege, aunque cuesta +3 frente a la recta.
        if (RouteChoice.SAFE in m.routeChoices) s += 8
        if (!m.reachesMeta && game.piecesAt(player, m.targetNodeId).size == 1) {
            s += 25
        }
        if (target.kind == RouteNodeKind.PERIMETER && !game.isSafeNode(target)) {
            val myCircuit = requireNotNull(target.circuitIndex)
            for (rival in game.players) {
                if (rival.playerIndex == player.playerIndex) continue
                for (rp in rival.pieces) {
                    if (!rp.onCircuit) continue
                    val rivalCircuit = requireNotNull(rp.node.circuitIndex)
                    val behind = Math.floorMod(myCircuit - rivalCircuit, PoleanaGame.CIRCUIT_SIZE)
                    if (behind in 1..6) s -= 15
                }
            }
        }
        return s
    }

    return moves.maxByOrNull { score(it) }
}
