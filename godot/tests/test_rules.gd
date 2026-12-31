extends SceneTree

const Game = preload("res://scripts/poleana_game.gd")

func _initialize() -> void:
	_test_fixed_turn_order_and_release_sum6()
	_test_release_63_and_double6_tower()
	_test_alt_safe_lane_uses_yx()
	_test_capture_bonus_and_three_doubles()
	_test_corrupt_police_arrest()
	print("Poleana AI-Studio rules integration tests: OK")
	quit(0)

func _test_fixed_turn_order_and_release_sum6() -> void:
	var game = Game.new(4,false)
	assert(game.players.size() == 4)
	assert(game.players[0].color == "blue")
	assert(game.players[1].color == "red")
	assert(game.players[2].color == "yellow")
	assert(game.players[3].color == "green")
	assert(game.current_player_idx == 0)
	game.roll_dice(2,4)
	var moves: Array[Dictionary] = game.legal_moves()
	assert(not moves.is_empty())
	assert(moves[0].kind == "ESCAPE_SUM6")
	assert(moves[0].to_coord_yx == [6,0]) # (Y,X): Azul X
	game.apply_move(moves[0])
	assert(game.players[0].tokens[0].location == "TRACK")
	assert(game.players[0].tokens[0].track_index == 6)
	assert(game.current_player_idx == 1) # Azul -> Rojo

func _test_release_63_and_double6_tower() -> void:
	var game = Game.new(4,false)
	game.roll_dice(6,3)
	var moves: Array[Dictionary] = game.legal_moves()
	assert(not moves.is_empty())
	assert(moves[0].kind == "ESCAPE_6_3")
	assert(moves[0].to_coord_yx == [9,0]) # Azul casilla 3 (Y=9,X=0)
	game.apply_move(moves[0])
	assert(game.players[0].tokens[0].steps_walked == 3)

	var tower_game = Game.new(4,false)
	tower_game.roll_dice(6,6)
	var tower_moves: Array[Dictionary] = tower_game.legal_moves()
	var found_pair := false
	var found_single_six := false
	for move in tower_moves:
		if move.kind == "ESCAPE_DOUBLE6_PAIR":
			found_pair = true
			assert(move.to_coord_yx == [6,0])
		if move.kind == "ESCAPE_DOUBLE6_ADV6":
			found_single_six = true
			assert(move.to_coord_yx == [12,0])
	assert(found_pair and found_single_six)
	var pair_move: Dictionary = tower_moves.filter(func(m): return m.kind == "ESCAPE_DOUBLE6_PAIR")[0]
	tower_game.apply_move(pair_move)
	assert(tower_game.players[0].tokens[0].track_index == 6)
	assert(tower_game.players[0].tokens[1].track_index == 6)
	assert(tower_game.current_player_idx == 0) # doble: conserva turno

func _test_alt_safe_lane_uses_yx() -> void:
	var game = Game.new(2,false)
	var token: Dictionary = game.players[0].tokens[0]
	token.location = "TRACK"
	token.steps_walked = 13
	token.track_index = 19 # Azul: X(6) + 13
	token.logical_coord_yx = [15,4]
	game.roll_dice(1,2)
	var found := false
	for move in game.legal_moves():
		if move.kind == "ENTER_ALT_LANE" and move.to_alt_lane.side == "bottom":
			found = true
			assert(move.to_alt_lane.slot == 0)
			assert(move.to_coord_yx == [14,5]) # first safe-bridge cell, (Y,X)
	assert(found)

func _test_capture_bonus_and_three_doubles() -> void:
	var game = Game.new(4,false)
	var blue: Dictionary = game.players[0]
	var red: Dictionary = game.players[1]
	var attacker: Dictionary = blue.tokens[0]
	attacker.location = "TRACK"
	attacker.steps_walked = 0
	attacker.track_index = 6
	var victim: Dictionary = red.tokens[0]
	victim.location = "TRACK"
	victim.steps_walked = 46
	victim.track_index = 7
	game.roll_dice(1,2)
	var capture_move: Dictionary = {}
	for move in game.legal_moves():
		if move.will_capture_token_ids.has(victim.id):
			capture_move = move
			break
	assert(not capture_move.is_empty())
	game.apply_move(capture_move)
	assert(victim.location == "CELDA")
	assert(game.pending_bonus_steps == [10])

	var doubles = Game.new(4,false)
	doubles.roll_dice(1,1)
	assert(doubles.current_player_idx == 0)
	assert(doubles.phase == "ESPERANDO_TIRADA")
	doubles.roll_dice(2,2)
	assert(doubles.current_player_idx == 0)
	doubles.roll_dice(3,3)
	assert(doubles.current_player_idx == 1) # tercer doble: penalización y turno Rojo
	assert(doubles.consecutive_doubles == 0)

func _test_corrupt_police_arrest() -> void:
	var game = Game.new(2,true)
	var blue: Dictionary = game.players[0]
	var red: Dictionary = game.players[1]
	# Leave one Blue inmate on circuit; police starts at Blue's colored 3, track index 9.
	for i in range(4):
		blue.tokens[i].location = "META"
		blue.tokens[i].steps_walked = 62
		blue.tokens[i].track_index = -1
	blue.tokens[0].location = "TRACK"
	blue.tokens[0].steps_walked = 0
	blue.tokens[0].track_index = 6
	var police: Dictionary = blue.tokens[4]
	var victim: Dictionary = red.tokens[0]
	victim.location = "TRACK"
	victim.steps_walked = 50
	victim.track_index = 11 # Blue police: 9 + die 2 -> 11
	game.roll_dice(2,4)
	var arrest: Dictionary = {}
	for move in game.legal_moves():
		if move.kind == "POLICE_ARREST":
			arrest = move
			break
	assert(not arrest.is_empty())
	assert(arrest.to_coord_yx == [11,15] or arrest.to_coord_yx == [11,0] or arrest.to_coord_yx == [11,15])
	game.apply_move(arrest)
	assert(victim.location == "CELDA")
	assert(police.track_index == 9) # arresting officer returns to its own colored 3
