extends SceneTree

const Game = preload("res://scripts/poleana_game.gd")

func _initialize() -> void:
	var game = Game.new(2)
	assert(game.players.size() == 2)
	assert(game.players[0].pieces.size() == 4)
	assert(game.can_roll())
	game.roll_dice(3,3)
	var moves = game.legal_moves()
	assert(moves.size() == 1)
	assert(moves[0].kind == "exit_start")
	game.apply_move(moves[0])
	assert(game.players[0].pieces[0].progress == 0)
	assert(game.current_player == 0) # doble: conserva el turno
	assert(game.can_roll())
	game.roll_dice(2,4)
	moves = game.legal_moves()
	assert(moves.size() == 1)\n\tassert(moves[0].kind == "exit_start") # suma 6: salida obligatoria
	print("Poleana rules smoke tests: OK")
	quit(0)
