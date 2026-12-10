package com.daniel.poleana

import com.daniel.poleana.game.BranchingRoutes
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class BranchingRoutesTest {
    @Test
    fun `la bifurcacion verde ofrece recorrido seguro y rapido distintos`() {
        val junction = BranchingRoutes.greenFirstJunction
        val safe = BranchingRoutes.pathAt(junction, BranchingRoutes.Choice.SAFE)
        val fast = BranchingRoutes.pathAt(junction, BranchingRoutes.Choice.FAST)

        assertNotEquals(safe, fast)
        assertEquals(10, safe.size)
        assertEquals(4, fast.size)
        assertEquals(BranchingRoutes.Cell(11.0, 1.0), safe.last())
        assertEquals(BranchingRoutes.Cell(7.0, 1.0), fast.last())
    }

    @Test
    fun `verde conserva los tres corredores seguros en orden azul rojo amarillo`() {
        assertEquals(3, BranchingRoutes.greenSafeCorridors.size)
        assertEquals(
            listOf(
                BranchingRoutes.Cell(11.0, 1.0),
                BranchingRoutes.Cell(16.0, 11.0),
                BranchingRoutes.Cell(6.0, 16.0)
            ),
            BranchingRoutes.greenSafeRejoins
        )
        assertEquals(7, BranchingRoutes.greenSafeCorridors[0].size)
        assertEquals(7, BranchingRoutes.greenSafeCorridors[1].size)
        assertEquals(7, BranchingRoutes.greenSafeCorridors[2].size)
    }
}
