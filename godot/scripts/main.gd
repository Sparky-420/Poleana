extends Node3D

const GameScript = preload("res://scripts/poleana_game.gd")
const BoardScript = preload("res://scripts/board_3d.gd")
var game: PoleanaGame
var board: PoleanaBoard3D
var hud: CanvasLayer
var status_label: Label
var dice_label: Label
var moves_box: HBoxContainer
var history_label: Label
var roll_button: Button
var police_toggle: CheckButton
var history: Array[String] = []

func _ready() -> void:
	game = GameScript.new(4,false)
	board = BoardScript.new()
	add_child(board)
	_build_hud()
	_refresh()

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(16,16)
	panel.size = Vector2(1312,176)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055,0.065,0.065,0.94)
	style.border_color = Color("#b58a48")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel",style)
	hud.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	panel.add_child(row)

	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(245,0)
	row.add_child(info)
	var title := Label.new()
	title.text = "POLEANA · LECUMBERRI"
	title.add_theme_font_size_override("font_size",20)
	title.add_theme_color_override("font_color",Color("#e3bd70"))
	info.add_child(title)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(status_label)

	var controls := VBoxContainer.new()
	controls.custom_minimum_size = Vector2(190,0)
	row.add_child(controls)
	dice_label = Label.new()
	dice_label.add_theme_font_size_override("font_size",22)
	dice_label.add_theme_color_override("font_color",Color("#f0d79b"))
	controls.add_child(dice_label)
	roll_button = Button.new()
	roll_button.text = "TIRAR LOS DADOS"
	roll_button.custom_minimum_size.y = 42
	roll_button.pressed.connect(_on_roll)
	controls.add_child(roll_button)
	var pass_button := Button.new()
	pass_button.text = "Pasar turno"
	pass_button.pressed.connect(_on_pass)
	controls.add_child(pass_button)
	police_toggle = CheckButton.new()
	police_toggle.text = "Policías corruptos"
	police_toggle.toggled.connect(_on_police_toggled)
	controls.add_child(police_toggle)

	var moves_panel := VBoxContainer.new()
	moves_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(moves_panel)
	var moves_title := Label.new()
	moves_title.text = "JUGADAS LEGALES · prioridad SACAR → PEGAR → MOVER"
	moves_title.add_theme_color_override("font_color",Color("#d7b46c"))
	moves_panel.add_child(moves_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420,112)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moves_panel.add_child(scroll)
	moves_box = HBoxContainer.new()
	moves_box.add_theme_constant_override("separation",7)
	scroll.add_child(moves_box)

	var history_panel := VBoxContainer.new()
	history_panel.custom_minimum_size = Vector2(250,0)
	row.add_child(history_panel)
	var history_title := Label.new()
	history_title.text = "HISTORIAL"
	history_title.add_theme_color_override("font_color",Color("#d7b46c"))
	history_panel.add_child(history_title)
	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_label.add_theme_font_size_override("font_size",12)
	history_panel.add_child(history_label)
	var hint := Label.new()
	hint.text = "Cámara: arrastra para girar · rueda para acercar"
	hint.add_theme_font_size_override("font_size",11)
	hint.add_theme_color_override("font_color",Color("#a9aaa3"))
	history_panel.add_child(hint)

func _on_roll() -> void:
	game.roll_dice()
	if game.dice[0] > 0:
		_log("%s tira %d + %d" % [game.players[game.current_player_idx].name,game.dice[0],game.dice[1]])
	_refresh()

func _move_label(move: Dictionary) -> String:
	var names := {
		"ESCAPE_SUM6":"Salir a X · suma 6",
		"ESCAPE_6_3":"Salir a casilla 3 · 6+3",
		"ESCAPE_DOUBLE6_PAIR":"Salir en torre · 6+6",
		"ESCAPE_DOUBLE6_ADV6":"Salir a casilla 6 · 6+6",
		"ESCAPE_SINGLE":"Salida especial",
		"ENTER_ALT_LANE":"Entrar a ruta segura",
		"ADVANCE_TOWER":"Mover torre",
		"CAPTURE_BONUS_10":"Bonus de captura +10",
		"POLICE_ARREST":"Policía · arresto"
	}
	var label: String = names.get(str(move.kind),"Avanzar %d" % int(move.steps))
	label += " · " + str(move.token_id)
	if not str(move.partner_token_id).is_empty():
		label += " + torre"
	if not move.will_capture_token_ids.is_empty():
		label += " · CAPTURA"
	if not move.to_coord_yx.is_empty():
		label += " · (%d,%d)" % [int(move.to_coord_yx[0]),int(move.to_coord_yx[1])]
	return label

func _on_move(move: Dictionary) -> void:
	var who: String = game.players[game.current_player_idx].name
	var description := _move_label(move)
	game.apply_move(move)
	_log("%s: %s" % [who,description])
	if game.winner_index >= 0:
		_log("¡%s ganó la partida!" % game.players[game.winner_index].name)
	_refresh()

func _on_pass() -> void:
	game.pass_turn()
	_log("Turno pasado")
	_refresh()

func _on_police_toggled(enabled: bool) -> void:
	game.set_corrupt_police_enabled(enabled)
	_refresh()

func _log(line: String) -> void:
	history.push_front(line)
	if history.size() > 5:
		history.pop_back()

func _refresh() -> void:
	var player: Dictionary = game.players[game.current_player_idx]
	status_label.text = "Turno: %s  ·  Ronda %d\nEn celda: %d  ·  En meta: %d/4\nFase: %s" % [player.name,game.turn_number,_jail_count(game.current_player_idx),_free_count(game.current_player_idx),game.phase]
	dice_label.text = "Dados: %s + %s%s" % [str(game.dice[0]) if game.dice[0] > 0 else "—",str(game.dice[1]) if game.dice[1] > 0 else "—","\nBonus pendiente: +10" if not game.pending_bonus_steps.is_empty() else ""]
	roll_button.disabled = not game.can_roll() or game.winner_index >= 0
	if police_toggle.button_pressed != game.corrupt_police_enabled:
		police_toggle.set_pressed_no_signal(game.corrupt_police_enabled)
	for child in moves_box.get_children():
		child.queue_free()
	var legal := game.legal_moves()
	for move in legal:
		var button := Button.new()
		button.text = _move_label(move)
		button.custom_minimum_size = Vector2(195,88)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_move.bind(move))
		moves_box.add_child(button)
	history_label.text = "\n".join(history)
	if game.winner_index >= 0:
		status_label.text = "¡%s GANÓ LA PARTIDA!" % game.players[game.winner_index].name
	board.update_pieces(game,legal)
	board.update_dice(game.dice[0],game.dice[1])

func _jail_count(player_index: int) -> int:
	var count := 0
	for token in game.players[player_index].tokens:
		if not token.is_police and token.location == "CELDA":
			count += 1
	return count

func _free_count(player_index: int) -> int:
	var count := 0
	for token in game.players[player_index].tokens:
		if not token.is_police and token.location == "META":
			count += 1
	return count
