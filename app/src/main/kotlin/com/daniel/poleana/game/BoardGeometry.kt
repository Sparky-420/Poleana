package com.daniel.poleana.game

object BoardGeometry {
    data class CellPos(val c: Double, val r: Double)
    data class BoardPoint(val x: Double, val y: Double)

    fun sideOf(color: PlayerColor): Int = when (color) {\n        PlayerColor.RED -> 0\n        PlayerColor.BLUE -> 3 // Azul: esquina superior izquierda\n        PlayerColor.GREEN -> 2\n        PlayerColor.YELLOW -> 1 // Amarillo: esquina inferior derecha\n    }

    val sideLabels: List<String?> = listOf(
        "9", "10", "11", "12", "13", "14", null, "1", "2", "3", "4", "5", "6", "7", "8"
    )

    private fun trackXY(t: Int): CellPos = when {
        t < 15 -> CellPos(t.toDouble(), 15.0)
        t < 30 -> CellPos(15.0, (30 - t).toDouble())
        t < 45 -> CellPos((45 - t).toDouble(), 0.0)
        else -> CellPos(0.0, (t - 45).toDouble())
    }

    fun trackCell(t: Int): CellPos {
        val p = trackXY(t)
        val pos = t % 15
        val side = t / 15
        val jog = 0.35
        if (pos in 7..9) {
            return when (side) {
                0 -> CellPos(p.c, p.r - jog)
                1 -> CellPos(p.c - jog, p.r)
                2 -> CellPos(p.c, p.r + jog)
                else -> CellPos(p.c + jog, p.r)
            }
        }
        return p
    }

    fun circuitToT(circuitIndex: Int): Int = (circuitIndex + 6) % 60

    val stairs: List<List<List<Int>>> = listOf(
        listOf(listOf(1, 14), listOf(1, 13), listOf(2, 14), listOf(2, 13), listOf(2, 12), listOf(3, 13), listOf(3, 12)),
        listOf(listOf(14, 14), listOf(13, 14), listOf(14, 13), listOf(13, 13), listOf(12, 13), listOf(13, 12), listOf(12, 12)),
        listOf(listOf(14, 1), listOf(14, 2), listOf(13, 1), listOf(13, 2), listOf(13, 3), listOf(12, 2), listOf(12, 3)),
        listOf(listOf(1, 1), listOf(2, 1), listOf(1, 2), listOf(2, 2), listOf(3, 2), listOf(2, 3), listOf(3, 3))
    )

    // Canonical seven-cell safe branches (Y, X), with the same half-cell
    // offsets used by the shared web route graph. Order: RED, BLUE, GREEN, YELLOW.
    val safeRows: List<List<List<Double>>> = listOf(
        listOf(listOf(1.5, 10.5), listOf(2.5, 9.0), listOf(2.5, 8.0), listOf(2.5, 7.0), listOf(2.5, 6.0), listOf(2.5, 5.0), listOf(1.5, 5.5)),
        listOf(listOf(5.5, 1.5), listOf(6.0, 2.5), listOf(7.0, 2.5), listOf(8.0, 2.5), listOf(9.0, 2.5), listOf(10.0, 2.5), listOf(10.5, 1.5)),
        listOf(listOf(10.5, 14.5), listOf(10.0, 13.5), listOf(9.0, 13.5), listOf(8.0, 13.5), listOf(7.0, 13.5), listOf(6.0, 13.5), listOf(5.5, 14.5)),
        listOf(listOf(14.5, 5.5), listOf(13.5, 6.0), listOf(13.5, 7.0), listOf(13.5, 8.0), listOf(13.5, 9.0), listOf(13.5, 10.0), listOf(14.5, 10.5))
    )

    val yards: List<List<List<Int>>> = listOf(
        listOf(listOf(4, 10), listOf(5, 10), listOf(4, 11), listOf(5, 11)),
        listOf(listOf(11, 10), listOf(10, 10), listOf(11, 11), listOf(10, 11)),
        listOf(listOf(11, 5), listOf(10, 5), listOf(11, 4), listOf(10, 4)),
        listOf(listOf(4, 5), listOf(5, 5), listOf(4, 4), listOf(5, 4))
    )

    val jailBlocks: List<List<List<Double>>> = listOf(
        listOf(listOf(2.55, 9.2), listOf(6.0, 9.2), listOf(6.0, 15.0), listOf(1.0, 15.0), listOf(1.0, 10.55), listOf(2.55, 10.55)),
        listOf(listOf(13.45, 9.2), listOf(10.0, 9.2), listOf(10.0, 15.0), listOf(15.0, 15.0), listOf(15.0, 10.55), listOf(13.45, 10.55)),
        listOf(listOf(13.45, 6.8), listOf(10.0, 6.8), listOf(10.0, 1.0), listOf(15.0, 1.0), listOf(15.0, 5.45), listOf(13.45, 5.45)),
        listOf(listOf(2.55, 6.8), listOf(6.0, 6.8), listOf(6.0, 1.0), listOf(1.0, 1.0), listOf(1.0, 5.45), listOf(2.55, 5.45))
    )

    val sideBars: List<List<Double>> = listOf(
        listOf(5.55, 14.0, 4.9, 1.0),
        listOf(14.0, 5.55, 1.0, 4.9),
        listOf(5.55, 1.0, 4.9, 1.0),
        listOf(1.0, 5.55, 1.0, 4.9)
    )

    val goalOuter = 5.9 to 10.1
    val goalInner = 6.73 to 9.27

    private val goalQ = listOf(
        -0.72 to 0.72,
        0.72 to 0.72,
        0.72 to -0.72,
        -0.72 to -0.72
    )

    fun progressCenter(
        color: PlayerColor,
        progress: Int,
        pieceId: Int,
        freeIndex: Int
    ): BoardPoint {
        val side = sideOf(color)
        fun cell(c: List<Number>) = BoardPoint(c[0].toDouble() + 0.5, c[1].toDouble() + 0.5)

        if (progress < 0) return cell(yards[side][pieceId % 4])
        if (progress >= PoleanaGame.FINISH_PROGRESS) {
            val q = goalQ[side]
            return BoardPoint(
                x = 8.0 + q.first + if (freeIndex % 2 == 0) -0.2 else 0.2,
                y = 8.0 + q.second + if (freeIndex < 2) -0.2 else 0.2
            )
        }
        if (progress <= PoleanaGame.LAST_CIRCUIT_PROGRESS) {
            val ci = (color.startOffset + progress) % PoleanaGame.CIRCUIT_SIZE
            val t = trackCell(circuitToT(ci))
            return BoardPoint(t.c + 0.5, t.r + 0.5)
        }
        val k = progress - PoleanaGame.HOME_START
        return if (k < PoleanaGame.STAIRS_SIZE) {
            cell(stairs[side][k])
        } else {
            cell(safeRows[side][k - PoleanaGame.STAIRS_SIZE])
        }
    }
}
