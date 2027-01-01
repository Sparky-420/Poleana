package com.daniel.poleana.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.MenuBook
import androidx.compose.material.icons.filled.Casino
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.outlined.Circle
import androidx.compose.material.icons.outlined.Groups
import androidx.compose.material.icons.outlined.Leaderboard
import androidx.compose.material.icons.outlined.MeetingRoom
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.SmartToy
import androidx.compose.material.icons.outlined.Tune
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.daniel.poleana.R
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.ui.theme.AmberButton
import com.daniel.poleana.ui.theme.WoodBackground
import com.daniel.poleana.ui.theme.WoodColors
import com.daniel.poleana.ui.theme.WoodLabelStyle
import com.daniel.poleana.ui.theme.WoodTitleStyle
import com.daniel.poleana.ui.theme.playerTint

@OptIn(ExperimentalLayoutApi::class, ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    onStartGame: (configs: List<PlayerConfig>, sound: Boolean, haptics: Boolean) -> Unit,
    onOpenLobby: (configs: List<PlayerConfig>, sound: Boolean, haptics: Boolean) -> Unit,
    onOpenRules: () -> Unit
) {
    var playerCount by rememberSaveable { mutableIntStateOf(2) }
    var vsCpu by rememberSaveable { mutableStateOf(true) }
    var humanColorOrdinal by rememberSaveable { mutableIntStateOf(PlayerColor.BLUE.ordinal) }
    var playerName by rememberSaveable { mutableStateOf("Jugador 1") }
    var sound by rememberSaveable { mutableStateOf(true) }
    var haptics by rememberSaveable { mutableStateOf(true) }

    var showOptionsSheet by rememberSaveable { mutableStateOf(false) }
    var showProfileDialog by rememberSaveable { mutableStateOf(false) }
    var showResultsDialog by rememberSaveable { mutableStateOf(false) }

    val activeColors = PlayerColor.entries.take(playerCount)
    val humanColor = PlayerColor.entries[humanColorOrdinal].let { c ->
        if (c in activeColors) c else PlayerColor.BLUE
    }

    fun buildConfigs(forceHuman: Boolean = false): List<PlayerConfig> {
        val cleanName = playerName.trim().ifEmpty { "Jugador 1" }
        return activeColors.mapIndexed { i, color ->
            val isHuman = forceHuman || !vsCpu || color == humanColor
            val name = when {
                !isHuman -> "CPU ${color.label}"
                vsCpu -> "Tú (${color.label})"
                i == 0 -> cleanName
                else -> "Jugador ${i + 1}"
            }
            PlayerConfig(name = name, color = color, isCpu = !isHuman)
        }
    }

    WoodBackground {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing),
            contentAlignment = Alignment.TopCenter
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 600.dp)
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 22.dp, end = 22.dp, top = 18.dp, bottom = 30.dp)
            ) {
                // Header
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .shadow(10.dp, RoundedCornerShape(16.dp), ambientColor = Color(0x66FFB52E))
                            .clip(RoundedCornerShape(16.dp))
                            .background(WoodColors.AmberGradient),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Casino,
                            contentDescription = "Poleana",
                            tint = WoodColors.OnAmber,
                            modifier = Modifier.size(28.dp)
                        )
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = stringResource(R.string.app_name),
                            style = WoodTitleStyle.copy(fontSize = 27.sp, letterSpacing = 2.2.sp)
                        )
                        Text(
                            text = stringResource(R.string.subtitle_mexican_classic),
                            style = WoodLabelStyle
                        )
                    }
                    RoundIconBtn(
                        icon = Icons.Outlined.Person,
                        contentDescription = stringResource(R.string.profile_title),
                        testTag = "profile_button",
                        onClick = { showProfileDialog = true }
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    RoundIconBtn(
                        icon = Icons.Outlined.Tune,
                        contentDescription = stringResource(R.string.options_title),
                        testTag = "options_button",
                        onClick = { showOptionsSheet = true }
                    )
                }

                Spacer(modifier = Modifier.height(28.dp))

                // Hero Card
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .shadow(18.dp, RoundedCornerShape(28.dp), ambientColor = Color(0x332D8FEA))
                        .clip(RoundedCornerShape(28.dp))
                        .background(
                            Brush.linearGradient(
                                colors = listOf(
                                    Color(0xCC234568),
                                    Color(0xAA10243D),
                                    Color(0xCC0D1D32)
                                )
                            )
                        )
                        .border(1.dp, Color(0x557BA8D7), RoundedCornerShape(28.dp))
                        .padding(start = 22.dp, top = 26.dp, end = 22.dp, bottom = 22.dp)
                ) {
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Box(
                            modifier = Modifier
                                .size(104.dp)
                                .clip(CircleShape)
                                .background(Color(0x332E80C9))
                                .border(1.5.dp, Color(0x667DBBFF), CircleShape),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Casino,
                                contentDescription = null,
                                tint = WoodColors.Amber,
                                modifier = Modifier.size(58.dp)
                            )
                        }
                        Spacer(modifier = Modifier.height(18.dp))
                        Text(
                            text = stringResource(R.string.hero_title),
                            textAlign = TextAlign.Center,
                            style = WoodTitleStyle.copy(fontSize = 29.sp, lineHeight = 33.sp)
                        )
                        Spacer(modifier = Modifier.height(9.dp))
                        Text(
                            text = stringResource(R.string.hero_subtitle),
                            textAlign = TextAlign.Center,
                            color = WoodColors.Muted,
                            fontSize = 14.sp,
                            lineHeight = 20.sp
                        )
                        Spacer(modifier = Modifier.height(22.dp))
                        AmberButton(
                            label = stringResource(R.string.action_start_game),
                            icon = Icons.Filled.PlayArrow,
                            height = 60.dp,
                            modifier = Modifier
                                .fillMaxWidth()
                                .testTag("start_game_button"),
                            onClick = { onStartGame(buildConfigs(), sound, haptics) }
                        )
                    }
                }

                Spacer(modifier = Modifier.height(24.dp))
                Text(
                    text = stringResource(R.string.section_prepare_game),
                    style = WoodLabelStyle.copy(letterSpacing = 1.8.sp)
                )
                Spacer(modifier = Modifier.height(12.dp))

                // Setup Glass Panel
                Surface(
                    color = WoodColors.PanelSolid,
                    shape = RoundedCornerShape(24.dp),
                    border = BorderStroke(1.dp, WoodColors.Line),
                    shadowElevation = 8.dp,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Column(modifier = Modifier.padding(18.dp)) {
                        Text(text = stringResource(R.string.label_players), style = WoodLabelStyle)
                        Spacer(modifier = Modifier.height(10.dp))
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            for (n in listOf(2, 3, 4)) {
                                val selected = playerCount == n
                                Surface(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(54.dp)
                                        .testTag("player_count_$n"),
                                    color = if (selected) WoodColors.Blue else WoodColors.ChipBg,
                                    shape = RoundedCornerShape(16.dp),
                                    border = BorderStroke(1.dp, if (selected) WoodColors.Blue else WoodColors.Line),
                                    onClick = {
                                        playerCount = n
                                        val nextColors = PlayerColor.entries.take(n)
                                        if (PlayerColor.entries[humanColorOrdinal] !in nextColors) {
                                            humanColorOrdinal = PlayerColor.BLUE.ordinal
                                        }
                                    }
                                ) {
                                    Box(contentAlignment = Alignment.Center) {
                                        Text(
                                            text = "$n",
                                            fontSize = 19.sp,
                                            fontWeight = FontWeight.Black,
                                            color = if (selected) Color.White else WoodColors.Ink
                                        )
                                    }
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(20.dp))
                        Text(text = stringResource(R.string.label_game_mode), style = WoodLabelStyle)
                        Spacer(modifier = Modifier.height(10.dp))

                        ModeCard(
                            title = stringResource(R.string.mode_cpu_title),
                            subtitle = stringResource(R.string.mode_cpu_subtitle),
                            icon = Icons.Outlined.SmartToy,
                            selected = vsCpu,
                            testTag = "mode_cpu_button",
                            onClick = { vsCpu = true }
                        )
                        Spacer(modifier = Modifier.height(9.dp))
                        ModeCard(
                            title = stringResource(R.string.mode_local_title),
                            subtitle = stringResource(R.string.mode_local_subtitle),
                            icon = Icons.Outlined.Groups,
                            selected = !vsCpu,
                            testTag = "mode_local_button",
                            onClick = { vsCpu = false }
                        )

                        if (!vsCpu) {
                            Spacer(modifier = Modifier.height(8.dp))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.End
                            ) {
                                TextButton(
                                    onClick = { onOpenLobby(buildConfigs(forceHuman = true), sound, haptics) },
                                    modifier = Modifier.testTag("open_lobby_button")
                                ) {
                                    Icon(
                                        imageVector = Icons.Outlined.MeetingRoom,
                                        contentDescription = null,
                                        modifier = Modifier.size(18.dp)
                                    )
                                    Spacer(modifier = Modifier.width(6.dp))
                                    Text(text = stringResource(R.string.action_open_lobby))
                                }
                            }
                        }

                        if (vsCpu) {
                            Spacer(modifier = Modifier.height(20.dp))
                            Text(text = stringResource(R.string.label_your_team), style = WoodLabelStyle)
                            Spacer(modifier = Modifier.height(10.dp))
                            FlowRow(
                                horizontalArrangement = Arrangement.spacedBy(9.dp),
                                verticalArrangement = Arrangement.spacedBy(9.dp)
                            ) {
                                for (c in activeColors) {
                                    val selected = humanColor == c
                                    Surface(
                                        color = WoodColors.ChipBg,
                                        shape = RoundedCornerShape(15.dp),
                                        border = BorderStroke(
                                            width = if (selected) 2.2.dp else 1.dp,
                                            color = if (selected) playerTint(c) else WoodColors.Line
                                        ),
                                        onClick = { humanColorOrdinal = c.ordinal },
                                        modifier = Modifier.testTag("color_${c.protocolName}_button")
                                    ) {
                                        Row(
                                            modifier = Modifier.padding(horizontal = 13.dp, vertical = 11.dp),
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Box(
                                                modifier = Modifier
                                                    .size(13.dp)
                                                    .clip(CircleShape)
                                                    .background(playerTint(c))
                                            )
                                            Spacer(modifier = Modifier.width(8.dp))
                                            Text(
                                                text = c.label,
                                                color = WoodColors.Ink,
                                                fontWeight = FontWeight.ExtraBold
                                            )
                                            if (selected) {
                                                Spacer(modifier = Modifier.width(5.dp))
                                                Icon(
                                                    imageVector = Icons.Filled.Check,
                                                    contentDescription = "Seleccionado",
                                                    tint = WoodColors.Success,
                                                    modifier = Modifier.size(15.dp)
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            Spacer(modifier = Modifier.height(16.dp))
                            OutlinedTextField(
                                value = playerName,
                                onValueChange = { playerName = it },
                                singleLine = true,
                                label = { Text(stringResource(R.string.label_player_name)) },
                                leadingIcon = {
                                    Icon(
                                        imageVector = Icons.Outlined.Person,
                                        contentDescription = null,
                                        tint = WoodColors.Blue
                                    )
                                },
                                shape = RoundedCornerShape(16.dp),
                                colors = OutlinedTextFieldDefaults.colors(
                                    focusedTextColor = WoodColors.Ink,
                                    unfocusedTextColor = WoodColors.Ink,
                                    focusedContainerColor = WoodColors.ChipBg,
                                    unfocusedContainerColor = WoodColors.ChipBg,
                                    focusedBorderColor = WoodColors.Blue,
                                    unfocusedBorderColor = WoodColors.Line,
                                    focusedLabelColor = WoodColors.Blue,
                                    unfocusedLabelColor = WoodColors.Muted
                                ),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .testTag("player_name_input")
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(18.dp))

                // Secondary Actions
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    OutlinedButton(
                        onClick = onOpenRules,
                        shape = RoundedCornerShape(18.dp),
                        border = BorderStroke(1.dp, WoodColors.Line),
                        modifier = Modifier
                            .weight(1f)
                            .height(54.dp)
                            .testTag("tutorial_button")
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Outlined.MenuBook,
                            contentDescription = null,
                            tint = WoodColors.Ink,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(text = stringResource(R.string.action_tutorial), color = WoodColors.Ink)
                    }
                    OutlinedButton(
                        onClick = { showResultsDialog = true },
                        shape = RoundedCornerShape(18.dp),
                        border = BorderStroke(1.dp, WoodColors.Line),
                        modifier = Modifier
                            .weight(1f)
                            .height(54.dp)
                            .testTag("results_button")
                    ) {
                        Icon(
                            imageVector = Icons.Outlined.Leaderboard,
                            contentDescription = null,
                            tint = WoodColors.Ink,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(text = stringResource(R.string.action_results), color = WoodColors.Ink)
                    }
                }

                Spacer(modifier = Modifier.height(18.dp))
                Text(
                    text = stringResource(R.string.footer_tagline),
                    textAlign = TextAlign.Center,
                    color = WoodColors.Muted,
                    fontSize = 11.sp,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }
    }

    if (showOptionsSheet) {
        ModalBottomSheet(
            onDismissRequest = { showOptionsSheet = false },
            containerColor = WoodColors.Panel2
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(start = 22.dp, end = 22.dp, top = 4.dp, bottom = 32.dp)
            ) {
                Text(
                    text = stringResource(R.string.options_title),
                    style = WoodTitleStyle.copy(fontSize = 24.sp)
                )
                Spacer(modifier = Modifier.height(14.dp))
                OptionSwitchRow(
                    title = stringResource(R.string.option_sound_title),
                    subtitle = stringResource(R.string.option_sound_subtitle),
                    checked = sound,
                    onCheckedChange = { sound = it }
                )
                Spacer(modifier = Modifier.height(8.dp))
                OptionSwitchRow(
                    title = stringResource(R.string.option_haptics_title),
                    subtitle = stringResource(R.string.option_haptics_subtitle),
                    checked = haptics,
                    onCheckedChange = { haptics = it }
                )
            }
        }
    }

    if (showProfileDialog) {
        AlertDialog(
            onDismissRequest = { showProfileDialog = false },
            containerColor = WoodColors.Panel2,
            title = { Text(stringResource(R.string.profile_title), color = WoodColors.Ink) },
            text = {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(64.dp)
                            .clip(CircleShape)
                            .background(WoodColors.Blue),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Outlined.Person,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(36.dp)
                        )
                    }
                    Spacer(modifier = Modifier.height(14.dp))
                    Text(
                        text = playerName.trim().ifEmpty { "Jugador 1" },
                        fontWeight = FontWeight.ExtraBold,
                        color = WoodColors.Ink
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = stringResource(R.string.profile_empty_stats),
                        textAlign = TextAlign.Center,
                        color = WoodColors.Muted
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = { showProfileDialog = false }) {
                    Text(stringResource(R.string.action_close), color = WoodColors.Amber)
                }
            }
        )
    }

    if (showResultsDialog) {
        AlertDialog(
            onDismissRequest = { showResultsDialog = false },
            containerColor = WoodColors.Panel2,
            title = { Text(stringResource(R.string.results_title), color = WoodColors.Ink) },
            text = {
                Text(
                    text = stringResource(R.string.results_empty),
                    color = WoodColors.Muted
                )
            },
            confirmButton = {
                TextButton(onClick = { showResultsDialog = false }) {
                    Text(stringResource(R.string.action_back_to_menu), color = WoodColors.Amber)
                }
            }
        )
    }
}

@Composable
private fun RoundIconBtn(
    icon: ImageVector,
    contentDescription: String,
    testTag: String,
    onClick: () -> Unit
) {
    Surface(
        shape = CircleShape,
        color = WoodColors.PanelSolid,
        border = BorderStroke(1.dp, WoodColors.Line)
    ) {
        IconButton(
            onClick = onClick,
            modifier = Modifier
                .size(48.dp)
                .testTag(testTag)
        ) {
            Icon(
                imageVector = icon,
                contentDescription = contentDescription,
                tint = WoodColors.Ink
            )
        }
    }
}

@Composable
private fun ModeCard(
    title: String,
    subtitle: String,
    icon: ImageVector,
    selected: Boolean,
    testTag: String,
    onClick: () -> Unit
) {
    Surface(
        color = if (selected) Color(0x334C9EFF) else WoodColors.ChipBg,
        shape = RoundedCornerShape(18.dp),
        border = BorderStroke(if (selected) 1.7.dp else 1.dp, if (selected) WoodColors.Blue else WoodColors.Line),
        onClick = onClick,
        modifier = Modifier
            .fillMaxWidth()
            .testTag(testTag)
    ) {
        Row(
            modifier = Modifier.padding(15.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(42.dp)
                    .clip(RoundedCornerShape(13.dp))
                    .background(Color(0x224C9EFF)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = if (selected) WoodColors.Blue else WoodColors.Muted
                )
            }
            Spacer(modifier = Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = title,
                    color = WoodColors.Ink,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 15.sp
                )
                Spacer(modifier = Modifier.height(3.dp))
                Text(
                    text = subtitle,
                    color = WoodColors.Muted,
                    fontSize = 12.sp
                )
            }
            Icon(
                imageVector = if (selected) Icons.Filled.CheckCircle else Icons.Outlined.Circle,
                contentDescription = null,
                tint = if (selected) WoodColors.Success else WoodColors.Muted
            )
        }
    }
}

@Composable
private fun OptionSwitchRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .clickable(role = Role.Switch) { onCheckedChange(!checked) }
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(text = title, color = WoodColors.Ink, fontWeight = FontWeight.Bold)
            Text(text = subtitle, color = WoodColors.Muted, fontSize = 13.sp)
        }
        Switch(checked = checked, onCheckedChange = onCheckedChange)
    }
}
