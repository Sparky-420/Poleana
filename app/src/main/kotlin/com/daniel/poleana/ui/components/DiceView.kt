package com.daniel.poleana.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

private val PipPositions: Map<Int, List<Pair<Int, Int>>> = mapOf(
    1 to listOf(1 to 1),
    2 to listOf(0 to 0, 2 to 2),
    3 to listOf(0 to 0, 1 to 1, 2 to 2),
    4 to listOf(0 to 0, 0 to 2, 2 to 0, 2 to 2),
    5 to listOf(0 to 0, 0 to 2, 1 to 1, 2 to 0, 2 to 2),
    6 to listOf(0 to 0, 0 to 2, 1 to 0, 1 to 2, 2 to 0, 2 to 2)
)

@Composable
fun DiceView(
    value: Int,
    modifier: Modifier = Modifier,
    size: Dp = 56.dp
) {
    val clamped = value.coerceIn(1, 6)
    val shape = RoundedCornerShape(12.dp)
    Box(
        modifier = modifier
            .size(size)
            .shadow(3.dp, shape)
            .clip(shape)
            .background(Color.White)
            .border(2.dp, Color(0x42000000), shape)
            .semantics { contentDescription = "Dado $clamped" }
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val dots = PipPositions[clamped] ?: PipPositions.getValue(1)
            val pipRadius = this.size.minDimension * 0.09f
            for ((gx, gy) in dots) {
                val nx = 0.24f + gx * 0.26f
                val ny = 0.24f + gy * 0.26f
                drawCircle(
                    color = Color(0xDD000000),
                    radius = pipRadius,
                    center = Offset(this.size.width * nx, this.size.height * ny)
                )
            }
        }
    }
}
