package com.daniel.poleana

import com.daniel.poleana.board3d.BoardEvent
import com.daniel.poleana.board3d.decodeBoardEvent
import com.daniel.poleana.board3d.encodeMove
import com.daniel.poleana.board3d.encodeSetup
import com.daniel.poleana.board3d.encodeState
import com.daniel.poleana.board3d.jsCallFor
import com.daniel.poleana.board3d.moveChipLabel
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.game.PoleanaGame
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class BoardProtocolTest {

    private fun newGame(n: Int = 4): PoleanaGame = PoleanaGame(
        configs = List(n) { i ->
            PlayerConfig(name = "J$i", color = PlayerColor.entries[i], isCpu = i > 0)
        }
    )

    private fun releaseOtherPieces(g: PoleanaGame, playerIndex: Int, except: Int = 0) {
        val positions = listOf(10, 20, 30, 40)
        for (id in 0 until 4) {
            if (id != except) g.setPieceProgressForTest(playerIndex, id, positions[id])
        }
    }

    @Test
    fun `setup lleva jugadores colores y lado de camara`() {
        val g = newGame(3)
        val m = encodeSetup(g, viewer = PlayerColor.BLUE, followTurn = true, sound = false)
        assertEquals("setup", m.getString("type"))
        val players = m.getJSONArray("players")
        assertEquals(3, players.length())
        assertEquals("blue", players.getJSONObject(0).getString("color"))
        assertEquals("red", players.getJSONObject(1).getString("color"))
        assertEquals("yellow", players.getJSONObject(2).getString("color"))
        assertEquals("blue", m.getString("viewerColor"))
        assertTrue(m.getBoolean("followTurn"))
        assertFalse(m.getBoolean("sound"))
    }

    @Test
    fun `state incluye 16 fichas y dados`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 20)
        g.setPieceProgressForTest(0, 1, 30)
        g.setPieceProgressForTest(0, 2, 10)
        g.setPieceProgressForTest(0, 3, 40)
        g.setDiceForTest(4, 2)
        val s = encodeState(g, moves = g.legalMoves(), interactive = true)
        val pieces = s.getJSONArray("pieces")
        assertEquals(16, pieces.length())
        assertEquals(0, s.getInt("current"))
        assertTrue(s.isNull("winner"))
        val legal = s.getJSONArray("legalPieces")
        val legalList = List(legal.length()) { legal.getString(it) }
        assertTrue("0-2" in legalList)
    }

    @Test
    fun `chooseMove del tablero aplica la jugada correcta en el motor`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val moves = g.legalMoves()
        val s = encodeState(g, moves = moves, interactive = true, selectedKey = "0-0")
        val targets = s.getJSONArray("targets")
        var sumMoveIdx = -1
        for (i in 0 until targets.length()) {
            val t = targets.getJSONObject(i)
            if (t.getInt("progress") == 8) sumMoveIdx = t.getInt("move")
        }
        val event = decodeBoardEvent("""{"type":"chooseMove","move":$sumMoveIdx}""")
        assertTrue(event is BoardEvent.BoardChooseMove)
        g.applyMove(moves[(event as BoardEvent.BoardChooseMove).moveIndex])
        assertEquals(8, g.players[0].pieces[0].progress)
    }

    @Test
    fun `move codifica salida destino y ficha comida`() {
        val g = newGame(2)
        g.setPieceProgressForTest(0, 0, 24)
        releaseOtherPieces(g, 0)
        g.setPieceProgressForTest(1, 0, 12)
        g.setDiceForTest(1, 2)
        val cap = g.legalMoves().first { it.isCapture }
        val msg = encodeMove(7, g, cap)
        assertEquals("move", msg.getString("type"))
        assertEquals(7, msg.getInt("id"))
        assertEquals(24, msg.getInt("from"))
        assertEquals(27, msg.getInt("to"))
        val captured = msg.getJSONObject("captured")
        assertEquals(1, captured.getInt("p"))
        assertEquals(0, captured.getInt("id"))
        assertEquals("red", captured.getString("color"))
        assertEquals("PERIMETER:27", msg.getString("toNode"))
        assertTrue(msg.getJSONArray("path").length() > 0)
    }

    @Test
    fun `eventos del tablero se decodifican y lo invalido no rompe`() {
        assertTrue(decodeBoardEvent("""{"type":"ready"}""") is BoardEvent.BoardReady)
        val tap = decodeBoardEvent("""{"type":"pieceTap","p":1,"id":3}""")
        assertTrue(tap is BoardEvent.BoardPieceTap)
        assertEquals(3, (tap as BoardEvent.BoardPieceTap).pieceId)
        assertTrue(decodeBoardEvent("""{"type":"animDone","id":4}""") is BoardEvent.BoardAnimDone)
        val err = decodeBoardEvent("""{"type":"error","reason":"webgl"}""")
        assertEquals("webgl", (err as BoardEvent.BoardError).reason)
        assertTrue(decodeBoardEvent("no json") is BoardEvent.BoardUnknown)
        assertTrue(decodeBoardEvent("""{"type":"pieceTap"}""") is BoardEvent.BoardUnknown)
    }

    @Test
    fun `textos de opciones prioridad de salidas y movimientos`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        g.setDiceForTest(6, 6)
        val labels = g.legalMoves().map { moveChipLabel(g, it) }.toSet()
        assertTrue("Salir a la casilla 6" in labels)
        assertTrue("Torre en la X" in labels)
        assertFalse("Mover 6 · dado" in labels)

        val g3 = newGame()
        for (id in 1 until 4) g3.setPieceProgressForTest(0, id, 20 + id * 5)
        g3.setPieceProgressForTest(0, 0, 5)
        g3.setDiceForTest(6, 3)
        val l3 = g3.legalMoves().map { moveChipLabel(g3, it) }.toSet()
        assertTrue("Mover 6 · dado" in l3)
        assertTrue("Suma 9" in l3)
    }

    @Test
    fun `la llamada JS es una cadena JSON segura`() {
        val payload = JSONObject().apply {
            put("type", "state")
            put("name", "O'Neil \"x\"")
        }
        val js = jsCallFor(payload)
        assertTrue(js.startsWith("window.Board3D&&window.Board3D.receive(\""))
    }

    @Test
    fun `state y targets llevan nodo y ruta recta o segura`() {
        val g = newGame(2)
        // Azul parado en la 14 de Rojo: debe ofrecer Ruta Recta y Ruta Segura.
        g.setPieceProgressForTest(0, 0, 14)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(2, 3)
        val moves = g.legalMoves()
        val s = encodeState(g, moves = moves, interactive = true, selectedKey = "0-0")
        val piece0 = s.getJSONArray("pieces").getJSONObject(0)
        assertEquals("PERIMETER:14", piece0.getString("node"))
        assertEquals(16.0, piece0.getDouble("row"), 0.0)
        assertEquals(6.0, piece0.getDouble("col"), 0.0)
        val targets = s.getJSONArray("targets")
        val routes = (0 until targets.length())
            .map { targets.getJSONObject(it) }
            .filter { !it.isNull("route") }
            .map { it.getString("route") }
            .toSet()
        assertTrue("Ruta Recta" in routes)
        assertTrue("Ruta Segura" in routes)
        val labels = moves.map { moveChipLabel(g, it) }
        assertTrue(labels.any { it.contains("Ruta Segura") })
        assertTrue(labels.any { it.contains("Ruta Recta") })
    }
}
