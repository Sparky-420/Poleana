package com.daniel.poleana

import com.daniel.poleana.game.BoardCoord
import com.daniel.poleana.game.MoveKind
import com.daniel.poleana.game.PoleanaRouteGraph
import com.daniel.poleana.game.RULES_TEXT
import com.daniel.poleana.game.RouteChoice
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
    fun `salir con suma 6 a la X`() {
        val g = newGame()
        g.setDiceForTest(5, 1)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.kind == MoveKind.EXIT_START && it.targetProgress == 0 })
        val move = moves.first { it.kind == MoveKind.EXIT_START }
        g.applyMove(move)
        val piece = g.players[0].pieces[move.pieceIds.first()]
        assertEquals(0, piece.progress)
        assertEquals("PERIMETER:0", piece.nodeId)
        assertEquals(BoardCoord(7.0, 1.0), piece.node.coord)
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
    fun `doble 6 una ficha a la 6 o dos en torre a la X`() {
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
    fun `comer exacto devuelve al patio y da +10 con una ficha`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        g.setPieceProgressForTest(1, 0, 53)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val captures = g.legalMoves().filter { it.isCapture }
        assertTrue(captures.isNotEmpty())
        g.applyMove(captures.first())
        assertEquals(-1, g.players[1].pieces[0].progress)
        assertEquals(PoleanaRouteGraph.PATIO_ID, g.players[1].pieces[0].nodeId)
        assertTrue(g.players[1].pieces[0].inPatio)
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
    fun `si quedan fichas en el patio no se permite golpear con ese tiro`() {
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
    fun `meta zigzag 7 con numero exacto sin casilla extra`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 60)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(1, 2)
        val moves = g.legalMoves()
        assertTrue(moves.any { it.targetProgress == 61 && it.reachesMeta })
        assertTrue(moves.any { it.targetNodeId == "META:BLUE:7" })
        assertFalse(moves.any { it.targetProgress > 61 })

        val g2 = newGame()
        g2.setPieceProgressForTest(0, 0, 60)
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
    fun `victoria con 4 fichas en el zigzag 7`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 61)
        g.setPieceProgressForTest(0, 1, 61)
        g.setPieceProgressForTest(0, 2, 61)
        g.setPieceProgressForTest(0, 3, 60)
        g.setDiceForTest(1, 2)
        val move = g.legalMoves().first { it.targetProgress == 61 }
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
        g.setPieceProgressForTest(0, 0, 60)
        g.setDiceForTest(2, 3)
        assertTrue(g.legalMoves().isEmpty())
        g.passTurn()
        assertEquals(1, g.currentPlayerIndex)
    }

    // --- Pruebas mínimas compartidas del reglamento canónico ---

    @Test
    fun `canonico 1 perimetro 60 y X 3 6 9 de los cuatro colores`() {
        assertEquals(60, PoleanaRouteGraph.perimeter.size)
        assertEquals(60, PoleanaRouteGraph.perimeter.map { it.coord }.toSet().size)
        val expected = mapOf(
            PlayerColor.BLUE to listOf(
                BoardCoord(7.0, 1.0), BoardCoord(10.0, 1.0),
                BoardCoord(13.0, 1.0), BoardCoord(1.0, 1.0)
            ),
            PlayerColor.RED to listOf(
                BoardCoord(16.0, 7.0), BoardCoord(16.0, 10.0),
                BoardCoord(16.0, 13.0), BoardCoord(16.0, 1.0)
            ),
            PlayerColor.YELLOW to listOf(
                BoardCoord(10.0, 16.0), BoardCoord(7.0, 16.0),
                BoardCoord(4.0, 16.0), BoardCoord(16.0, 16.0)
            ),
            PlayerColor.GREEN to listOf(
                BoardCoord(1.0, 10.0), BoardCoord(1.0, 7.0),
                BoardCoord(1.0, 4.0), BoardCoord(1.0, 16.0)
            )
        )
        for ((color, coords) in expected) {
            assertEquals(coords[0], PoleanaRouteGraph.xNode(color).coord)
            assertEquals(coords[1], PoleanaRouteGraph.threeNode(color).coord)
            assertEquals(coords[2], PoleanaRouteGraph.sixNode(color).coord)
            assertEquals(
                coords[3],
                PoleanaRouteGraph.perimeter[PoleanaRouteGraph.ownNineIndex(color)].coord
            )
        }
        // Azul a la izquierda, Amarillo a la derecha (sin intercambio).
        assertEquals(1.0, PoleanaRouteGraph.xNode(PlayerColor.BLUE).coord.col, 0.0)
        assertEquals(16.0, PoleanaRouteGraph.xNode(PlayerColor.YELLOW).coord.col, 0.0)
    }

    @Test
    fun `canonico 3 coordenadas exactas de casas y meta zigzag`() {
        fun coords(nodes: List<com.daniel.poleana.game.RouteNode>) = nodes.map { it.coord }
        assertEquals(
            listOf(
                BoardCoord(6.0, 2.0), BoardCoord(6.5, 3.0), BoardCoord(7.5, 3.0),
                BoardCoord(8.5, 3.0), BoardCoord(9.5, 3.0), BoardCoord(10.5, 3.0),
                BoardCoord(11.0, 2.0)
            ),
            coords(PoleanaRouteGraph.safeCells.getValue(PlayerColor.BLUE))
        )
        assertEquals(
            BoardCoord(15.0, 11.0),
            PoleanaRouteGraph.safeCells.getValue(PlayerColor.RED).last().coord
        )
        assertEquals(
            BoardCoord(6.0, 15.0),
            PoleanaRouteGraph.safeCells.getValue(PlayerColor.YELLOW).last().coord
        )
        assertEquals(
            BoardCoord(2.0, 6.0),
            PoleanaRouteGraph.safeCells.getValue(PlayerColor.GREEN).last().coord
        )
        assertEquals(
            listOf(
                BoardCoord(2.0, 2.0), BoardCoord(2.0, 3.0), BoardCoord(3.0, 2.0),
                BoardCoord(3.0, 3.0), BoardCoord(3.0, 4.0), BoardCoord(4.0, 3.0),
                BoardCoord(4.0, 4.0)
            ),
            coords(PoleanaRouteGraph.metaCells.getValue(PlayerColor.BLUE))
        )
        assertEquals(
            BoardCoord(13.0, 4.0),
            PoleanaRouteGraph.metaCells.getValue(PlayerColor.RED).last().coord
        )
        assertEquals(
            BoardCoord(13.0, 13.0),
            PoleanaRouteGraph.metaCells.getValue(PlayerColor.YELLOW).last().coord
        )
        // Verde 5 y 6 sin intercambiar.
        assertEquals(
            BoardCoord(4.0, 14.0),
            PoleanaRouteGraph.metaCells.getValue(PlayerColor.GREEN)[4].coord
        )
        assertEquals(
            BoardCoord(3.0, 13.0),
            PoleanaRouteGraph.metaCells.getValue(PlayerColor.GREEN)[5].coord
        )
    }

    @Test
    fun `canonico 4 eleccion recta o segura en las tres 14 ajenas y nunca la propia`() {
        // Azul en la 14 de Rojo (índice 14), Amarillo (29) y Verde (44).
        for ((divergence, owner) in listOf(
            14 to PlayerColor.RED,
            29 to PlayerColor.YELLOW,
            44 to PlayerColor.GREEN
        )) {
            val g = newGame()
            g.setPieceProgressForTest(0, 0, divergence)
            releaseOtherPieces(g, 0)
            g.setDiceForTest(2, 3)
            val mine = g.legalMoves().filter { it.pieceIds == listOf(0) }
            assertTrue(
                "recta en $divergence",
                mine.any { RouteChoice.STRAIGHT in it.routeChoices }
            )
            assertTrue(
                "segura en $divergence",
                mine.any { RouteChoice.SAFE in it.routeChoices }
            )
            assertTrue(mine.any { it.label.contains("Ruta Recta") })
            assertTrue(mine.any { it.label.contains("Ruta Segura") })
            assertTrue(
                mine.filter { RouteChoice.SAFE in it.routeChoices }
                    .all { it.targetNodeId.startsWith("SAFE:${owner.name}:") }
            )
        }
        // La propia 14 (índice 59) nunca ofrece entrar a la casa propia, y el
        // recorrido real ni la alcanza: sale por el 9 propio en el paso 54.
        val own = PoleanaRouteGraph.walk(
            PlayerColor.BLUE,
            PoleanaRouteGraph.perimeter[PoleanaRouteGraph.divergenceIndex(PlayerColor.BLUE)],
            3
        )
        assertTrue(own.none { it.target.id.startsWith("SAFE:BLUE:") })
        val safeRoute = PoleanaRouteGraph.fullRoute(PlayerColor.BLUE, preferSafe = true)
        assertFalse(safeRoute.any { it.id.startsWith("SAFE:BLUE:") })
        assertFalse(
            safeRoute.any {
                it.circuitIndex == PoleanaRouteGraph.divergenceIndex(PlayerColor.BLUE)
            }
        )
    }

    @Test
    fun `canonico 5 atravesar casa completa y converger en el 4 en un tiro`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 14)
        releaseOtherPieces(g, 0)
        g.setDiceForTest(4, 4)
        val safe = g.legalMoves().first {
            it.pieceIds == listOf(0) && it.steps == 8 &&
                RouteChoice.SAFE in it.routeChoices
        }
        // 14 -> casa 1..7 -> 4 perimetral de Rojo (índice 19, (16,11)).
        assertEquals("PERIMETER:19", safe.targetNodeId)
        assertEquals(BoardCoord(16.0, 11.0), safe.targetNode.coord)
        assertEquals(
            (1..7).map { "SAFE:RED:$it" } + "PERIMETER:19",
            safe.pathNodeIds
        )
        // Y pasando del 4 en el mismo tiro.
        val g2 = newGame()
        g2.setPieceProgressForTest(0, 0, 14)
        releaseOtherPieces(g2, 0)
        g2.setDiceForTest(4, 5)
        assertTrue(
            g2.legalMoves().any {
                it.pieceIds == listOf(0) && it.steps == 9 &&
                    RouteChoice.SAFE in it.routeChoices &&
                    it.targetNodeId == "PERIMETER:20"
            }
        )
    }

    @Test
    fun `canonico 6 conteo 61 por recta y 70 por tres casas ajenas`() {
        for (color in PlayerColor.entries) {
            val straight = PoleanaRouteGraph.fullRoute(color, preferSafe = false)
            val safe = PoleanaRouteGraph.fullRoute(color, preferSafe = true)
            assertEquals(61, straight.size - 1)
            assertEquals(70, safe.size - 1)
            assertEquals("META:${color.name}:7", straight.last().id)
            assertEquals("META:${color.name}:7", safe.last().id)
            assertFalse(straight.any { it.id.startsWith("SAFE:") })
            val foreignOwners = safe
                .filter { it.id.startsWith("SAFE:") }
                .map { it.color }
                .toSet()
            assertEquals(3, foreignOwners.size)
            assertFalse(color in foreignOwners)
        }
        assertTrue(PoleanaRouteGraph.validate())
    }

    @Test
    fun `canonico 7 patio logico de 76 y anclas dentro del patio`() {
        assertEquals(76, PoleanaRouteGraph.patioCells.size)
        assertEquals(76, PoleanaRouteGraph.patioCells.toSet().size)
        for (anchors in PoleanaRouteGraph.patioAnchors.values) {
            assertTrue(anchors.all { it in PoleanaRouteGraph.patioCells })
        }
        // Sin traslape con perímetro, casas ni meta.
        val playable = (
            PoleanaRouteGraph.perimeter.map { it.coord } +
                PoleanaRouteGraph.safeCells.values.flatten().map { it.coord } +
                PoleanaRouteGraph.metaCells.values.flatten().map { it.coord }
            ).toSet()
        assertTrue(PoleanaRouteGraph.patioCells.none { it in playable })
    }

    @Test
    fun `canonico 8 sin meta morada ni coordenada extra`() {
        val purple = setOf(
            BoardCoord(6.0, 6.0), BoardCoord(6.0, 11.0),
            BoardCoord(11.0, 11.0), BoardCoord(11.0, 6.0)
        )
        val allNodes = PoleanaRouteGraph.perimeter +
            PoleanaRouteGraph.safeCells.values.flatten() +
            PoleanaRouteGraph.metaCells.values.flatten()
        assertTrue(allNodes.none { it.coord in purple })
        assertTrue(RULES_TEXT.contains("META: las 7 posiciones zigzag"))
        assertTrue(RULES_TEXT.contains("CASA / ZONA SEGURA"))
        assertTrue(RULES_TEXT.contains("PATIO: las 76 casillas"))
        assertTrue(RULES_TEXT.contains("CÁRCEL: toda la interfaz"))
        assertFalse(RULES_TEXT.contains("casilla 0"))
        assertFalse(RULES_TEXT.contains("hueco del centro"))
    }

    @Test
    fun `bono +10 respeta la divergencia recta o segura`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 11)
        releaseOtherPieces(g, 0)
        // Rival parado en la 14 de Rojo (índice 14), casilla no segura.
        g.setPieceNodeForTest(1, 0, "PERIMETER:14", 59)
        g.setDiceForTest(1, 2)
        val capture = g.legalMoves().first { it.isCapture && it.steps == 3 }
        g.applyMove(capture)
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
        val bonus = g.legalMoves().filter { it.pieceIds == listOf(0) }
        assertTrue(bonus.any { RouteChoice.STRAIGHT in it.routeChoices })
        assertTrue(bonus.any { RouteChoice.SAFE in it.routeChoices })
    }

    @Test
    fun `decision 2026-12-31 bono +10 encadena capturas y da otro +10`() {
        val g = newGame()
        g.setPieceProgressForTest(0, 0, 5)
        releaseOtherPieces(g, 0)
        // Tres rivales solos en la ruta recta de Azul: índices 8, 18 y 28.
        g.setPieceNodeForTest(1, 0, "PERIMETER:8", 53)
        g.setPieceNodeForTest(1, 1, "PERIMETER:18", 3)
        g.setPieceNodeForTest(1, 2, "PERIMETER:28", 13)
        g.setDiceForTest(1, 2)

        val firstCapture = g.legalMoves().first {
            it.pieceIds == listOf(0) && it.isCapture && it.steps == 3
        }
        g.applyMove(firstCapture)
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
        assertTrue(g.players[1].pieces[0].inPatio)

        val chainedCapture = g.legalMoves().first {
            it.pieceIds == listOf(0) && it.kind == MoveKind.BONUS && it.isCapture
        }
        assertEquals(18, chainedCapture.targetProgress)
        g.applyMove(chainedCapture)
        // La captura hecha con el bono desencadena otro bono completo.
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
        assertTrue(g.players[1].pieces[1].inPatio)
        assertEquals(0, g.currentPlayerIndex)

        val secondChain = g.legalMoves().first {
            it.pieceIds == listOf(0) && it.kind == MoveKind.BONUS && it.isCapture
        }
        assertEquals(28, secondChain.targetProgress)
        g.applyMove(secondChain)
        assertEquals(PoleanaGame.CAPTURE_BONUS, g.pendingBonus)
        assertTrue(g.players[1].pieces[2].inPatio)
    }

    @Test
    fun `decision 2026-12-31 torre no entra a casa segura y debe separarse`() {
        val g = newGame()
        // Torre de Azul en la divergencia 14 de Rojo.
        g.setPieceProgressForTest(0, 0, 14)
        g.setPieceProgressForTest(0, 1, 14)
        g.setPieceProgressForTest(0, 2, 30)
        g.setPieceProgressForTest(0, 3, 40)
        g.setDiceForTest(2, 3)
        val moves = g.legalMoves()
        val towerMoves = moves.filter { it.pieceIds.size == 2 }
        assertTrue(towerMoves.isNotEmpty())
        assertTrue(towerMoves.none { RouteChoice.SAFE in it.routeChoices })
        assertTrue(towerMoves.none { it.pathNodeIds.any { node -> node.startsWith("SAFE:") } })
        assertTrue(towerMoves.any { RouteChoice.STRAIGHT in it.routeChoices })
        // Separada, una sola ficha sí puede entrar a la casa ajena.
        assertTrue(
            moves.any {
                it.pieceIds == listOf(0) && RouteChoice.SAFE in it.routeChoices
            }
        )

        // Uno por casilla: no se puede caer en una casa ya ocupada.
        val occupied = newGame()
        occupied.setPieceProgressForTest(0, 0, 14)
        occupied.setPieceNodeForTest(0, 1, "SAFE:RED:2", 16)
        occupied.setPieceProgressForTest(0, 2, 30)
        occupied.setPieceProgressForTest(0, 3, 40)
        occupied.setDiceForTest(2, 3)
        assertTrue(
            occupied.legalMoves().none {
                it.pieceIds == listOf(0) && it.steps == 2 &&
                    RouteChoice.SAFE in it.routeChoices
            }
        )
    }

    @Test
    fun `decision 2026-12-31 policias corruptos desactivados por defecto`() {
        assertFalse(PoleanaGame.CORRUPT_POLICE_ENABLED_BY_DEFAULT)
        assertTrue(RULES_TEXT.contains("Policías Corruptos: desactivados por defecto"))
        assertTrue(RULES_TEXT.contains("no\n  hay modo jugable de Policías Corruptos"))
        assertTrue(RULES_TEXT.contains("desencadena otro"))
        assertTrue(RULES_TEXT.contains("No\n  pueden entrar a la casa/zona segura"))
    }
}
