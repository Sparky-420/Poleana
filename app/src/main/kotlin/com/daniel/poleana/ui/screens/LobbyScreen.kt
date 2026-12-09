package com.daniel.poleana.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.WifiTethering
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.daniel.poleana.R
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.ui.theme.AmberButton
import com.daniel.poleana.ui.theme.WoodBackground
import com.daniel.poleana.ui.theme.WoodColors
import com.daniel.poleana.ui.theme.WoodLabelStyle
import com.daniel.poleana.ui.theme.WoodTitleStyle
import com.daniel.poleana.ui.theme.playerTint
import kotlinx.coroutines.launch

@Composable
fun LobbyScreen(
    configs: List<PlayerConfig>,
    onBack: () -> Unit,
    onStartGame: (List<PlayerConfig>) -> Unit
) {
    val names = remember(configs) {
        mutableStateListOf<String>().apply { addAll(configs.map { it.name }) }
    }
    val ready = remember(configs) {
        mutableStateListOf<Boolean>().apply { repeat(configs.size) { add(true) } }
    }
    var draftMessage by remember { mutableStateOf("") }
    val chat = remember {
        mutableStateListOf("Sala local creada. ¡Que comience la partida!")
    }
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val allReadyWarning = stringResource(R.string.lobby_all_ready_warning)

    fun sendChat() {
        val text = draftMessage.trim()
        if (text.isEmpty()) return
        val sender = names.firstOrNull()?.trim()?.ifEmpty { "Jugador 1" } ?: "Jugador 1"
        chat.add("$sender: $text")
        draftMessage = ""
    }

    WoodBackground {
        Scaffold(
            containerColor = Color.Transparent,
            snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
            contentWindowInsets = WindowInsets.safeDrawing
        ) { innerPadding ->
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.TopCenter
            ) {
                Column(
                    modifier = Modifier
                        .widthIn(max = 600.dp)
                        .fillMaxSize()
                        .padding(start = 20.dp, top = 12.dp, end = 20.dp, bottom = 20.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        IconButton(
                            onClick = onBack,
                            modifier = Modifier.testTag("lobby_back_button")
                        ) {
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                                contentDescription = "Volver",
                                tint = WoodColors.Ink
                            )
                        }
                        Text(
                            text = stringResource(R.string.lobby_title),
                            style = WoodTitleStyle.copy(fontSize = 25.sp),
                            modifier = Modifier.weight(1f)
                        )
                        Icon(
                            imageVector = Icons.Filled.WifiTethering,
                            contentDescription = null,
                            tint = WoodColors.Success,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        Text(
                            text = stringResource(R.string.lobby_local_badge),
                            style = WoodLabelStyle
                        )
                    }

                    Spacer(modifier = Modifier.height(12.dp))

                    Surface(
                        color = WoodColors.PanelSolid,
                        shape = RoundedCornerShape(22.dp),
                        border = BorderStroke(1.dp, WoodColors.Line),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(modifier = Modifier.padding(16.dp)) {
                            Text(text = stringResource(R.string.label_your_team), style = WoodLabelStyle)
                            Spacer(modifier = Modifier.height(12.dp))
                            for (i in configs.indices) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(bottom = 9.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .size(12.dp)
                                            .clip(CircleShape)
                                            .background(playerTint(configs[i].color))
                                    )
                                    Spacer(modifier = Modifier.width(9.dp))
                                    OutlinedTextField(
                                        value = names[i],
                                        onValueChange = { names[i] = it },
                                        singleLine = true,
                                        placeholder = { Text("Nombre", color = WoodColors.Muted) },
                                        shape = RoundedCornerShape(12.dp),
                                        colors = OutlinedTextFieldDefaults.colors(
                                            focusedTextColor = WoodColors.Ink,
                                            unfocusedTextColor = WoodColors.Ink,
                                            focusedContainerColor = WoodColors.ChipBg,
                                            unfocusedContainerColor = WoodColors.ChipBg,
                                            focusedBorderColor = WoodColors.Blue,
                                            unfocusedBorderColor = Color.Transparent
                                        ),
                                        modifier = Modifier.weight(1f)
                                    )
                                    Spacer(modifier = Modifier.width(8.dp))
                                    FilterChip(
                                        selected = ready[i],
                                        onClick = { ready[i] = !ready[i] },
                                        label = {
                                            Text(
                                                text = if (ready[i]) "Listo" else "Preparando",
                                                color = if (ready[i]) WoodColors.Success else WoodColors.Muted
                                            )
                                        },
                                        leadingIcon = if (ready[i]) {
                                            {
                                                Icon(
                                                    imageVector = Icons.Filled.Check,
                                                    contentDescription = null,
                                                    tint = WoodColors.Success,
                                                    modifier = Modifier.size(16.dp)
                                                )
                                            }
                                        } else {
                                            null
                                        },
                                        colors = FilterChipDefaults.filterChipColors(
                                            selectedContainerColor = Color(0x3343D6A0),
                                            containerColor = WoodColors.ChipBg
                                        )
                                    )
                                }
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(14.dp))

                    Surface(
                        color = WoodColors.PanelSolid,
                        shape = RoundedCornerShape(22.dp),
                        border = BorderStroke(1.dp, WoodColors.Line),
                        modifier = Modifier
                            .fillMaxWidth()
                            .weight(1f)
                    ) {
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(16.dp)
                        ) {
                            Text(text = stringResource(R.string.lobby_chat_title), style = WoodLabelStyle)
                            Spacer(modifier = Modifier.height(10.dp))
                            LazyColumn(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .weight(1f)
                            ) {
                                items(chat) { line ->
                                    Box(
                                        modifier = Modifier
                                            .padding(bottom = 8.dp)
                                            .clip(RoundedCornerShape(14.dp))
                                            .background(WoodColors.ChipBg)
                                            .padding(horizontal = 12.dp, vertical = 9.dp)
                                    ) {
                                        Text(text = line, color = WoodColors.Ink)
                                    }
                                }
                            }
                            Spacer(modifier = Modifier.height(8.dp))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                OutlinedTextField(
                                    value = draftMessage,
                                    onValueChange = { draftMessage = it },
                                    singleLine = true,
                                    placeholder = {
                                        Text(
                                            text = stringResource(R.string.lobby_chat_hint),
                                            color = WoodColors.Muted
                                        )
                                    },
                                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                                    keyboardActions = KeyboardActions(onSend = { sendChat() }),
                                    shape = RoundedCornerShape(16.dp),
                                    colors = OutlinedTextFieldDefaults.colors(
                                        focusedTextColor = WoodColors.Ink,
                                        unfocusedTextColor = WoodColors.Ink,
                                        focusedContainerColor = WoodColors.ChipBg,
                                        unfocusedContainerColor = WoodColors.ChipBg,
                                        focusedBorderColor = WoodColors.Blue,
                                        unfocusedBorderColor = Color.Transparent
                                    ),
                                    modifier = Modifier.weight(1f)
                                )
                                IconButton(
                                    onClick = ::sendChat,
                                    modifier = Modifier.size(48.dp)
                                ) {
                                    Icon(
                                        imageVector = Icons.AutoMirrored.Filled.Send,
                                        contentDescription = "Enviar",
                                        tint = WoodColors.Blue
                                    )
                                }
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(14.dp))
                    AmberButton(
                        label = stringResource(R.string.lobby_ready_cta),
                        icon = Icons.Filled.PlayArrow,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("lobby_start_button"),
                        onClick = {
                            if (ready.any { !it }) {
                                scope.launch {
                                    snackbarHostState.showSnackbar(allReadyWarning)
                                }
                                return@AmberButton
                            }
                            val finalConfigs = configs.mapIndexed { i, p ->
                                PlayerConfig(
                                    name = names[i].trim().ifEmpty { "Jugador ${i + 1}" },
                                    color = p.color,
                                    isCpu = false
                                )
                            }
                            onStartGame(finalConfigs)
                        }
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = stringResource(R.string.lobby_local_note),
                        color = WoodColors.Muted,
                        fontSize = 11.sp,
                        modifier = Modifier.align(Alignment.CenterHorizontally)
                    )
                }
            }
        }
    }
}
