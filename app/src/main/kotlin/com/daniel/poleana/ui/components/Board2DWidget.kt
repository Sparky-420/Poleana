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
import androidx.compose.ui.graphics.Path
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
import com.daniel.poleana.ui.theme.WoodColors
import com.daniel.poleana.ui.theme.boardColorFor
import kotlin.math.roundToInt

private val Ivory = Color(0xFFF8EFDB)
private val Ink = Color(0xFF16130F)
private val BoardWood = Color(0xFFECD9A8)
private val JailWood = Color(0xFFE2C98D)
private val MarkWood = Color(0xFFD9BD7F)
private val WalnutFrame = Color(0xFF6B3F1D)
private val GoalRim = Color(0xFFC9A86A)
private val GoalPit = Color(0xFF241708)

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
            fun e(v: Double): Float = ((v + 0.5) * u).toFloat()
            val strokeWidth = u * 0.04f
            val strokeColor = Ink.copy(alpha = 0.85f)
            val rotDeg = floatArrayOf(0f, -90f, 180f, 90f)

            fun drawTile(
                cx: Double,
                cy: Double,
                w: Double,
                h: Double,
                fill: Color,
                label: String?,
                side: Int,
                labelColor: Color
            ) {
                val m = 0.045
                val left = e(cx + m)
                val top = e(cy + m)
                val width = ((w - 2 * m) * u).toFloat()
                val height = ((h - 2 * m) * u).toFloat()
                val radius = CornerRadius(u * 0.07f, u * 0.07f)
                drawRoundRect(
                    color = fill,
                    topLeft = Offset(left, top),
                    size = Size(width, height),
                    cornerRadius = radius
                )
                drawRoundRect(
                    color = strokeColor,
                    topLeft = Offset(left, top),
                    size = Size(width, height),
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
                    val cxPx = e(cx + w / 2.0)
                    val cyPx = e(cy + h / 2.0)
                    val fm = paint.fontMetrics
                    val textOffsetY = -(fm.ascent + fm.descent) / 2f
                    drawContext.canvas.nativeCanvas.save()
                    drawContext.canvas.nativeCanvas.translate(cxPx, cyPx)
                    drawContext.canvas.nativeCanvas.rotate(rotDeg[side])
                    drawContext.canvas.nativeCanvas.drawText(label, 0f, textOffsetY, paint)
                    drawContext.canvas.nativeCanvas.restore()
                }
            }

            for (side in 0 until 4) {
                val color = boardColorFor(PlayerColor.entries[side])
                val pts = BoardGeometry.jailBlocks[side]
                val path = Path().apply {
                    moveTo(e(pts[0][0]), e(pts[0][1]))
                    for (idx in 1 until pts.size) {
                        lineTo(e(pts[idx][0]), e(pts[idx][1]))
                    }
                    close()
                }
                drawPath(path, color = JailWood)
                drawPath(path, color = strokeColor, style = Stroke(width = strokeWidth))

                for (y in BoardGeometry.yards[side]) {
                    val center = Offset(e(y[0] + 0.5), e(y[1] + 0.5))
                    drawCircle(color = Color(0x473C240C), radius = u * 0.36f, center = center)
                    drawCircle(
                        color = color,
                        radius = u * 0.36f,
                        center = center,
                        style = Stroke(width = u * 0.05f)
                    )
                }

                val b = BoardGeometry.sideBars[side]
                val barLeft = e(b[0])
                val barTop = e(b[1])
                val barSize = Size((b[2] * u).toFloat(), (b[3] * u).toFloat())
                drawRect(color = MarkWood, topLeft = Offset(barLeft, barTop), size = barSize)
                drawRect(color = strokeColor, topLeft = Offset(barLeft, barTop), size = barSize, style = Stroke(width = strokeWidth))
            }

            for (side in 0 until 4) {
                for (k in 0 until 7) {
                    val s = BoardGeometry.stairs[side][k]
                    drawTile(s[0].toDouble(), s[1].toDouble(), 1.0, 1.0, Ivory, "${k + 1}", side, Ink)
                }
                val horiz = side == 0 || side == 2
                for (k in 0 until 7) {
                    val r = BoardGeometry.safeRows[side][k]
                    val wide = k in 1..5
                    val w = if (wide && horiz) 1.24 else 1.0
                    val h = if (wide && !horiz) 1.24 else 1.0
                    drawTile(r[0] + 0.5 - w / 2.0, r[1] + 0.5 - h / 2.0, w, h, Ivory, "${k + 1}", side, Ink)
                }
            }

            for (t in 0 until 60) {
                val c = BoardGeometry.trackCell(t)
                val pos = t % 15
                val side = t / 15
                val label = BoardGeometry.sideLabels[pos]
                val colored = label == null || pos == 0 || pos == 9
                drawTile(c.c, c.r, 1.0, 1.0, if (colored) MarkWood else Ivory, label, side, Ink)
            }

            val o = BoardGeometry.goalOuter
            val i = BoardGeometry.goalInner
            drawRoundRect(
                color = GoalRim,
                topLeft = Offset(e(o.first), e(o.first)),
                size = Size(e(o.second) - e(o.first), e(o.second) - e(o.first)),
                cornerRadius = CornerRadius(u * 0.22f, u * 0.22f)
            )
            drawRoundRect(
                color = GoalPit,
                topLeft = Offset(e(i.first), e(i.first)),
                size = Size(e(i.second) - e(i.first), e(i.second) - e(i.first)),
                cornerRadius = CornerRadius(u * 0.12f, u * 0.12f)
            )
        }

        // Group pieces by cell for stacking/offsetting
        val groups = linkedMapOf<PieceGroupKey, MutableList<Piece>>()
        val freeIdx = mutableMapOf<String, Int>()
        for (p in game.players) {
            var f = 0
            for (piece in p.pieces) {
                val gKey = when {
                    piece.inJail -> "j${p.playerIndex}-${piece.id}"
                    piece.isFree -> {
                        freeIdx[pieceKey(p.playerIndex, piece.id)] = f
                        "f${p.playerIndex}-${f++}"
                    }
                    piece.onCircuit -> "c${game.circuitIndexFor(p, piece.progress)}"
                    else -> "l${p.playerIndex}_${piece.progress}"
                }
                groups.getOrPut(PieceGroupKey(gKey)) { mutableListOf() }.add(piece)
            }
        }

        for (list in groups.values) {
            for (sub in list.indices) {
                val piece = list[sub]
                val player = game.players[piece.playerIndex]
                val key = pieceKey(piece.playerIndex, piece.id)
                val c = BoardGeometry.progressCenter(
                    color = player.color,
                    progress = piece.progress,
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
