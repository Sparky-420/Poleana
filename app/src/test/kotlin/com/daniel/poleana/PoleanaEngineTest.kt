package com.daniel.poleana

import com.daniel.poleana.game.MoveKind
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.game.PoleanaGame
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PoleanaEngineTest {

    private fun newGame(players: Int = 2): PoleanaGame {
        val colors = PlayerColor.entries
        return PoleanaGame(
            configs = List(players) { i ->
                PlayerConfig(name = "J$i", color = colors[i])
            }
        )
    }

    private fun releaseOtherPieces(g: PoleanaGame, playerIndex: Int, except: Int = 0) {
        val positions = listOf(10, 20, 30, 40)
        for (id in 0 until 4) {
            if (id != except) g.setPieceProgressForTest(playerIndex, id, positions[id])
        }
    }

    @Test
    fun `salir con suma 6 a la casilla 0`() {
        val g = newGame()
        g.setDiceForTest(5, 1)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.kind == MoveKind.EXIT_START && it.targetProgress == 0 })
        val move = moves.first { it.kind == MoveKind.EXIT_START }
        g.applyMove(move)
        assertEquals(0, g.players[0].pieces[move.pieceIds.first()].progress)
    }

    @Test
    fun `salir con 6 y 3 directo a la casilla 3`() {
        val g = newGame()
        g.setDiceForTest(6, 3)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.kind == MoveKind.EXIT_THREE && it.targetProgress == 3 })
        val move = moves.first { it.kind == MoveKind.EXIT_THREE }
        g.applyMove(move)
        assertEquals(3, g.players[0].pieces[move.pieceIds.first()].progress)
    }

    @Test
    fun `doble 6 una ficha a la 6 o dos en torre a la 0`() {
        val g = newGame()
        g.setDiceForTest(6, 6)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.kind == MoveKind.EXIT_SIX && it.targetProgress == 6 })
        assertTrue(moves.any { it.kind == MoveKind.EXIT_TOWER && it.pieceIds.size == 2 })
        val tower = moves.first { it.kind == MoveKind.EXIT_TOWER }
        g.applyMove(tower)
        assertEquals(0, g.players[0].pieces[0].progress)
        assertEquals(0, g.players[0].pieces[1].progress)
        assertTrue(g.isTower(g.players[0].pieces[0]))
    }

    @Test
    fun `comer exacto devuelve a la carcel y da +10 con una ficha`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        g.setPieceProgressForTest(1, 0, 53)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val captures = g.legalMoves().filter { it.isCapture }
        assertTrue(captures.isNotEmpty())
        g.applyMove(captures.first())
        assertEquals(-1, g.players[1].pieces[0].progress)
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
        val bonusMoves = g.legalMoves()
        assertTrue(bonusMoves.isNotEmpty())
        assertTrue(bonusMoves.all { it.kind == MoveKind.BONUS })
        assertTrue(bonusMoves.all { it.steps == 10 })
    }

    @Test
    fun `doble seis salir directo al 6 y golpear consume ambos dados y da +10`() {
        val g = newGame()
        g.setPieceProgressForTest(1, 0, 51)
        g.setDiceForTest(6, 6)
        val exitAndCapture = g.legalMoves().single { it.kind == MoveKind.EXIT_SIX && it.isCapture }
        g.applyMove(exitAndCapture)
        assertEquals(6, g.players[0].pieces[0].progress)
        assertEquals(-1, g.players[1].pieces[0].progress)
        assertTrue(g.remainingDice.isEmpty())
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
    }

    @Test
    fun `capturar usando un solo dado no genera premio +10`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        g.setPieceProgressForTest(1, 0, 51)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val capture = g.legalMoves().first { it.isCapture }
        assertEquals(1, capture.steps)
        g.applyMove(capture)
        assertEquals(-1, g.players[1].pieces[0].progress)
        assertEquals(0, g.pendingBonus)
    }

    @Test
    fun `si quedan fichas en la carcel no se permite golpear con ese tiro`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        g.setPieceProgressForTest(1, 0, 51)
        g.setDiceForTest(1, 2)
        assertTrue(g.legalMoves().isEmpty())
    }

    @Test
    fun `salir tiene prioridad sobre avanzar cuando no hay golpe`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 10)
        g.setDiceForTest(5, 1)
        val moves = g.legalMoves()
        assertTrue(moves.isNotEmpty())
        assertTrue(moves.all { it.kind == MoveKind.EXIT_START })
    }

    @Test
    fun `casilla segura protege no se puede comer`() {
        val g = newGame()
        g.setPieceProgressForTest(1, 0, 0)
        g.setPieceProgressForTest(0, 0, 12)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val toSafe = g.legalMoves().filter { it.targetProgress == 15 }
        assertTrue(toSafe.isNotEmpty())
        assertTrue(toSafe.all { !it.isCapture })
        g.applyMove(toSafe.first())
        assertEquals(0, g.players[1].pieces[0].progress)
    }

    @Test
    fun `apilamiento ilegal de tres fichas nunca se mueve como torre`() {
        val g = newGame(players = 3)
        g.setCurrentPlayerForTest(2)
        g.setPieceProgressForTest(2, 0, 20)
        g.setPieceProgressForTest(2, 1, 20)
        g.setPieceProgressForTest(2, 2, 20)
        g.setPieceProgressForTest(2, 3, 30)
        g.setDiceForTest(1, 2)
        val moves = g.legalMoves()
        assertTrue(moves.isNotEmpty())
        assertTrue(moves.all { it.pieceIds.size == 1 })
        g.applyMove(moves.first())
        val atOrigin = g.players[2].pieces.filter { it.progress == 20 }
        assertEquals(2, atOrigin.size)
        assertTrue(g.isTower(atOrigin.first()))
    }

    @Test
    fun `torre bloquea el paso de un rival y no se puede comer`() {
        val g = newGame()
        g.setPieceProgressForTest(1, 0, 50)
        g.setPieceProgressForTest(1, 1, 50)
        g.setPieceProgressForTest(0, 0, 2)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 3)
        val moves = g.legalMoves()
        assertTrue(moves.none { it.targetProgress == 5 })
        assertTrue(moves.none { it.targetProgress == 6 })
        assertFalse(moves.any { it.isCapture })
    }

    @Test
    fun `meta con numero exacto`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 68)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.targetProgress == 69 })
        assertFalse(moves.any { it.targetProgress > 69 })

        val g2 = newGame()
        g2.setPieceProgressForTest(0, 0, 68)
        releaseOtherPieces(g2, 0)
        g2.setDiceForTest(2, 3)
        assertTrue(g2.legalMoves().none { 0 in it.pieceIds })
    }

    @Test
    fun `dobles dan turno extra`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 1, 20)
        g.setPieceProgressForTest(0, 2, 30)
        g.setPieceProgressForTest(0, 3, 40)
        g.setPieceProgressForTest(0, 0, 10)
        g.setDiceForTest(3, 3)
        val move = g.legalMoves().first { it.steps == 3 }
        g.applyMove(move)
        assertEquals(0, g.currentPlayerIndex)
        assertEquals(listOf(3), g.remainingDice)
    }

    @Test
    fun `victoria con 4 fichas libres`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 69)
        g.setPieceProgressForTest(0, 1, 69)
        g.setPieceProgressForTest(0, 2, 69)
        g.setPieceProgressForTest(0, 3, 68)
        g.setDiceForTest(1, 2)
        val move = g.legalMoves().first { it.targetProgress == 69 }
        g.applyMove(move)
        assertTrue(g.isGameOver)
        assertEquals(0, g.winnerIndex)
    }

    @Test
    fun `una torre de dos puede moverse junta o desacoplar una ficha`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 10)
        g.setPieceProgressForTest(0, 1, 10)
        g.setPieceProgressForTest(0, 2, 30)
        g.setPieceProgressForTest(0, 3, 40)
        g.setDiceForTest(2, 3)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.pieceIds.size == 2 })
        assertTrue(moves.any { it.pieceIds == listOf(0) })
        assertTrue(moves.any { it.pieceIds == listOf(1) })
        val split = moves.first { it.pieceIds == listOf(0) }
        g.applyMove(split)
        assertTrue(g.players[0].pieces[0].progress != 10)
        assertEquals(10, g.players[0].pieces[1].progress)
    }

    @Test
    fun `sin jugada legal el turno pasa`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 68)
        g.setDiceForTest(2, 3)
        assertTrue(g.legalMoves().isEmpty())
        g.passTurn()
        assertEquals(1, g.currentPlayerIndex)
    }
    @Test
    fun `colores respetan las esquinas canonicas del plano`() {
        assertEquals(0, com.daniel.poleana.game.BoardGeometry.sideOf(PlayerColor.RED))
        assertEquals(3, com.daniel.poleana.game.BoardGeometry.sideOf(PlayerColor.BLUE))
        assertEquals(2, com.daniel.poleana.game.BoardGeometry.sideOf(PlayerColor.GREEN))
        assertEquals(1, com.daniel.poleana.game.BoardGeometry.sideOf(PlayerColor.YELLOW))
        assertEquals(0, PlayerColor.RED.startOffset)
        assertEquals(45, PlayerColor.BLUE.startOffset)
        assertEquals(30, PlayerColor.GREEN.startOffset)
        assertEquals(15, PlayerColor.YELLOW.startOffset)
    }
}
