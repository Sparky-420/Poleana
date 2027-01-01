package com.daniel.poleana.ui.screens

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.daniel.poleana.board3d.Board3DController
import com.daniel.poleana.board3d.BoardEvent
import com.daniel.poleana.board3d.encodeMove
import com.daniel.poleana.board3d.encodeOptions
import com.daniel.poleana.board3d.encodeRoll
import com.daniel.poleana.board3d.encodeSetup
import com.daniel.poleana.board3d.encodeState
import com.daniel.poleana.board3d.moveChipLabel
import com.daniel.poleana.board3d.pieceKey
import com.daniel.poleana.game.Move
import com.daniel.poleana.game.Player
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.game.PoleanaGame
import com.daniel.poleana.game.chooseCpuMove
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlin.random.Random

data class CaptureAlert(
    val hasBonus: Boolean
)

data class GameUiState(
    val game: PoleanaGame,
    val stateVersion: Int = 0,
    val log: List<String> = emptyList(),
    val selectedKey: String? = null,
    val busy: Boolean = false,
    val winnerToShow: Player? = null,
    val captureAlert: CaptureAlert? = null,
    val showPauseDialog: Boolean = false,
    val showHistorySheet: Boolean = false,
    val sound: Boolean = true,
    val haptics: Boolean = true,
    val use3d: Boolean = true,
    val followTurn: Boolean = true,
    val displayDie1: Int = 1,
    val displayDie2: Int = 1,
    val hint: String = "Toca \"Tirar los dados\" para empezar."
) {
    val legalMoves: List<Move>
        get() = if (game.canRoll) emptyList() else game.legalMoves()

    val humanTurn: Boolean
        get() = !game.isGameOver && !game.currentPlayer.isCpu

    val interactive: Boolean
        get() = humanTurn && !busy && !game.canRoll

    val legalPieceKeys: Set<String>
        get() = if (!interactive) {
            emptySet()
        } else {
            buildSet {
                for (m in legalMoves) {
                    for (id in m.pieceIds) {
                        add(pieceKey(game.currentPlayerIndex, id))
                    }
                }
            }
        }

    val selectedMoves: List<Move>
        get() {
            val sel = selectedKey ?: return emptyList()
            if (!interactive) return emptyList()
            val id = sel.split("-")[1].toInt()
            return legalMoves.filter { id in it.pieceIds }
        }
}

sealed interface GameEffect {
    data class Snackbar(val message: String) : GameEffect
    data object HapticTap : GameEffect
    data object HapticStrong : GameEffect
}

class GameViewModel(
    private val configs: List<PlayerConfig>,
    allow3d: Boolean,
    initialSound: Boolean,
    initialHaptics: Boolean
) : ViewModel() {

    val boardController = Board3DController()
    private val random = Random.Default

    private val _uiState = MutableStateFlow(
        GameUiState(
            game = PoleanaGame(configs = configs),
            sound = initialSound,
            haptics = initialHaptics,
            use3d = allow3d
        )
    )
    val uiState: StateFlow<GameUiState> = _uiState.asStateFlow()

    private val _effects = MutableSharedFlow<GameEffect>(extraBufferCapacity = 8)
    val effects: SharedFlow<GameEffect> = _effects.asSharedFlow()

    private var sentMoves: List<Move> = emptyList()
    private var winnerShown = false
    private var cpuJob: Job? = null
    private var winJob: Job? = null

    init {
        val startName = _uiState.value.game.currentPlayer.name
        _uiState.update { it.copy(log = listOf("Empieza $startName.")) }
        refresh()
    }

    private val viewerColor: PlayerColor
        get() {
            val g = _uiState.value.game
            return (g.players.firstOrNull { !it.isCpu } ?: g.players.first()).color
        }

    private val board3dActive: Boolean
        get() = _uiState.value.use3d && boardController.ready

    private fun addLog(text: String) {
        _uiState.update { state ->
            val next = (listOf(text) + state.log).take(40)
            state.copy(log = next)
        }
    }

    private fun sendSetup() {
        val s = _uiState.value
        boardController.send(
            encodeSetup(
                game = s.game,
                viewer = viewerColor,
                followTurn = s.followTurn,
                sound = s.sound
            )
        )
    }

    private fun sendState() {
        if (!board3dActive) return
        val s = _uiState.value
        val moves = s.legalMoves
        sentMoves = moves
        boardController.send(
            encodeState(
                game = s.game,
                moves = moves,
                interactive = s.interactive,
                selectedKey = s.selectedKey
            )
        )
    }

    fun onBoardEvent(event: BoardEvent) {
        when (event) {
            is BoardEvent.BoardReady -> {
                sendSetup()
                sendState()
                _uiState.update { it.copy(stateVersion = it.stateVersion + 1) }
            }
            is BoardEvent.BoardPieceTap -> onPieceTap(event.playerIndex, event.pieceId)
            is BoardEvent.BoardChooseMove -> {
                val s = _uiState.value
                if (!s.interactive || event.moveIndex !in sentMoves.indices) return
                val move = sentMoves[event.moveIndex]
                if (move in s.legalMoves) {
                    viewModelScope.launch { playMove(move) }
                }
            }
            else -> Unit
        }
    }

    fun onBoardUnavailable(@Suppress("UNUSED_PARAMETER") reason: String) {
        if (!_uiState.value.use3d) return
        _uiState.update { it.copy(use3d = false) }
        _effects.tryEmit(
            GameEffect.Snackbar("Este teléfono no puede mostrar el 3D. Seguimos con el tablero 2D.")
        )
    }

    private fun refresh() {
        _uiState.update { s ->
            val g = s.game
            val moves = if (g.canRoll) emptyList() else g.legalMoves()
            val hint = when {
                g.isGameOver -> "¡${g.players[g.winnerIndex!!].name} ganó!"
                g.currentPlayer.isCpu -> "${g.currentPlayer.name} está pensando…"
                g.needsBonusMove -> "¡Comiste! Bono +10; si capturas otra vez, se encadena otro +10."
                g.canRoll -> "${g.currentPlayer.name}: tira los dados."
                moves.isEmpty() -> "Sin jugada legal."
                s.selectedKey == null -> "Toca una ficha iluminada."
                else -> "Elige el destino o una opción."
            }
            s.copy(hint = hint, stateVersion = s.stateVersion + 1)
        }
        sendState()
        maybeShowWinner()
        runCpuTurnIfNeeded()
    }

    fun rollDice() {
        val s = _uiState.value
        if (s.busy || !s.game.canRoll || s.game.isGameOver || !s.humanTurn) return
        if (s.haptics) _effects.tryEmit(GameEffect.HapticTap)
        viewModelScope.launch { doRoll() }
    }

    private suspend fun doRoll() {
        val s = _uiState.value
        val g = s.game
        if (s.busy || !g.canRoll || g.isGameOver) return
        _uiState.update { it.copy(busy = true, selectedKey = null) }
        sendState()

        g.rollDice()
        val d1 = g.die1!!
        val d2 = g.die2!!

        if (board3dActive) {
            boardController.animate { id -> encodeRoll(id, d1, d2) }
        } else {
            repeat(5) {
                _uiState.update {
                    it.copy(
                        displayDie1 = random.nextInt(6) + 1,
                        displayDie2 = random.nextInt(6) + 1
                    )
                }
                delay(90L)
            }
        }

        _uiState.update {
            it.copy(
                displayDie1 = d1,
                displayDie2 = d2,
                stateVersion = it.stateVersion + 1
            )
        }
        val doubleSuffix = if (g.lastRollWasDouble) " (dobles: tira de nuevo)" else ""
        addLog("${g.currentPlayer.name} tiró $d1 y $d2$doubleSuffix.")

        _uiState.update { it.copy(busy = false) }
        if (g.legalMoves().isEmpty() && !g.canRoll) {
            _uiState.update { it.copy(busy = true) }
            refresh()
            addLog("Sin jugada legal, el turno pasa.")
            delay(1100L)
            _uiState.update { it.copy(busy = false) }
            if (!g.isGameOver && !g.canRoll && g.legalMoves().isEmpty()) {
                g.passTurn()
            }
        }
        refresh()
    }

    fun onMoveChipClick(move: Move) {
        val s = _uiState.value
        if (s.busy || s.game.isGameOver || !s.humanTurn) return
        if (s.haptics) _effects.tryEmit(GameEffect.HapticTap)
        viewModelScope.launch { playMove(move) }
    }

    private suspend fun playMove(move: Move) {
        val s = _uiState.value
        val g = s.game
        if (s.busy || g.isGameOver) return

        _uiState.update { it.copy(busy = true, selectedKey = null) }
        val player = g.currentPlayer
        val moveLabel = moveChipLabel(g, move)

        if (board3dActive) {
            sendState()
            boardController.animate { id -> encodeMove(id, g, move) }
        }

        g.applyMove(move)
        var text = "${player.name}: $moveLabel"
        if (move.isCapture) {
            text += if (g.pendingBonus > 0) " ¡Capturado! +10." else " ¡Capturado!"
            if (_uiState.value.haptics) _effects.tryEmit(GameEffect.HapticStrong)
        }
        addLog(text)

        if (move.isCapture && !player.isCpu) {
            _uiState.update {
                it.copy(
                    captureAlert = CaptureAlert(hasBonus = g.pendingBonus > 0),
                    stateVersion = it.stateVersion + 1
                )
            }
            // Wait until user dismisses capture dialog before advancing CPU/next turn
            return
        }

        _uiState.update { it.copy(busy = false) }
        refresh()
    }

    fun dismissCaptureAlert() {
        _uiState.update { it.copy(captureAlert = null, busy = false) }
        refresh()
    }

    fun onPieceTap(playerIndex: Int, pieceId: Int) {
        val s = _uiState.value
        val g = s.game
        if (!s.humanTurn || s.busy) return
        if (playerIndex != g.currentPlayerIndex) return
        if (g.canRoll) {
            _uiState.update { it.copy(hint = "Primero tira los dados.") }
            return
        }
        var id = pieceId
        var moves = s.legalMoves.filter { id in it.pieceIds }
        if (moves.isEmpty() && g.currentPlayer.pieces[pieceId].inPatio) {
            val exit = s.legalMoves.filter { g.currentPlayer.pieces[it.pieceIds.first()].inPatio }
            if (exit.isNotEmpty()) {
                id = exit.first().pieceIds.first()
                moves = exit
            }
        }
        if (moves.isEmpty()) {
            _uiState.update { it.copy(hint = "Esa ficha no se puede mover ahora.") }
            return
        }
        if (s.haptics) _effects.tryEmit(GameEffect.HapticTap)
        val key = pieceKey(playerIndex, id)
        _uiState.update {
            it.copy(selectedKey = if (it.selectedKey == key) null else key)
        }
        refresh()
    }

    private fun runCpuTurnIfNeeded() {
        val s = _uiState.value
        if (cpuJob?.isActive == true || s.busy || s.captureAlert != null) return
        if (s.game.isGameOver || !s.game.currentPlayer.isCpu) return

        cpuJob = viewModelScope.launch {
            while (true) {
                val curState = _uiState.value
                val g = curState.game
                if (g.isGameOver || !g.currentPlayer.isCpu) break
                delay(700L)
                if (g.isGameOver || !g.currentPlayer.isCpu) break
                if (g.canRoll) {
                    doRoll()
                } else {
                    val move = chooseCpuMove(g)
                    if (move == null) {
                        g.passTurn()
                        refresh()
                        continue
                    }
                    delay(450L)
                    if (g.isGameOver) break
                    playMove(move)
                }
            }
        }
    }

    private fun maybeShowWinner() {
        val g = _uiState.value.game
        if (!g.isGameOver || winnerShown) return
        winnerShown = true
        val winner = g.players[g.winnerIndex!!]
        winJob?.cancel()
        winJob = viewModelScope.launch {
            delay(900L)
            _uiState.update { it.copy(winnerToShow = winner) }
        }
    }

    fun restart() {
        cpuJob?.cancel()
        winJob?.cancel()
        winnerShown = false
        val newGame = PoleanaGame(configs = configs)
        _uiState.update {
            it.copy(
                game = newGame,
                stateVersion = it.stateVersion + 1,
                log = listOf("Nueva partida. Empieza ${newGame.currentPlayer.name}."),
                selectedKey = null,
                busy = false,
                winnerToShow = null,
                captureAlert = null,
                showPauseDialog = false,
                displayDie1 = 1,
                displayDie2 = 1
            )
        }
        sendSetup()
        refresh()
    }

    fun toggleSound() {
        val next = !_uiState.value.sound
        _uiState.update { it.copy(sound = next) }
        boardController.send(encodeOptions(sound = next))
    }

    fun toggle3d() {
        val next = !_uiState.value.use3d
        if (!next) boardController.ready = false
        _uiState.update { it.copy(use3d = next) }
    }

    fun toggleFollowTurn() {
        val next = !_uiState.value.followTurn
        _uiState.update { it.copy(followTurn = next) }
        boardController.send(encodeOptions(followTurn = next))
    }

    fun setPauseVisible(visible: Boolean) {
        _uiState.update { it.copy(showPauseDialog = visible) }
    }

    fun setHistoryVisible(visible: Boolean) {
        _uiState.update { it.copy(showHistorySheet = visible) }
    }
}
