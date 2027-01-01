package com.daniel.poleana.ui.components

import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import com.daniel.poleana.board3d.pieceKey
import com.daniel.poleana.game.BoardGeometry
import com.daniel.poleana.game.Piece
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PoleanaGame
import com.daniel.poleana.game.RouteNode
import com.daniel.poleana.ui.theme.WoodColors
import com.daniel.poleana.ui.theme.boardColorFor
import kotlin.math.roundToInt

private val Ivory = Color(0xFFF8EFDB)
private val Ink = Color(0xFF16130F)
private val BoardWood = Color(0xFFECD9A8)
private val PatioWood = Color(0xFFE2C98D)
private val MarkWood = Color(0xFFD9BD7F)
private val WalnutFrame = Color(0xFF6B3F1D)

private data class PieceGroupKey(val key: String)

@Composable
fun Board2DWidget(
    game: PoleanaGame,
    stateVersion: Int,
    legalPieceKeys: Set<String>,
    selectedKey: String?,
    onPieceTap: (playerIndex: Int, pieceId: Int) -> Unit,
    modifier: Modifier = Modifier
) {
    // stateVersion ensures Compose recomposes when mutable PoleanaGame pieces move.
    @Suppress("UNUSED_EXPRESSION")
    stateVersion

    BoxWithConstraints(
        modifier = modifier
            .aspectRatio(1f)
            .clip(RoundedCornerShape(12.dp))
            .background(BoardWood)
            .border(4.dp, WalnutFrame, RoundedCornerShape(12.dp))
            .testTag("board_2d_widget")
    ) {
        val density = LocalDensity.current
        val sizePx = with(density) { maxWidth.toPx() }
        val u = sizePx / 17f

        Canvas(modifier = Modifier.fillMaxSize()) {
            // Coordenadas canónicas (fila, columna) 1-16, centro en la casilla.
            // El tablero deja media casilla de margen: 17 unidades.
            fun px(col: Double): Float = (col.toFloat()) * u
            fun py(row: Double): Float = (row.toFloat()) * u
            val strokeWidth = u * 0.04f
            val strokeColor = Ink.copy(alpha = 0.85f)
            // Rotación por lado: 0 abajo, 1 derecha, 2 arriba, 3 izquierda.
            val rotDeg = floatArrayOf(0f, -90f, 180f, 90f)

            fun drawTile(
                centerRow: Double,
                centerCol: Double,
                fill: Color,
                label: String?,
                side: Int,
                labelColor: Color
            ) {
                val m = 0.045
                val left = px(centerCol - 0.5 + m)
                val top = py(centerRow - 0.5 + m)
                val size = ((1.0 - 2 * m) * u).toFloat()
                val radius = CornerRadius(u * 0.07f, u * 0.07f)
                drawRoundRect(
                    color = fill,
                    topLeft = Offset(left, top),
                    size = Size(size, size),
                    cornerRadius = radius
                )
                drawRoundRect(
                    color = strokeColor,
                    topLeft = Offset(left, top),
                    size = Size(size, size),
                    cornerRadius = radius,
                    style = Stroke(width = strokeWidth)
                )
                if (label != null) {
                    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = labelColor.toArgb()
                        textAlign = Paint.Align.CENTER
                        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                        textSize = u * if (label.length > 1) 0.42f else 0.5f
                    }
                    val fm = paint.fontMetrics
                    val textOffsetY = -(fm.ascent + fm.descent) / 2f
                    drawContext.canvas.nativeCanvas.save()
                    drawContext.canvas.nativeCanvas.translate(px(centerCol), py(centerRow))
                    drawContext.canvas.nativeCanvas.rotate(rotDeg[side])
                    drawContext.canvas.nativeCanvas.drawText(label, 0f, textOffsetY, paint)
                    drawContext.canvas.nativeCanvas.restore()
                }
            }

            fun drawNode(node: RouteNode, fill: Color, labelColor: Color = Ink) {
                val owner = node.color ?: PlayerColor.BLUE
                drawTile(
                    centerRow = node.coord.row,
                    centerCol = node.coord.col,
                    fill = fill,
                    label = node.label.substringAfterLast(' '),
                    side = BoardGeometry.sideOf(owner),
                    labelColor = labelColor
                )
            }

            // Patio: 76 casillas dentro del enrejado.
            for (cell in BoardGeometry.patioCells) {
                drawTile(cell.row, cell.col, PatioWood, null, 0, Ink)
            }

            // Casa / zona segura 1-7 desplazada de cada color.
            for ((color, cells) in BoardGeometry.safeCells) {
                val tint = boardColorFor(color).copy(alpha = 0.35f)
                for (node in cells) drawNode(node, tint)
            }

            // Meta: zigzag 1-7 de cada esquina, sin casilla extra.
            for ((color, cells) in BoardGeometry.metaCells) {
                for (node in cells) {
                    drawNode(node, boardColorFor(color).copy(alpha = 0.75f), Color.White)
                }
            }

            // Perímetro de 60: X,1..14 por lado. X y 3 de color, 9 de la esquina.
            for (node in BoardGeometry.perimeter) {
                val sideColor = node.color ?: PlayerColor.BLUE
                val fill = when (node.slot) {
                    0 -> boardColorFor(sideColor)
                    3, 9 -> MarkWood
                    else -> Ivory
                }
                drawNode(node, fill, if (node.slot == 0) Color.White else Ink)
            }
        }

        // Group pieces by cell for stacking/offsetting
        val groups = linkedMapOf<PieceGroupKey, MutableList<Piece>>()
        val freeIdx = mutableMapOf<String, Int>()
        for (p in game.players) {
            var f = 0
            for (piece in p.pieces) {
                val gKey = when {
                    piece.inPatio -> "patio-${p.playerIndex}-${piece.id}"
                    piece.isFree -> {
                        freeIdx[pieceKey(p.playerIndex, piece.id)] = f
                        "meta-${p.playerIndex}-${f++}"
                    }
                    else -> piece.nodeId
                }
                groups.getOrPut(PieceGroupKey(gKey)) { mutableListOf() }.add(piece)
            }
        }

        for (list in groups.values) {
            for (sub in list.indices) {
                val piece = list[sub]
                val player = game.players[piece.playerIndex]
                val key = pieceKey(piece.playerIndex, piece.id)
                val c = BoardGeometry.nodeCenter(
                    color = player.color,
                    nodeId = piece.nodeId,
                    pieceId = piece.id,
                    freeIndex = freeIdx[key] ?: 0
                )
                val many = list.size > 1
                val dPx = u * when {
                    piece.isFree -> 0.42f
                    many -> 0.55f
                    else -> 0.8f
                }
                var dx = 0f
                var dy = 0f
                if (many) {
                    dx = (if (sub % 2 == 0) -0.22f else 0.22f) * u
                    dy = (if (sub < 2) -0.22f else 0.22f) * u
                }
                val leftPx = (c.x.toFloat() + 0.5f) * u + dx - dPx / 2f
                val topPx = (c.y.toFloat() + 0.5f) * u + dy - dPx / 2f
                val dDp = with(density) { dPx.toDp() }
                val fontSp = with(density) { (dPx * 0.42f).toSp() }

                val isLegal = key in legalPieceKeys
                val isSelected = selectedKey == key
                val borderColor = when {
                    isSelected -> Color.Black
                    isLegal -> Color(0xFFE8A33D)
                    else -> Color.White
                }
                val borderWidth = if (isSelected || isLegal) 3.dp else 2.dp

                Box(
                    modifier = Modifier
                        .offset { IntOffset(leftPx.roundToInt(), topPx.roundToInt()) }
                        .size(dDp)
                        .shadow(2.dp, CircleShape)
                        .clip(CircleShape)
                        .background(boardColorFor(player.color))
                        .border(borderWidth, borderColor, CircleShape)
                        .semantics {
                            contentDescription = "${player.color.label} ficha ${piece.id + 1}"
                        }
                        .testTag("piece_2d_$key")
                        .clickable(role = Role.Button) {
                            onPieceTap(piece.playerIndex, piece.id)
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "${piece.id + 1}",
                        color = Color.White,
                        fontWeight = FontWeight.Bold,
                        fontSize = fontSp
                    )
                }
            }
        }
    }
}
