package com.daniel.poleana.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.VolumeOff
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.Casino
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.LocalPolice
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.PauseCircle
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.daniel.poleana.R
import com.daniel.poleana.board3d.Board3DView
import com.daniel.poleana.board3d.moveChipLabel
import com.daniel.poleana.board3d.pieceTypeLabel
import com.daniel.poleana.game.Move
import com.daniel.poleana.game.Player
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.ui.components.Board2DWidget
import com.daniel.poleana.ui.components.DiceView
import com.daniel.poleana.ui.theme.AmberButton
import com.daniel.poleana.ui.theme.WoodBackground
import com.daniel.poleana.ui.theme.WoodColors
import com.daniel.poleana.ui.theme.WoodLabelStyle
import com.daniel.poleana.ui.theme.WoodTitleStyle
import com.daniel.poleana.ui.theme.boardColorFor

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GameScreen(
    configs: List<PlayerConfig>,
    allow3d: Boolean,
    initialSound: Boolean,
    initialHaptics: Boolean,
    onOpenRules: () -> Unit,
    onExitHome: () -> Unit
) {
    val factory = remember(configs, allow3d, initialSound, initialHaptics) {
        object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T {
                return GameViewModel(configs, allow3d, initialSound, initialHaptics) as T
            }
        }
    }
    val vm: GameViewModel = viewModel(factory = factory)
    val state by vm.uiState.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    val haptics = LocalHapticFeedback.current

    LaunchedEffect(vm) {
        vm.effects.collect { eff ->
            when (eff) {
                is GameEffect.Snackbar -> snackbarHostState.showSnackbar(eff.message)
                GameEffect.HapticTap -> haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                GameEffect.HapticStrong -> haptics.performHapticFeedback(HapticFeedbackType.LongPress)
            }
        }
    }

    BackHandler(enabled = !state.showPauseDialog && state.winnerToShow == null) {
        vm.setPauseVisible(true)
    }

    WoodBackground {
        Scaffold(
            containerColor = Color.Transparent,
            snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
            contentWindowInsets = WindowInsets.safeDrawing
        ) { innerPadding ->
            BoxWithConstraints(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
            ) {
                val isWide = maxWidth >= 700.dp && maxWidth > maxHeight
                if (isWide) {
                    Row(
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .weight(1.1f)
                                .fillMaxHeight()
                        ) {
                            BoardArea(
                                state = state,
                                vm = vm,
                                modifier = Modifier.fillMaxSize()
                            )
                        }
                        Column(
                            modifier = Modifier
                                .weight(0.9f)
                                .fillMaxHeight()
                        ) {
                            TopBar(state = state, allow3d = allow3d, vm = vm, onOpenRules = onOpenRules)
                            ScoreRow(state = state)
                            Spacer(modifier = Modifier.weight(1f))
                            ControlPanel(state = state, vm = vm)
                        }
                    }
                } else {
                    Column(
                        modifier = Modifier.fillMaxSize()
                    ) {
                        TopBar(state = state, allow3d = allow3d, vm = vm, onOpenRules = onOpenRules)
                        ScoreRow(state = state)
                        Spacer(modifier = Modifier.height(8.dp))
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .fillMaxWidth()
                        ) {
                            BoardArea(
                                state = state,
                                vm = vm,
                                modifier = Modifier.fillMaxSize()
                            )
                        }
                        ControlPanel(state = state, vm = vm)
                    }
                }
            }
        }
    }

    // Capture dialog
    state.captureAlert?.let { alert ->
        AlertDialog(
            onDismissRequest = vm::dismissCaptureAlert,
            containerColor = WoodColors.Panel2,
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Filled.LocalPolice,
                        contentDescription = null,
                        tint = WoodColors.Danger
                    )
                    Spacer(modifier = Modifier.width(9.dp))
                    Text(
                        text = stringResource(R.string.game_capture_title),
                        style = WoodTitleStyle.copy(fontSize = 23.sp)
                    )
                }
            },
            text = {
                Text(
                    text = if (alert.hasBonus) {
                        stringResource(R.string.game_capture_bonus_body)
                    } else {
                        stringResource(R.string.game_capture_continue_body)
                    },
                    color = WoodColors.Muted,
                    lineHeight = 22.sp
                )
            },
            confirmButton = {
                AmberButton(
                    label = stringResource(R.string.action_continue),
                    onClick = vm::dismissCaptureAlert
                )
            }
        )
    }

    // Pause dialog
    if (state.showPauseDialog) {
        AlertDialog(
            onDismissRequest = { vm.setPauseVisible(false) },
            containerColor = WoodColors.Panel2,
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Filled.PauseCircle,
                        contentDescription = null,
                        tint = WoodColors.Amber
                    )
                    Spacer(modifier = Modifier.width(10.dp))
                    Text(
                        text = stringResource(R.string.game_pause_title),
                        style = WoodTitleStyle.copy(fontSize = 25.sp)
                    )
                }
            },
            text = {
                Text(
                    text = stringResource(R.string.game_pause_body),
                    color = WoodColors.Muted,
                    lineHeight = 21.sp
                )
            },
            confirmButton = {
                AmberButton(
                    label = stringResource(R.string.game_resume),
                    icon = Icons.Filled.PlayArrow,
                    onClick = { vm.setPauseVisible(false) }
                )
            },
            dismissButton = {
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    TextButton(
                        onClick = {
                            vm.setPauseVisible(false)
                            vm.setHistoryVisible(true)
                        }
                    ) {
                        Text("Historial", color = WoodColors.Ink)
                    }
                    OutlinedButton(
                        onClick = {
                            vm.setPauseVisible(false)
                            onExitHome()
                        },
                        border = BorderStroke(1.dp, WoodColors.Line)
                    ) {
                        Text(stringResource(R.string.game_exit), color = WoodColors.Ink)
                    }
                }
            }
        )
    }

    // History sheet
    if (state.showHistorySheet) {
        ModalBottomSheet(
            onDismissRequest = { vm.setHistoryVisible(false) },
            containerColor = WoodColors.PanelSolid
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(start = 20.dp, end = 20.dp, bottom = 24.dp)
                    .testTag("history_sheet")
            ) {
                Text(text = stringResource(R.string.game_history_title), style = WoodLabelStyle)
                Spacer(modifier = Modifier.height(8.dp))
                LazyColumn(modifier = Modifier.height(280.dp)) {
                    items(state.log) { entry ->
                        Text(
                            text = entry,
                            color = WoodColors.Muted,
                            modifier = Modifier.padding(vertical = 4.dp)
                        )
                    }
                }
            }
        }
    }

    // Win dialog
    state.winnerToShow?.let { winner ->
        Dialog(onDismissRequest = {}) {
            Surface(
                color = WoodColors.Panel2,
                shape = RoundedCornerShape(24.dp),
                border = BorderStroke(1.dp, WoodColors.Line)
            ) {
                Column(
                    modifier = Modifier.padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(56.dp)
                            .clip(CircleShape)
                            .background(boardColorFor(winner.color))
                            .border(3.dp, WoodColors.Gold, CircleShape),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Filled.EmojiEvents,
                            contentDescription = null,
                            tint = Color.White
                        )
                    }
                    Spacer(modifier = Modifier.height(16.dp))
                    Text(
                        text = "¡${winner.name} ganó!",
                        textAlign = TextAlign.Center,
                        style = WoodTitleStyle.copy(fontSize = 24.sp),
                        modifier = Modifier.testTag("win_title")
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(
                        text = "Metió sus 4 fichas (${pieceTypeLabel(winner.color)}) al zigzag 7 de su meta.",
                        textAlign = TextAlign.Center,
                        color = WoodColors.Muted
                    )
                    Spacer(modifier = Modifier.height(20.dp))
                    AmberButton(
                        label = stringResource(R.string.action_play_again),
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("play_again_button"),
                        onClick = vm::restart
                    )
                    Spacer(modifier = Modifier.height(10.dp))
                    OutlinedButton(
                        onClick = onExitHome,
                        border = BorderStroke(1.dp, WoodColors.Line),
                        shape = RoundedCornerShape(18.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp)
                            .testTag("back_home_button")
                    ) {
                        Text(stringResource(R.string.action_back_home), color = WoodColors.Ink)
                    }
                }
            }
        }
    }
}

@Composable
private fun TopBar(
    state: GameUiState,
    allow3d: Boolean,
    vm: GameViewModel,
    onOpenRules: () -> Unit
) {
    val current = state.game.currentPlayer
    val borderColor by animateColorAsState(
        targetValue = boardColorFor(current.color),
        animationSpec = tween(250),
        label = "turn_pill_border"
    )
    var menuExpanded by remember { mutableStateOf(false) }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(start = 4.dp, top = 4.dp, end = 4.dp, bottom = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        IconButton(
            onClick = { vm.setPauseVisible(true) },
            modifier = Modifier.testTag("game_back_button")
        ) {
            Icon(
                imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                contentDescription = "Pausa",
                tint = WoodColors.Ink
            )
        }

        Surface(
            color = WoodColors.ChipBg.copy(alpha = 0.85f),
            shape = CircleShape,
            border = BorderStroke(1.5.dp, borderColor),
            modifier = Modifier.weight(1f)
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .size(12.dp)
                        .clip(CircleShape)
                        .background(boardColorFor(current.color))
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text(
                    text = "Turno · ${current.name}",
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    fontWeight = FontWeight.ExtraBold,
                    color = WoodColors.Ink,
                    modifier = Modifier.testTag("turn_banner")
                )
            }
        }

        IconButton(
            onClick = vm::toggleSound,
            modifier = Modifier.testTag("sound_toggle_button")
        ) {
            Icon(
                imageVector = if (state.sound) Icons.AutoMirrored.Filled.VolumeUp else Icons.AutoMirrored.Filled.VolumeOff,
                contentDescription = if (state.sound) "Sonido: sí" else "Sonido: no",
                tint = WoodColors.Ink
            )
        }

        Box {
            IconButton(
                onClick = { menuExpanded = true },
                modifier = Modifier.testTag("game_menu_button")
            ) {
                Icon(
                    imageVector = Icons.Filled.MoreVert,
                    contentDescription = "Más opciones",
                    tint = WoodColors.Ink
                )
            }
            DropdownMenu(
                expanded = menuExpanded,
                onDismissRequest = { menuExpanded = false },
                containerColor = WoodColors.Panel2
            ) {
                if (allow3d) {
                    DropdownMenuItem(
                        text = {
                            Text(
                                text = if (state.use3d) "Ver tablero 2D" else "Ver tablero 3D",
                                color = WoodColors.Ink
                            )
                        },
                        onClick = {
                            menuExpanded = false
                            vm.toggle3d()
                        }
                    )
                }
                if (state.use3d) {
                    DropdownMenuItem(
                        text = {
                            Text("Cámara sigue el turno", color = WoodColors.Ink)
                        },
                        trailingIcon = {
                            if (state.followTurn) {
                                Icon(
                                    imageVector = Icons.Filled.Check,
                                    contentDescription = null,
                                    tint = WoodColors.Success
                                )
                            }
                        },
                        onClick = {
                            menuExpanded = false
                            vm.toggleFollowTurn()
                        }
                    )
                }
                DropdownMenuItem(
                    text = { Text("Pausa", color = WoodColors.Ink) },
                    onClick = {
                        menuExpanded = false
                        vm.setPauseVisible(true)
                    }
                )
                DropdownMenuItem(
                    text = { Text("Cómo se juega", color = WoodColors.Ink) },
                    onClick = {
                        menuExpanded = false
                        onOpenRules()
                    }
                )
                DropdownMenuItem(
                    text = { Text("Nueva partida", color = WoodColors.Ink) },
                    onClick = {
                        menuExpanded = false
                        vm.restart()
                    }
                )
            }
        }
    }
}

@Composable
private fun ScoreRow(state: GameUiState) {
    LazyRow(
        contentPadding = PaddingValues(horizontal = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier.height(40.dp)
    ) {
        items(state.game.players, key = { it.playerIndex }) { p ->
            val isCurrent = p.playerIndex == state.game.currentPlayerIndex
            val chipBorder by animateColorAsState(
                targetValue = if (isCurrent) WoodColors.Gold else WoodColors.Line,
                animationSpec = tween(250),
                label = "score_chip_border"
            )
            Surface(
                color = WoodColors.ChipBg.copy(alpha = 0.75f),
                shape = CircleShape,
                border = BorderStroke(1.dp, chipBorder),
                modifier = Modifier
                    .fillMaxHeight()
                    .testTag("score_${p.color.protocolName}")
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(10.dp)
                            .clip(CircleShape)
                            .background(boardColorFor(p.color))
                    )
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        text = "${p.color.label} · ${pieceTypeLabel(p.color)}  en meta ${p.metaCount}/4",
                        fontSize = 13.sp,
                        color = if (isCurrent) WoodColors.Ink else WoodColors.Muted,
                        fontWeight = if (isCurrent) FontWeight.Bold else FontWeight.Medium
                    )
                }
            }
        }
    }
}

@Composable
private fun BoardArea(
    state: GameUiState,
    vm: GameViewModel,
    modifier: Modifier = Modifier
) {
    if (state.use3d) {
        Box(
            modifier = modifier
                .padding(horizontal = 8.dp)
                .clip(RoundedCornerShape(18.dp))
        ) {
            Board3DView(
                controller = vm.boardController,
                onEvent = vm::onBoardEvent,
                onUnavailable = vm::onBoardUnavailable,
                modifier = Modifier.fillMaxSize()
            )
            if (!vm.boardController.ready) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(WoodColors.Bg),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = stringResource(R.string.game_preparing_3d),
                        color = WoodColors.Gold
                    )
                }
            }
        }
    } else {
        BoxWithConstraints(
            modifier = modifier.padding(horizontal = 12.dp),
            contentAlignment = Alignment.Center
        ) {
            val boardSide = minOf(maxWidth, maxHeight)
            Board2DWidget(
                game = state.game,
                stateVersion = state.stateVersion,
                legalPieceKeys = state.legalPieceKeys,
                selectedKey = state.selectedKey,
                onPieceTap = vm::onPieceTap,
                modifier = Modifier
                    .size(boardSide)
                    .aspectRatio(1f)
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ControlPanel(
    state: GameUiState,
    vm: GameViewModel
) {
    val g = state.game
    val canRoll = g.canRoll && state.humanTurn && !state.busy
    val dice = g.remainingDice
    val showDice2d = !state.use3d
    val sumText = if (g.die1 == null) {
        stringResource(R.string.game_no_roll)
    } else {
        "${g.die1} + ${g.die2} = ${g.die1!! + g.die2!!}"
    }

    Surface(
        color = WoodColors.PanelSolid,
        shape = RoundedCornerShape(16.dp),
        border = BorderStroke(1.dp, WoodColors.Line),
        modifier = Modifier
            .fillMaxWidth()
            .padding(8.dp)
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (showDice2d) {
                    DiceView(value = state.displayDie1, size = 44.dp)
                    Spacer(modifier = Modifier.width(8.dp))
                    DiceView(value = state.displayDie2, size = 44.dp)
                    Spacer(modifier = Modifier.width(12.dp))
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = sumText,
                        fontWeight = FontWeight.ExtraBold,
                        fontSize = 16.sp,
                        color = WoodColors.Ink,
                        modifier = Modifier.testTag("dice_sum_label")
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        for (d in dice) {
                            DiceToken(text = "Dado $d", bonus = false)
                        }
                        if (g.pendingBonus > 0) {
                            DiceToken(text = "Bonus +${g.pendingBonus}", bonus = true)
                        }
                        if (dice.isEmpty() && g.pendingBonus == 0) {
                            Text(
                                text = "por jugar: —",
                                color = WoodColors.Muted,
                                fontSize = 12.sp
                            )
                        }
                    }
                }
                Spacer(modifier = Modifier.width(8.dp))
                AmberButton(
                    label = if (state.busy && g.die1 == null) {
                        stringResource(R.string.game_rolling)
                    } else {
                        stringResource(R.string.game_roll_dice)
                    },
                    icon = Icons.Filled.Casino,
                    modifier = Modifier
                        .widthIn(min = 148.dp)
                        .testTag("roll_dice_button"),
                    onClick = if (canRoll) vm::rollDice else null
                )
            }

            if (state.selectedMoves.any { it.pieceIds.size == 2 }) {
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = stringResource(R.string.game_tower_prompt),
                    color = WoodColors.Gold,
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Black,
                    letterSpacing = 1.0.sp
                )
            }

            Spacer(modifier = Modifier.height(10.dp))

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(44.dp),
                contentAlignment = Alignment.CenterStart
            ) {
                if (state.selectedMoves.isEmpty()) {
                    Text(
                        text = state.hint,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis,
                        color = WoodColors.Ink,
                        modifier = Modifier.testTag("game_hint")
                    )
                } else {
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        modifier = Modifier.testTag("move_options")
                    ) {
                        items(state.selectedMoves) { m ->
                            MoveChip(
                                label = moveChipLabel(g, m),
                                move = m,
                                onClick = { vm.onMoveChipClick(m) }
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(6.dp))

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .clickable { vm.setHistoryVisible(true) }
                    .padding(vertical = 6.dp)
                    .testTag("history_button"),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = Icons.Filled.History,
                    contentDescription = null,
                    tint = WoodColors.Gold,
                    modifier = Modifier.size(16.dp)
                )
                Spacer(modifier = Modifier.width(6.dp))
                Text(
                    text = state.log.firstOrNull() ?: stringResource(R.string.game_history_empty),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    color = WoodColors.Muted,
                    fontSize = 13.sp,
                    modifier = Modifier.weight(1f)
                )
                Icon(
                    imageVector = Icons.Filled.ExpandLess,
                    contentDescription = "Ver historial",
                    tint = WoodColors.Muted,
                    modifier = Modifier.size(18.dp)
                )
            }
        }
    }
}

@Composable
private fun DiceToken(text: String, bonus: Boolean) {
    Surface(
        color = Color(0xFF170E07),
        shape = CircleShape,
        border = BorderStroke(1.dp, if (bonus) WoodColors.Gold else WoodColors.Line)
    ) {
        Text(
            text = text,
            fontSize = 12.sp,
            fontWeight = FontWeight.Bold,
            color = if (bonus) WoodColors.Gold else WoodColors.Ink,
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp)
        )
    }
}

@Composable
private fun MoveChip(
    label: String,
    move: Move,
    onClick: () -> Unit
) {
    Surface(
        color = WoodColors.ChipBg,
        shape = CircleShape,
        border = BorderStroke(
            width = 1.dp,
            color = if (move.isCapture) WoodColors.Danger else WoodColors.Amber.copy(alpha = 0.7f)
        ),
        onClick = onClick,
        modifier = Modifier
            .height(42.dp)
            .testTag("move_chip_${move.kind.protocolName}_${move.steps}_${move.targetProgress}_${move.targetNodeId}")
    ) {
        Box(
            modifier = Modifier.padding(horizontal = 16.dp),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = label,
                color = WoodColors.Ink,
                fontWeight = FontWeight.Bold
            )
        }
    }
}
