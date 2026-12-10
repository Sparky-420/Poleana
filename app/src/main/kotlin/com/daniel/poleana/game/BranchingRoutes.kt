package com.daniel.poleana.game

/**
 * Coordenadas del recorrido con bifurcaciones de Poleana.
 *
 * Las coordenadas se expresan como (fila, columna), admitiendo medios puntos
 * para las casillas divididas. Este modelo conserva la elección de ruta como
 * dato explícito; no convierte una decisión de ruta en movimientos libres.
 */
object BranchingRoutes {
    data class Cell(val row: Double, val column: Double)
    enum class Choice { SAFE, FAST }

    data class Junction(
        val entry: Cell,
        val safePath: List<Cell>,
        val fastPath: List<Cell>,
        val rejoin: Cell
    )

    /**
     * Bifurcación verde confirmada: desde (3,1), la ruta segura entra al
     * corredor azul y la rápida continúa por el perímetro hacia (7,1).
     * El avance sigue consumiendo los valores de los dados.
     */
    val greenFirstJunction = Junction(
        entry = Cell(3.0, 1.0),
        safePath = listOf(
            Cell(4.0, 1.0), Cell(5.0, 1.0), Cell(6.0, 2.0),
            Cell(6.5, 3.0), Cell(7.5, 3.0), Cell(8.5, 3.0),
            Cell(9.5, 3.0), Cell(10.5, 3.0), Cell(11.0, 2.0),
            Cell(11.0, 1.0)
        ),
        fastPath = listOf(Cell(4.0, 1.0), Cell(5.0, 1.0), Cell(6.0, 1.0), Cell(7.0, 1.0)),
        rejoin = Cell(7.0, 1.0)
    )

    /** Corredores seguros confirmados del recorrido verde, en orden. */
    val greenSafeCorridors: List<List<Cell>> = listOf(
        listOf(
            Cell(6.0, 2.0), Cell(6.5, 3.0), Cell(7.5, 3.0),
            Cell(8.5, 3.0), Cell(9.5, 3.0), Cell(10.5, 3.0), Cell(11.0, 2.0)
        ),
        listOf(
            Cell(15.0, 6.0), Cell(14.0, 6.5), Cell(14.0, 7.5),
            Cell(14.0, 8.5), Cell(14.0, 9.5), Cell(14.0, 10.5), Cell(15.0, 11.0)
        ),
        listOf(
            Cell(11.0, 15.0), Cell(10.5, 14.0), Cell(9.5, 14.0),
            Cell(8.5, 14.0), Cell(7.5, 14.0), Cell(6.5, 14.0), Cell(6.0, 15.0)
        )
    )

    val greenSafeRejoins: List<Cell> = listOf(
        Cell(11.0, 1.0),
        Cell(16.0, 11.0),
        Cell(6.0, 16.0)
    )

    /**
     * Resuelve una bifurcación sin saltarse pasos: devuelve la secuencia de
     * casillas por la que debe avanzar la ficha. El llamador debe consumir
     * una casilla por punto de dado y detenerse si aún no existe elección.
     */
    fun pathAt(junction: Junction, choice: Choice): List<Cell> =
        when (choice) {
            Choice.SAFE -> junction.safePath
            Choice.FAST -> junction.fastPath
        }
}
