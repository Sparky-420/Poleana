package com.daniel.poleana.board3d

import com.daniel.poleana.game.Move
import com.daniel.poleana.game.MoveKind
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PoleanaGame
import com.daniel.poleana.game.PoleanaRouteGraph
import org.json.JSONArray
import org.json.JSONObject

fun pieceTypeLabel(color: PlayerColor): String = when (color) {
    PlayerColor.RED -> "Peón"
    PlayerColor.BLUE -> "Torre"
    PlayerColor.GREEN -> "Alfil"
    PlayerColor.YELLOW -> "Caballo"
}

fun pieceKey(playerIndex: Int, pieceId: Int): String = "$playerIndex-$pieceId"

fun encodeSetup(
    game: PoleanaGame,
    viewer: PlayerColor,
    followTurn: Boolean,
    sound: Boolean
): JSONObject {
    val playersArray = JSONArray()
    for (p in game.players) {
        playersArray.put(
            JSONObject().apply {
                put("index", p.playerIndex)
                put("color", p.color.protocolName)
                put("name", p.name)
                put("isCpu", p.isCpu)
            }
        )
    }
    return JSONObject().apply {
        put("type", "setup")
        put("players", playersArray)
        put("viewerColor", viewer.protocolName)
        put("followTurn", followTurn)
        put("sound", sound)
    }
}

fun encodeState(
    game: PoleanaGame,
    moves: List<Move>,
    interactive: Boolean,
    selectedKey: String? = null
): JSONObject {
    val current = game.currentPlayerIndex
    val legal = linkedSetOf<String>()
    if (interactive) {
        for (m in moves) {
            for (id in m.pieceIds) {
                legal.add(pieceKey(current, id))
            }
        }
    }
    val targets = JSONArray()
    if (interactive && selectedKey != null) {
        val selectedId = selectedKey.split("-")[1].toInt()
        for (i in moves.indices) {
            val m = moves[i]
            if (selectedId !in m.pieceIds) continue
            targets.put(
                JSONObject().apply {
                    put("move", i)
                    put("player", current)
                    put("color", game.currentPlayer.color.protocolName)
                    put("progress", m.targetProgress)
                    put("node", m.targetNodeId)
                    put("row", m.targetNode.coord.row)
                    put("col", m.targetNode.coord.col)
                    put("route", m.routeLabel ?: JSONObject.NULL)
                    put("capture", m.isCapture)
                }
            )
        }
    }
    val piecesArray = JSONArray()
    for (p in game.players) {
        for (piece in p.pieces) {
            piecesArray.put(
                JSONObject().apply {
                    put("p", p.playerIndex)
                    put("id", piece.id)
                    put("progress", piece.progress)
                    put("node", piece.nodeId)
                    val coord = if (piece.inPatio) {
                        PoleanaRouteGraph.patioAnchors.getValue(p.color)[piece.id % 4]
                    } else {
                        piece.node.coord
                    }
                    put("row", coord.row)
                    put("col", coord.col)
                }
            )
        }
    }
    val legalArray = JSONArray()
    for (k in legal) legalArray.put(k)

    return JSONObject().apply {
        put("type", "state")
        put("current", current)
        put("pieces", piecesArray)
        put("legalPieces", legalArray)
        put("selected", if (interactive && selectedKey != null) selectedKey else JSONObject.NULL)
        put("targets", targets)
        val d1 = game.die1
        val d2 = game.die2
        if (d1 != null && d2 != null) {
            put("dice", JSONArray().apply { put(d1); put(d2) })
        } else {
            put("dice", JSONObject.NULL)
        }
        put("interactive", interactive)
        put("winner", game.winnerIndex ?: JSONObject.NULL)
    }
}

fun encodeRoll(id: Int, d1: Int, d2: Int): JSONObject = JSONObject().apply {
    put("type", "roll")
    put("id", id)
    put("d1", d1)
    put("d2", d2)
}

fun encodeMove(id: Int, game: PoleanaGame, move: Move): JSONObject {
    val player = game.currentPlayer
    val fromPiece = player.pieces[move.pieceIds.first()]
    val from = fromPiece.progress
    val capturedObj = if (move.isCapture) {
        val rival = game.players[move.capturedPlayerIndex!!]
        JSONObject().apply {
            put("p", rival.playerIndex)
            put("id", move.capturedPieceId)
            put("color", rival.color.protocolName)
        }
    } else {
        JSONObject.NULL
    }
    val pieceIdsArray = JSONArray()
    for (pid in move.pieceIds) pieceIdsArray.put(pid)

    return JSONObject().apply {
        put("type", "move")
        put("id", id)
        put("player", player.playerIndex)
        put("color", player.color.protocolName)
        put("pieceIds", pieceIdsArray)
        put("from", from)
        put("to", move.targetProgress)
        put("fromNode", fromPiece.nodeId)
        put("toNode", move.targetNodeId)
        put("route", move.routeLabel ?: JSONObject.NULL)
        val pathArray = JSONArray()
        for (nodeId in move.pathNodeIds) {
            val node = PoleanaRouteGraph.node(nodeId)
            pathArray.put(
                JSONObject().apply {
                    put("node", nodeId)
                    put("row", node.coord.row)
                    put("col", node.coord.col)
                }
            )
        }
        put("path", pathArray)
        put("captured", capturedObj)
    }
}

fun encodeOptions(followTurn: Boolean? = null, sound: Boolean? = null): JSONObject =
    JSONObject().apply {
        put("type", "options")
        if (followTurn != null) put("followTurn", followTurn)
        if (sound != null) put("sound", sound)
    }

fun moveChipLabel(game: PoleanaGame, m: Move): String {
    var label = when (m.kind) {
        MoveKind.EXIT_START -> "Salir a la X"
        MoveKind.EXIT_THREE -> "Salir a la casilla 3"
        MoveKind.EXIT_SIX -> "Salir a la casilla 6"
        MoveKind.EXIT_TOWER -> "Torre en la X"
        MoveKind.BONUS -> "Bonus +10"
        MoveKind.MOVE -> {
            val dice = game.remainingDice
            val isSum = dice.size == 2 &&
                m.steps == dice[0] + dice[1] &&
                m.steps !in dice
            if (isSum) "Suma ${m.steps}" else "Mover ${m.steps} · dado"
        }
    }
    m.routeLabel?.let { label += " · $it" }
    if (m.pieceIds.size == 2 && m.kind != MoveKind.EXIT_TOWER) {
        label += " · torre"
    }
    if (m.isCapture) label += " · come"
    if (m.reachesMeta) label += " · ¡meta zigzag 7!"
    return label
}

sealed interface BoardEvent {
    data object BoardReady : BoardEvent
    data class BoardError(val reason: String) : BoardEvent
    data class BoardPieceTap(val playerIndex: Int, val pieceId: Int) : BoardEvent
    data class BoardChooseMove(val moveIndex: Int) : BoardEvent
    data class BoardAnimDone(val id: Int) : BoardEvent
    data class BoardUnknown(val raw: String) : BoardEvent
}

fun decodeBoardEvent(raw: String): BoardEvent {
    return try {
        val data = JSONObject(raw)
        when (data.optString("type")) {
            "ready" -> BoardEvent.BoardReady
            "error" -> BoardEvent.BoardError(data.optString("reason", "desconocido"))
            "pieceTap" -> {
                if (!data.has("p") || !data.has("id")) return BoardEvent.BoardUnknown(raw)
                val p = data.optInt("p", Int.MIN_VALUE)
                val id = data.optInt("id", Int.MIN_VALUE)
                if (p == Int.MIN_VALUE || id == Int.MIN_VALUE) BoardEvent.BoardUnknown(raw)
                else BoardEvent.BoardPieceTap(p, id)
            }
            "chooseMove" -> {
                if (!data.has("move")) return BoardEvent.BoardUnknown(raw)
                val i = data.optInt("move", Int.MIN_VALUE)
                if (i == Int.MIN_VALUE) BoardEvent.BoardUnknown(raw)
                else BoardEvent.BoardChooseMove(i)
            }
            "animDone" -> {
                if (!data.has("id")) return BoardEvent.BoardUnknown(raw)
                val id = data.optInt("id", Int.MIN_VALUE)
                if (id == Int.MIN_VALUE) BoardEvent.BoardUnknown(raw)
                else BoardEvent.BoardAnimDone(id)
            }
            else -> BoardEvent.BoardUnknown(raw)
        }
    } catch (_: Exception) {
        BoardEvent.BoardUnknown(raw)
    }
}

fun jsCallFor(msg: JSONObject): String =
    "window.Board3D&&window.Board3D.receive(${JSONObject.quote(msg.toString())});"
