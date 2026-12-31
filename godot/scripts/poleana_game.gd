extends RefCounted
class_name PoleanaGame

const CIRCUIT_SIZE := 60
const LAST_CIRCUIT_PROGRESS := 54
const HOME_START := 55
const FINISH_PROGRESS := 69
const CAPTURE_BONUS := 10
const START_OFFSETS := [0, 15, 30, 45]
const SAFE_CELLS := [0, 3, 9, 15, 18, 24, 30, 33, 39, 45, 48, 54]

var players: Array[Dictionary] = []
var current_player := 0
var die1 := 0
var die2 := 0
var remaining_dice: Array[int] = []
var pending_bonus := 0
var last_roll_was_double := false
var consecutive_doubles := 0
var winner_index := -1
var rng := RandomNumberGenerator.new()

func _init(player_count: int = 4) -> void:
	rng.randomize()
	var names := ["Rojo", "Azul", "Verde", "Amarillo"]
	for p in range(clampi(player_count, 2, 4)):
		var pieces: Array[Dictionary] = []
		for id in range(4):
			pieces.append({"id": id, "progress": -1})
		players.append({"name": names[p], "color_index": p, "pieces": pieces})

func can_roll() -> bool:
	return winner_index < 0 and remaining_dice.is_empty() and pending_bonus == 0

func circuit_index_for(player_index: int, progress: int) -> int:
	return posmod(START_OFFSETS[player_index] + progress, CIRCUIT_SIZE)

func is_safe_progress(player_index: int, progress: int) -> bool:
	return progress >= 0 and progress <= LAST_CIRCUIT_PROGRESS and circuit_index_for(player_index, progress) in SAFE_CELLS

func pieces_at(player_index: int, progress: int) -> Array[int]:
	var result: Array[int] = []
	for piece in players[player_index].pieces:
		if piece.progress == progress:
			result.append(piece.id)
	return result

func _rivals_at(circuit_index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for p in range(players.size()):
		if p == current_player:
			continue
		for piece in players[p].pieces:
			if piece.progress >= 0 and piece.progress <= LAST_CIRCUIT_PROGRESS and circuit_index_for(p, piece.progress) == circuit_index:
				result.append({"player": p, "piece": piece.id})
	return result

func _rival_tower(circuit_index: int) -> bool:
	var counts := {}
	for rival in _rivals_at(circuit_index):
		var p: int = rival.player
		counts[p] = counts.get(p, 0) + 1
	for value in counts.values():
		if value >= 2:
			return true
	return false

func _path_blocked(from_progress: int, steps: int, player_index: int) -> bool:
	for step in range(1, steps):
		var progress := from_progress + step
		if progress >= 0 and progress <= LAST_CIRCUIT_PROGRESS and _rival_tower(circuit_index_for(player_index, progress)):
			return true
	return false

func _capture_at(player_index: int, target: int) -> Dictionary:
	if target < 0 or target > LAST_CIRCUIT_PROGRESS or is_safe_progress(player_index, target):
		return {}
	var rivals := _rivals_at(circuit_index_for(player_index, target))
	if rivals.size() == 1:
		return rivals[0]
	return {}

func _destination_ok(player_index: int, target: int) -> bool:
	if target > FINISH_PROGRESS or target < 0:
		return false
	if target == FINISH_PROGRESS:
		return true
	if pieces_at(player_index, target).size() >= 2:
		return false
	if target <= LAST_CIRCUIT_PROGRESS and _rival_tower(circuit_index_for(player_index, target)):
		return false
	return true

func _make_move(ids: Array[int], kind: String, steps: int, target: int, captured: Dictionary = {}, consumes_both := false) -> Dictionary:
	return {"piece_ids": ids, "kind": kind, "steps": steps, "target": target, "capture": captured, "consumes_both": consumes_both}

func _normal_moves(dice: Array[int], kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen := {}
	var player: int = current_player
	for piece in players[player].pieces:
		var from: int = piece.progress
		if from < 0 or from == FINISH_PROGRESS:
			continue
		var group := pieces_at(player, from)
		var candidates: Array = [group]
		if group.size() == 2 and kind != "bonus":
			candidates.append([piece.id])
		for candidate_value in candidates:
			var ids: Array[int] = []
			for id in candidate_value:
				ids.append(id)
			ids.sort()
			var key := str(ids)
			if seen.has(key):
				continue
			seen[key] = true
			var steps_set := {}
			for die in dice:
				steps_set[die] = true
			if kind == "move" and dice.size() == 2:
				steps_set[dice[0] + dice[1]] = true
			for step_value in steps_set.keys():
				var steps: int = int(step_value)
				var target := from + steps
				if target > FINISH_PROGRESS or _path_blocked(from, steps, player) or not _destination_ok(player, target):
					continue
				if ids.size() == 2 and target < FINISH_PROGRESS and not pieces_at(player, target).is_empty():
					continue
				var captured := _capture_at(player, target)
				var consumes := not captured.is_empty() and kind == "move" and dice.size() == 2 and steps == dice[0] + dice[1]
				result.append(_make_move(ids, kind, steps, target, captured, consumes))
	return result

func legal_moves() -> Array[Dictionary]:
	if winner_index >= 0:
		return []
	if pending_bonus > 0:
		var bonus := _normal_moves([pending_bonus], "bonus")
		if not bonus.is_empty():
			return bonus
		pending_bonus = 0
	var jailed: Array[int] = []
	for piece in players[current_player].pieces:
		if piece.progress == -1:
			jailed.append(piece.id)
	if not jailed.is_empty():
		if remaining_dice.size() != 2:
			return []
		var a := remaining_dice[0]
		var b := remaining_dice[1]
		var exits: Array[Dictionary] = []
		if a + b == 6 and _destination_ok(current_player, 0):
			exits.append(_make_move([jailed[0]], "exit_start", 0, 0))
		if ((a == 6 and b == 3) or (a == 3 and b == 6)) and _destination_ok(current_player, 3):
			exits.append(_make_move([jailed[0]], "exit_three", 0, 3))
		if a == 6 and b == 6:
			if _destination_ok(current_player, 6):
				var captured := _capture_at(current_player, 6)
				exits.append(_make_move([jailed[0]], "exit_six", 0, 6, captured, not captured.is_empty()))
			if jailed.size() >= 2 and pieces_at(current_player, 0).is_empty():
				exits.append(_make_move([jailed[0], jailed[1]], "exit_tower", 0, 0))
		return exits
	if remaining_dice.is_empty():
		return []
	var moves := _normal_moves(remaining_dice, "move")
	var captures: Array[Dictionary] = []
	var normals: Array[Dictionary] = []
	for move in moves:
		if not move.capture.is_empty():
			captures.append(move)
		else:
			normals.append(move)
	if not captures.is_empty():
		return captures
	return normals

func roll_dice(a := 0, b := 0) -> void:
	if not can_roll():
		return
	die1 = a if a >= 1 and a <= 6 else rng.randi_range(1, 6)
	die2 = b if b >= 1 and b <= 6 else rng.randi_range(1, 6)
	remaining_dice = [die1, die2]
	last_roll_was_double = die1 == die2
	consecutive_doubles = consecutive_doubles + 1 if last_roll_was_double else 0
	if consecutive_doubles >= 3:
		var furthest_id := -1
		var furthest_progress := -1
		for piece in players[current_player].pieces:
			if piece.progress >= 0 and piece.progress < FINISH_PROGRESS and piece.progress > furthest_progress:
				furthest_progress = piece.progress
				furthest_id = piece.id
		if furthest_id >= 0:
			players[current_player].pieces[furthest_id].progress = -1
		remaining_dice.clear()
		pending_bonus = 0
		consecutive_doubles = 0
		last_roll_was_double = false
		_end_turn()

func apply_move(chosen: Dictionary) -> void:
	var valid := false
	for move in legal_moves():
		if move.kind == chosen.kind and move.steps == chosen.steps and move.target == chosen.target and move.piece_ids == chosen.piece_ids:
			chosen = move
			valid = true
			break
	if not valid:
		return
	for id in chosen.piece_ids:
		players[current_player].pieces[id].progress = chosen.target
	if not chosen.capture.is_empty():
		var rival: Dictionary = chosen.capture
		players[rival.player].pieces[rival.piece].progress = -1
		if chosen.consumes_both:
			pending_bonus = CAPTURE_BONUS
	match chosen.kind:
		"bonus":
			pending_bonus = 0
		"exit_start", "exit_three", "exit_six", "exit_tower":
			remaining_dice.clear()
		"move":
			if remaining_dice.size() == 2 and chosen.steps == remaining_dice[0] + remaining_dice[1]:
				remaining_dice.clear()
			else:
				var index := remaining_dice.find(chosen.steps)
				if index >= 0:
					remaining_dice.remove_at(index)
	var won := true
	for piece in players[current_player].pieces:
		if piece.progress != FINISH_PROGRESS:
			won = false
	if won:
		winner_index = current_player
		remaining_dice.clear()
		pending_bonus = 0
		return
	if pending_bonus > 0 and legal_moves().is_empty():
		pending_bonus = 0
	if remaining_dice.is_empty() and pending_bonus == 0:
		_end_turn()
	elif pending_bonus == 0 and legal_moves().is_empty():
		remaining_dice.clear()
		_end_turn()

func pass_turn() -> void:
	if winner_index >= 0:
		return
	remaining_dice.clear()
	pending_bonus = 0
	_end_turn()

func _end_turn() -> void:
	die1 = 0
	die2 = 0
	remaining_dice.clear()
	if last_roll_was_double:
		last_roll_was_double = false
		return
	current_player = (current_player + 1) % players.size()

func choose_cpu_move() -> Dictionary:
	var moves := legal_moves()
	if moves.is_empty():
		return {}
	var best: Dictionary = moves[0]
	var best_score := -999999
	for move in moves:
		var score := 0
		if not move.capture.is_empty():
			score += 100
		match move.kind:
			"exit_tower": score += 80
			"exit_three": score += 70
			"exit_start": score += 60
			"exit_six": score += 50
			"bonus": score += 40
		if move.target == FINISH_PROGRESS:
			score += 90
		score += move.target
		if move.target >= 0 and move.target <= LAST_CIRCUIT_PROGRESS and is_safe_progress(current_player, move.target):
			score += 30
		if move.target >= 0 and move.target < FINISH_PROGRESS and pieces_at(current_player, move.target).size() == 1:
			score += 25
		if score > best_score:
			best_score = score
			best = move
	return best
