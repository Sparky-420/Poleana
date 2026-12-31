extends SceneTree

const Game = preload("res://scripts/poleana_game.gd")
const Geometry = preload("res://scripts/poleana_geometry.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_test_canonical_board_geometry()
	_test_fixed_turn_order_and_release_sum6()
	_test_release_63_and_double6_tower()
	_test_alt_safe_lane_uses_yx()
	_test_capture_bonus_and_three_doubles()
	_test_corrupt_police_arrest()
	_test_cpu_and_live_police_toggle()
	if not failures.is_empty():
		for failure in failures:
			push_error("TEST FAILED: " + failure)
		quit(1)
		return
	print("Poleana AI-Studio rules integration tests: OK")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_canonical_board_geometry() -> void:
	_check(Geometry.TRACK_COORDS.size() == 60,"canonical perimeter has 60 cells")
	_check(Geometry.TRACK_COORDS[6] == [6,0],"Blue X is row 7, column 1")
	_check(Geometry.TRACK_COORDS[21] == [15,6],"Red X is row 16, column 7")
	_check(Geometry.TRACK_COORDS[36] == [9,15],"Yellow X is row 10, column 16")
	_check(Geometry.TRACK_COORDS[51] == [0,9],"Green X is row 1, column 10")
	_check(Geometry.SAFE_ZONES[0][1] == [5.5,2],"Blue safe-zone fractional cell is preserved")
	_check(Geometry.SAFE_ZONES[1][1] == [2,9.5],"Green safe-zone fractional cell is preserved")
	_check(Geometry.SAFE_ZONES[2][1] == [9.5,13],"Yellow safe-zone fractional cell is preserved")
	_check(Geometry.SAFE_ZONES[3][1] == [13,5.5],"Red safe-zone fractional cell is preserved")
	_check(Geometry.ESCAPE_ZIGZAGS[0][6] == [3,3],"Blue escape zigzag remains distinct")
	_check(Geometry.ESCAPE_ZIGZAGS[1][6] == [3,12],"Green escape zigzag remains distinct")
	_check(Geometry.ESCAPE_ZIGZAGS[2][6] == [12,12],"Yellow escape zigzag remains distinct")
	_check(Geometry.ESCAPE_ZIGZAGS[3][6] == [12,3],"Red escape zigzag remains distinct")
	_check(Geometry.build_yard().size() == 76,"canonical courtyard contains exactly 76 cells")

func _test_fixed_turn_order_and_release_sum6() -> void:
	var game = Game.new(4,false)
	_check(game.players.size() == 4,"four-player setup")
	_check(game.players[0].color == "blue" and game.players[1].color == "red" and game.players[2].color == "yellow" and game.players[3].color == "green","fixed player order Azul-Rojo-Amarillo-Verde")
	_check(game.current_player_idx == 0,"Blue opens")
	game.roll_dice(2,4)
	var moves: Array[Dictionary] = game.legal_moves()
	_check(not moves.is_empty(),"sum 6 creates a release move")
	if moves.is_empty():
		return
	_check(moves[0].kind == "ESCAPE_SUM6","sum 6 uses the explicit release rule")
	_check(moves[0].to_coord_yx == [6,0], "Blue X coordinate is (Y=6,X=0)")
	game.apply_move(moves[0])
	_check(game.players[0].tokens[0].location == "TRACK","released inmate enters the circuit")
	_check(game.players[0].tokens[0].track_index == 6,"released inmate enters Blue X track index")
	_check(game.current_player_idx == 1,"turn advances from Blue to Red")

func _test_release_63_and_double6_tower() -> void:
	var game = Game.new(4,false)
	game.roll_dice(6,3)
	var moves: Array[Dictionary] = game.legal_moves()
	_check(not moves.is_empty(),"6+3 creates a release move")
	if not moves.is_empty():
		_check(moves[0].kind == "ESCAPE_6_3","6+3 uses its explicit release rule")
		_check(moves[0].to_coord_yx == [9,0],"Blue colored 3 is (Y=9,X=0)")
		game.apply_move(moves[0])
		_check(game.players[0].tokens[0].steps_walked == 3,"6+3 releases at progress 3")
	var tower_game = Game.new(4,false)
	tower_game.roll_dice(6,6)
	var tower_moves: Array[Dictionary] = tower_game.legal_moves()
	var found_pair := false
	var found_single_six := false
	var pair_move: Dictionary = {}
	for move in tower_moves:
		if move.kind == "ESCAPE_DOUBLE6_PAIR":
			found_pair = true
			pair_move = move
			_check(move.to_coord_yx == [6,0],"double 6 pair starts on Blue X")
		if move.kind == "ESCAPE_DOUBLE6_ADV6":
			found_single_six = true
			_check(move.to_coord_yx == [12,0],"double 6 single inmate goes to Blue 6")
	_check(found_pair and found_single_six,"double 6 exposes pair and single-6 release choices")
	if not pair_move.is_empty():
		tower_game.apply_move(pair_move)
		_check(tower_game.players[0].tokens[0].track_index == 6 and tower_game.players[0].tokens[1].track_index == 6,"double 6 releases a two-inmate tower")
		_check(tower_game.current_player_idx == 0,"double keeps the turn")

func _test_alt_safe_lane_uses_yx() -> void:
	var game = Game.new(2,false)
	var token: Dictionary = game.players[0].tokens[0]
	token.location = "TRACK"
	token.steps_walked = 13
	token.track_index = 19
	token.logical_coord_yx = [15,4]
	game.roll_dice(1,2)
	var found_first_slot := false
	for move in game.legal_moves():
		if move.kind == "ENTER_ALT_LANE" and move.to_alt_lane.side == "bottom" and int(move.to_alt_lane.slot) == 0:
			found_first_slot = true
			_check(move.to_coord_yx == [14,5],"bottom safe-lane first cell is (Y=14,X=5)")
	_check(found_first_slot,"passing bottom-side 14 offers safe-lane slot 1")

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
	_check(not capture_move.is_empty(),"landing on an unprotected rival creates a capture")
	if not capture_move.is_empty():
		game.apply_move(capture_move)
		_check(victim.location == "CELDA","captured inmate returns to cell")
		_check(game.pending_bonus_steps == [10],"ordinary capture grants immediate +10 bonus")
	var doubles = Game.new(4,false)
	doubles.roll_dice(1,1)
	_check(doubles.current_player_idx == 0 and doubles.phase == "ESPERANDO_TIRADA","first double grants same-player reroll")
	doubles.roll_dice(2,2)
	_check(doubles.current_player_idx == 0,"second double still retains turn")
	doubles.roll_dice(3,3)
	_check(doubles.current_player_idx == 1,"third consecutive double applies penalty and advances to Red")
	_check(doubles.consecutive_doubles == 0,"triple-double counter resets")

func _test_corrupt_police_arrest() -> void:
	var game = Game.new(2,true)
	var blue: Dictionary = game.players[0]
	var red: Dictionary = game.players[1]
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
	victim.track_index = 11
	game.roll_dice(2,4)
	var arrest: Dictionary = {}
	for move in game.legal_moves():
		if move.kind == "POLICE_ARREST":
			arrest = move
			break
	_check(not arrest.is_empty(),"police may use one die to arrest an exposed rival inmate")
	if not arrest.is_empty():
		_check(arrest.to_coord_yx == [11,0],"police arrest target uses (Y=11,X=0)")
		game.apply_move(arrest)
		_check(victim.location == "CELDA","arrested inmate returns to cell")
		_check(police.track_index == 9,"police returns to its own colored 3")

func _test_cpu_and_live_police_toggle() -> void:
	var game = Game.new(2,false)
	game.roll_dice(6,3)
	var ai_move: Dictionary = game.choose_cpu_move("despiadado")
	_check(not ai_move.is_empty(),"CPU returns a move from the same legal move set")
	var police_game = Game.new(2,false)
	police_game.set_corrupt_police_enabled(true)
	_check(police_game.players[0].tokens.size() == 5 and police_game.players[1].tokens.size() == 5,"enabling corrupt police adds one police token per team")
	police_game.set_corrupt_police_enabled(false)
	_check(police_game.players[0].tokens.size() == 4 and police_game.players[1].tokens.size() == 4,"disabling corrupt police removes all police tokens")
