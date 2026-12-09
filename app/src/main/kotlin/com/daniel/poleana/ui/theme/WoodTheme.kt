package com.daniel.poleana.ui.theme

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Text
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.daniel.poleana.R
import com.daniel.poleana.game.PlayerColor

object WoodColors {
    val Bg = Color(0xFF071426)
    val Bg2 = Color(0xFF0B1B31)
    val Ink = Color(0xFFF3F6FC)
    val Muted = Color(0xFFA9B8CC)
    val Panel = Color(0xCC142943)
    val PanelSolid = Color(0xEB142943)
    val Panel2 = Color(0xFF1A3452)
    val ChipBg = Color(0xFF10243B)
    val Line = Color(0x3D9AB1CC)
    val Amber = Color(0xFFFFC247)
    val Amber2 = Color(0xFFDF9826)
    val Gold = Color(0xFFFFD36B)
    val OnAmber = Color(0xFF172338)
    val Danger = Color(0xFFFF5C68)
    val Success = Color(0xFF43D6A0)
    val Blue = Color(0xFF4C9EFF)
    val Red = Color(0xFFFF626E)
    val Yellow = Color(0xFFFFC247)
    val Green = Color(0xFF43D6A0)

    val BoardRed = Color(0xFFC62828)
    val BoardBlue = Color(0xFF1565C0)
    val BoardGreen = Color(0xFF2E7D32)
    val BoardYellow = Color(0xFFF2B705)

    val AmberGradient = Brush.linearGradient(
        colors = listOf(Color(0xFFFFD36B), Color(0xFFFFB52E)),
        start = Offset.Zero,
        end = Offset(Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY)
    )
}

fun playerTint(color: PlayerColor): Color = when (color) {
    PlayerColor.RED -> WoodColors.Red
    PlayerColor.BLUE -> WoodColors.Blue
    PlayerColor.GREEN -> WoodColors.Green
    PlayerColor.YELLOW -> WoodColors.Yellow
}

fun boardColorFor(color: PlayerColor): Color = when (color) {
    PlayerColor.RED -> WoodColors.BoardRed
    PlayerColor.BLUE -> WoodColors.BoardBlue
    PlayerColor.GREEN -> WoodColors.BoardGreen
    PlayerColor.YELLOW -> WoodColors.BoardYellow
}

val PlusJakartaSansFamily = FontFamily(
    Font(R.font.plus_jakarta_sans, FontWeight.Normal),
    Font(R.font.plus_jakarta_sans, FontWeight.Medium),
    Font(R.font.plus_jakarta_sans, FontWeight.SemiBold),
    Font(R.font.plus_jakarta_sans, FontWeight.Bold),
    Font(R.font.plus_jakarta_sans, FontWeight.ExtraBold)
)

val PoleanaTypography = Typography(
    displaySmall = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.Black,
        fontSize = 29.sp,
        lineHeight = 34.sp,
        color = WoodColors.Ink
    ),
    headlineMedium = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.Black,
        fontSize = 25.sp,
        lineHeight = 30.sp,
        color = WoodColors.Ink
    ),
    titleLarge = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.ExtraBold,
        fontSize = 20.sp,
        lineHeight = 26.sp,
        color = WoodColors.Ink
    ),
    titleMedium = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.ExtraBold,
        fontSize = 16.sp,
        lineHeight = 22.sp,
        color = WoodColors.Ink
    ),
    bodyLarge = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 15.sp,
        lineHeight = 22.sp,
        color = WoodColors.Ink
    ),
    bodyMedium = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 14.sp,
        lineHeight = 20.sp,
        color = WoodColors.Muted
    ),
    labelMedium = TextStyle(
        fontFamily = PlusJakartaSansFamily,
        fontWeight = FontWeight.ExtraBold,
        fontSize = 12.sp,
        lineHeight = 16.sp,
        letterSpacing = 1.5.sp,
        color = WoodColors.Muted
    )
)

val WoodLabelStyle = TextStyle(
    fontFamily = PlusJakartaSansFamily,
    color = WoodColors.Muted,
    fontSize = 12.sp,
    fontWeight = FontWeight.ExtraBold,
    letterSpacing = 1.5.sp
)

val WoodTitleStyle = TextStyle(
    fontFamily = PlusJakartaSansFamily,
    fontWeight = FontWeight.Black,
    color = WoodColors.Ink,
    letterSpacing = 0.2.sp
)

private val PoleanaColorScheme = darkColorScheme(
    primary = WoodColors.Blue,
    onPrimary = Color.White,
    secondary = WoodColors.Amber,
    onSecondary = WoodColors.OnAmber,
    background = WoodColors.Bg2,
    onBackground = WoodColors.Ink,
    surface = WoodColors.Panel2,
    onSurface = WoodColors.Ink,
    surfaceVariant = WoodColors.ChipBg,
    onSurfaceVariant = WoodColors.Muted,
    outline = WoodColors.Line,
    error = WoodColors.Danger,
    onError = Color.White
)

private val PoleanaShapes = Shapes(
    small = RoundedCornerShape(12.dp),
    medium = RoundedCornerShape(18.dp),
    large = RoundedCornerShape(24.dp)
)

@Composable
fun PoleanaTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = PoleanaColorScheme,
        typography = PoleanaTypography,
        shapes = PoleanaShapes,
        content = content
    )
}

@Composable
fun WoodBackground(
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit
) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(WoodColors.Bg)
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val topLeftCenter = Offset(size.width * 0.15f, 0f)
            val mainRadius = maxOf(size.width, size.height) * 1.15f
            drawRect(
                brush = Brush.radialGradient(
                    0.0f to Color(0xFF183A5C),
                    0.48f to Color(0xFF0B1B31),
                    1.0f to WoodColors.Bg,
                    center = topLeftCenter,
                    radius = mainRadius
                )
            )
            drawRect(
                brush = Brush.radialGradient(
                    colors = listOf(Color(0x224C9EFF), Color.Transparent),
                    center = Offset(size.width * 0.9f, size.height * 0.18f),
                    radius = size.width * 0.72f
                )
            )
        }
        content()
    }
}

@Composable
fun AmberButton(
    label: String,
    onClick: (() -> Unit)?,
    modifier: Modifier = Modifier,
    height: Dp = 56.dp,
    icon: ImageVector? = null
) {
    val enabled = onClick != null
    val alpha by animateFloatAsState(
        targetValue = if (enabled) 1f else 0.42f,
        animationSpec = tween(180),
        label = "amber_button_alpha"
    )
    val shape = RoundedCornerShape(18.dp)
    Box(
        modifier = modifier
            .alpha(alpha)
            .then(
                if (enabled) {
                    Modifier.shadow(
                        elevation = 12.dp,
                        shape = shape,
                        ambientColor = Color(0x66FFB52E),
                        spotColor = Color(0x66FFB52E)
                    )
                } else {
                    Modifier
                }
            )
            .clip(shape)
            .then(
                if (enabled) {
                    Modifier.background(WoodColors.AmberGradient)
                } else {
                    Modifier.background(WoodColors.Panel2)
                }
            )
            .clickable(enabled = enabled, role = Role.Button) {
                onClick?.invoke()
            }
            .height(height)
            .padding(horizontal = 16.dp),
        contentAlignment = Alignment.Center
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.Center
        ) {
            if (icon != null) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = WoodColors.OnAmber,
                    modifier = Modifier.size(22.dp)
                )
                Spacer(modifier = Modifier.width(8.dp))
            }
            Text(
                text = label,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                color = WoodColors.OnAmber,
                fontFamily = PlusJakartaSansFamily,
                fontWeight = FontWeight.Black,
                fontSize = 15.sp
            )
        }
    }
}
