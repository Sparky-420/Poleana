extends Node3D

const GameScript = preload("res://scripts/poleana_game.gd")
const BoardScript = preload("res://scripts/board_3d.gd")
var game: PoleanaGame
var board: PoleanaBoard3D
var hud: CanvasLayer
var status_label: Label
var dice_label: Label
var moves_box: VBoxContainer
var history_label: Label
var roll_button: Button
var history: Array[String] = []

func _ready() -> void:
	game = GameScript.new(4)
	board = BoardScript.new()
	add_child(board)
	_build_hud()
	_refresh()

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(18,18)
	panel.size = Vector2(365,760)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055,0.065,0.065,0.94)
	style.border_color = Color("#b58a48")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel",style)
	hud.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	var title := Label.new()
	title.text = "POLEANA · LECUMBERRI"
	title.add_theme_font_size_override("font_size",22)
	title.add_theme_color_override("font_color",Color("#e3bd70"))
	column.add_child(title)
	status_label = Label.new()
	column.add_child(status_label)
	dice_label = Label.new()
	dice_label.add_theme_font_size_override("font_size",25)
	dice_label.add_theme_color_override("font_color",Color("#f0d79b"))
	column.add_child(dice_label)
	roll_button = Button.new()
	roll_button.text = "TIRAR LOS DADOS"
	roll_button.custom_minimum_size.y = 48
	roll_button.pressed.connect(_on_roll)
	column.add_child(roll_button)
	var pass_button := Button.new()
	pass_button.text = "Pasar turno"
	pass_button.pressed.connect(_on_pass)
	column.add_child(pass_button)
	var moves_title := Label.new()
	moves_title.text = "JUGADAS LEGALES"
	moves_title.add_theme_color_override("font_color",Color("#d7b46c"))
	column.add_child(moves_title)
	moves_box = VBoxContainer.new()
	moves_box.add_theme_constant_override("separation",5)
	column.add_child(moves_box)
	column.add_child(HSeparator.new())
	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(history_label)
	var hint := Label.new()
	hint.text = "Cámara: arrastra para girar · rueda para acercar"
	hint.add_theme_font_size_override("font_size",12)
	hint.add_theme_color_override("font_color",Color("#a9aaa3"))
	column.add_child(hint)

func _on_roll() -> void:
	game.roll_dice()
	_log("%s tira %d + %d" % [game.players[game.current_player].name,game.die1,game.die2])
	if game.remaining_dice.is_empty():
		_log("Tres dobles consecutivos: una ficha vuelve a prisión.")
	_refresh()

func _move_label(move: Dictionary) -> String:
	var names := {"exit_start":"Salir a casilla 0","exit_three":"Salir a casilla 3","exit_six":"Salir a casilla 6","exit_tower":"Salir con torre a casilla 0","bonus":"Bonus +10"}
	var label: String = names.get(move.kind,"Mover %d" % move.steps)
	label += " · ficha " + str(move.piece_ids)
	if not move.capture.is_empty():
		label += " · CAPTURA"
	return label

func _on_move(move: Dictionary) -> void:
	var who: String = game.players[game.current_player].name
	game.apply_move(move)
	_log("%s: %s" % [who,_move_label(move)])
	_refresh()
	if game.winner_index >= 0:
		_log("¡%s ganó la partida!" % game.players[game.winner_index].name)
		_refresh()

func _on_pass() -> void:
	game.pass_turn()
	_log("Turno pasado")
	_refresh()

func _log(line: String) -> void:
	history.push_front(line)
	if history.size() > 6:
		history.pop_back()

func _refresh() -> void:
	var player: Dictionary = game.players[game.current_player]
	status_label.text = "Turno: %s\nEn prisión: %d · en meta: %d/4" % [player.name,_jail_count(game.current_player),_free_count(game.current_player)]
	dice_label.text = "Dados: %s + %s%s" % [str(game.die1) if game.die1 > 0 else "—",str(game.die2) if game.die2 > 0 else "—","\nBonus pendiente: +10" if game.pending_bonus > 0 else ""]
	roll_button.disabled = not game.can_roll() or game.winner_index >= 0
	for child in moves_box.get_children():
		child.queue_free()
	var legal := game.legal_moves()
	for move in legal:
		var button := Button.new()
		button.text = _move_label(move)
		button.custom_minimum_size.y = 40
		button.pressed.connect(_on_move.bind(move))
		moves_box.add_child(button)
	history_label.text = "HISTORIAL\n" + "\n".join(history)
	if game.winner_index >= 0:
		status_label.text = "¡%s GANÓ LA PARTIDA!" % game.players[game.winner_index].name
	board.update_pieces(game,legal)
	board.update_dice(game.die1,game.die2)

func _jail_count(player: int) -> int:
	var count := 0
	for piece in game.players[player].pieces:
		if piece.progress == -1: count += 1
	return count

func _free_count(player: int) -> int:
	var count := 0
	for piece in game.players[player].pieces:
		if piece.progress == 69: count += 1
	return count
