extends RefCounted
class_name PoleanaGame

# Port Godot 4 del motor canónico src/game/rulesEngine.ts de AI-Studio-.
# Convención de coordenadas invariable: (Y, X). Progreso 0..54, casa 55..61, META 62.
const CIRCUIT_SIZE := 60
const MAX_TRACK_STEPS := 54
const META_STEP := 62
const CAPTURE_BONUS := 10
const POLICE_HOME_STEPS := 3
const COLORS := ["blue", "green", "yellow", "red"] # seat geometry index
const TURN_ORDER := ["blue", "red", "yellow", "green"]
const SEAT_ASSIGNMENTS := {2: [0, 2], 3: [0, 3, 2], 4: [0, 3, 2, 1]}
const TRACK_COORDS := [
	[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0],[10,0],[11,0],[12,0],[13,0],[14,0],
	[15,0],[15,1],[15,2],[15,3],[15,4],[15,5],[15,6],[15,7],[15,8],[15,9],[15,10],[15,11],[15,12],[15,13],[15,14],
	[15,15],[14,15],[13,15],[12,15],[11,15],[10,15],[9,15],[8,15],[7,15],[6,15],[5,15],[4,15],[3,15],[2,15],[1,15],
	[0,15],[0,14],[0,13],[0,12],[0,11],[0,10],[0,9],[0,8],[0,7],[0,6],[0,5],[0,4],[0,3],[0,2],[0,1]
]
const SAFE_TRACK := [0, 6, 9, 15, 21, 24, 30, 36, 39, 45, 51, 54]
const BASE_COORDS := [
	[[1,1],[1,2],[2,1],[2,2],[2,3],[3,2],[3,3]], # Azul
	[[1,14],[2,14],[1,13],[2,13],[3,13],[2,12],[3,12]], # Verde
	[[14,14],[14,13],[13,14],[13,13],[13,12],[12,13],[12,12]], # Amarillo
	[[14,1],[13,1],[14,2],[13,2],[12,2],[13,3],[12,3]] # Rojo
]
const LANE_DATA := {
	"left": {"bif": 5, "conv": 10, "coords": [[5,1],[6,2],[7,2],[8,2],[9,2],[10,2],[10,1]]},
	"bottom": {"bif": 20, "conv": 25, "coords": [[14,5],[13,6],[13,7],[13,8],[13,9],[13,10],[14,10]]},
	"right": {"bif": 35, "conv": 40, "coords": [[10,14],[9,13],[8,13],[7,13],[6,13],[5,13],[5,14]]},
	"top": {"bif": 50, "conv": 55, "coords": [[1,10],[2,9],[2,8],[2,7],[2,6],[2,5],[1,5]]}
}
const BIF_SIDE := {5:"left", 20:"bottom", 35:"right", 50:"top"}
const CASA_COORDS := [
	[[1,1],[1,2],[2,1],[2,2],[2,3],[3,2],[3,3]],
	[[1,14],[2,14],[1,13],[2,13],[3,13],[2,12],[3,12]],
	[[14,14],[14,13],[13,14],[13,13],[13,12],[12,13],[12,12]],
	[[14,1],[13,1],[14,2],[13,2],[12,2],[13,3],[12,3]]
]
const START_INDEX := [6, 51, 36, 21] # Azul, Verde, Amarillo, Rojo por seatIndex
const COLORED3_INDEX := [9, 54, 39, 24]
const PLAYER_NAMES := ["Azul", "Verde", "Amarillo", "Rojo"]

var players: Array[Dictionary] = []
var current_player_idx := 0
var turn_number := 1
var dice: Array[int] = [0, 0]
var remaining_dice: Array[int] = []
var pending_bonus_steps: Array[int] = []
var consecutive_doubles := 0
var pending_bonus_roll := false
var winner_index := -1
var phase := "ESPERANDO_TIRADA"
var corrupt_police_enabled := false
var legal_cache: Array[Dictionary] = []
var logs: Array[String] = []
var rng := RandomNumberGenerator.new()

static func _make_track_coords() -> Array:
	var result: Array = []
	for y in range(15):
		result.append([y, 0])
	for x in range(15):
		result.append([15, x])
	for y in range(15, 0, -1):
		result.append([y, 15])
	for x in range(15, 0, -1):
		result.append([0, x])
	return result

func _init(player_count: int = 4, police_enabled: bool = false) -> void:
	rng.randomize()
	var count := clampi(player_count, 2, 4)
	corrupt_police_enabled = police_enabled
	var seats: Array = SEAT_ASSIGNMENTS[count]
	for seat_value in seats:
		var seat := int(seat_value)
		var color: String = COLORS[seat]
		var tokens: Array[Dictionary] = []
		for token_number in range(4):
			tokens.append({
				"id": "p%d_t%d" % [seat, token_number],
				"owner_index": players.size(),
				"token_number": token_number,
				"code_name": "%s · Reo %d" % [PLAYER_NAMES[seat], token_number + 1],
				"is_police": false,
				"prison_state": "ENCARCELADO",
				"location": "CELDA",
				"steps_walked": -1,
				"track_index": -1,
				"alt_lane": {},
				"casa_slot": -1,
				"logical_coord_yx": []
			})
		if corrupt_police_enabled:
			tokens.append(_make_police_token(seat, players.size()))
		players.append({
			"id": "player_%d" % seat,
			"seat_index": seat,
			"color": color,
			"name": PLAYER_NAMES[seat],
			"is_ai": false,
			"tokens": tokens,
			"captures": 0,
			"escapes": 0,
			"finished_rank": -1
		})
	current_player_idx = _find_starting_player()
	logs.append("Fuga iniciada · orden Azul → Rojo → Amarillo → Verde.")

func _make_police_token(seat: int, owner: int) -> Dictionary:
	return {
		"id": "p%d_police" % seat,
		"owner_index": owner,
		"token_number": 4,
		"code_name": "Policía corrupto",
		"is_police": true,
		"prison_state": "EN_CIRCUITO",
		"location": "TRACK",
		"steps_walked": POLICE_HOME_STEPS,
		"track_index": COLORED3_INDEX[seat],
		"alt_lane": {},
		"casa_slot": -1,
		"logical_coord_yx": TRACK_COORDS[COLORED3_INDEX[seat]].duplicate()
	}

func can_roll() -> bool:
	return winner_index < 0 and phase == "ESPERANDO_TIRADA"

func _find_starting_player() -> int:
	for color in TURN_ORDER:
		for i in range(players.size()):
			if players[i].color == color:
				return i
	return 0

func _next_player_index() -> int:
	var current_color: String = players[current_player_idx].color
	var order_pos := TURN_ORDER.find(current_color)
	if order_pos < 0:
		order_pos = 0
	for step in range(1, TURN_ORDER.size() + 1):
		var color: String = TURN_ORDER[(order_pos + step) % TURN_ORDER.size()]
		for i in range(players.size()):
			if players[i].color == color and int(players[i].finished_rank) < 0:
				return i
	return current_player_idx

func circuit_index_for(player_index: int, progress: int) -> int:
	var seat: int = players[player_index].seat_index
	return posmod(START_INDEX[seat] + progress, CIRCUIT_SIZE)

func get_track_index_for_steps(seat: int, steps: int) -> int:
	if steps < 0 or steps > MAX_TRACK_STEPS:
		return -1
	return posmod(START_INDEX[seat] + steps, CIRCUIT_SIZE)

func get_coord_yx_for_track(index: int) -> Array:
	return TRACK_COORDS[posmod(index, CIRCUIT_SIZE)].duplicate()

func is_safe_track(index: int) -> bool:
	return index in SAFE_TRACK

func _token_coord(token: Dictionary, seat: int) -> Array:
	if token.is_police:
		return get_coord_yx_for_track(int(token.track_index))
	if token.location == "CELDA":
		return []
	if token.location == "META":
		return []
	if token.location == "ALT_LANE":
		var lane: Dictionary = LANE_DATA[token.alt_lane.side]
		return lane.coords[int(token.alt_lane.slot)].duplicate()
	if token.location == "CASA":
		return CASA_COORDS[seat][int(token.casa_slot)].duplicate()
	return get_coord_yx_for_track(int(token.track_index))

func _sync_token(token: Dictionary, seat: int) -> void:
	if token.is_police:
		token.prison_state = "EN_CIRCUITO"
		token.logical_coord_yx = get_coord_yx_for_track(int(token.track_index))
	elif token.location == "CELDA":
		token.prison_state = "ENCARCELADO"
		token.logical_coord_yx = []
	elif token.location == "META":
		token.prison_state = "LIBRE"
		token.logical_coord_yx = []
	elif token.location == "ALT_LANE":
		token.prison_state = "EN_RUTA_SEGURA"
		token.logical_coord_yx = _token_coord(token, seat)
	elif token.location == "CASA":
		token.prison_state = "EN_META"
		token.logical_coord_yx = _token_coord(token, seat)
	else:
		token.prison_state = "EN_CIRCUITO"
		token.logical_coord_yx = get_coord_yx_for_track(int(token.track_index))

func _set_token_position(token: Dictionary, seat: int, steps: int, track: int, alt: Dictionary = {}, casa_slot: int = -1) -> void:
	token.steps_walked = steps
	if token.is_police:
		token.location = "TRACK"
		token.track_index = track
		token.alt_lane = {}
		token.casa_slot = -1
	elif steps < 0:
		token.location = "CELDA"
		token.track_index = -1
		token.alt_lane = {}
		token.casa_slot = -1
	elif steps == META_STEP:
		token.location = "META"
		token.track_index = -1
		token.alt_lane = {}
		token.casa_slot = -1
	elif not alt.is_empty():
		token.location = "ALT_LANE"
		token.track_index = -1
		token.alt_lane = alt.duplicate()
		token.casa_slot = -1
	elif casa_slot >= 0:
		token.location = "CASA"
		token.track_index = -1
		token.alt_lane = {}
		token.casa_slot = casa_slot
	else:
		token.location = "TRACK"
		token.track_index = track
		token.alt_lane = {}
		token.casa_slot = -1
	_sync_token(token, seat)

func pieces_at(player_index: int, progress: int) -> Array[int]:
	var result: Array[int] = []
	for token in players[player_index].tokens:
		if not token.is_police and int(token.steps_walked) == progress and token.location != "CELDA":
			result.append(int(token.token_number))
	return result

func _tokens_at_track(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for player in players:
		for token in player.tokens:
			if token.location == "TRACK" and int(token.track_index) == index:
				result.append(token)
	return result

func _tokens_at_lane(side: String, slot: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for player in players:
		for token in player.tokens:
			if token.location == "ALT_LANE" and token.alt_lane.side == side and int(token.alt_lane.slot) == slot:
				result.append(token)
	return result

func _own_casa_tokens(player: Dictionary, slot: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for token in player.tokens:
		if token.location == "CASA" and int(token.casa_slot) == slot:
			result.append(token)
	return result

func _has_tower(index: int) -> bool:
	var counts := {}
	for token in _tokens_at_track(index):
		if not token.is_police:
			var owner: int = token.owner_index
			counts[owner] = int(counts.get(owner, 0)) + 1
	for amount in counts.values():
		if int(amount) >= 2:
			return true
	return false

func _capturable_tokens(player_idx: int, track_idx: int, incoming_police := false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if track_idx < 0 or is_safe_track(track_idx):
		return result
	for p in range(players.size()):
		if p == player_idx:
			continue
		var rival: Array[Dictionary] = []
		for token in players[p].tokens:
			if token.location == "TRACK" and int(token.track_index) == track_idx:
				rival.append(token)
		var inmates := 0
		for token in rival:
			if not token.is_police:
				inmates += 1
		if inmates >= 2:
			continue
		for token in rival:
			if incoming_police and token.is_police:
				continue
			result.append(token)
	return result

func _can_land(track_idx: int, player_idx: int, incoming_count: int, incoming_police := false) -> Dictionary:
	var on_tile := _tokens_at_track(track_idx)
	var own_count := 0
	for token in on_tile:
		if int(token.owner_index) == player_idx and not token.is_police:
			own_count += 1
	if not incoming_police and own_count + incoming_count > 2:
		return {"ok":false,"victims":[]}
	var rivals_by_owner := {}
	for token in on_tile:
		if int(token.owner_index) == player_idx:
			continue
		var owner: int = token.owner_index
		if not rivals_by_owner.has(owner):
			rivals_by_owner[owner] = []
		rivals_by_owner[owner].append(token)
	if rivals_by_owner.is_empty():
		return {"ok":true,"victims":[]}
	for rival_tokens in rivals_by_owner.values():
		var inmates := 0
		for token in rival_tokens:
			if not token.is_police:
				inmates += 1
		if inmates >= 2:
			return {"ok":false,"victims":[]}
	var victims := _capturable_tokens(player_idx, track_idx, incoming_police)
	if victims.is_empty():
		return {"ok":false,"victims":[]}
	var total_rivals := 0
	for rival_tokens in rivals_by_owner.values():
		total_rivals += rival_tokens.size()
	if victims.size() < total_rivals:
		return {"ok":false,"victims":[]}
	return {"ok":true,"victims":victims}

func _path_clear(player_idx: int, from_steps: int, to_steps: int) -> bool:
	var player: Dictionary = players[player_idx]
	for step in range(from_steps + 1, to_steps):
		if step <= MAX_TRACK_STEPS:
			var track := get_track_index_for_steps(int(player.seat_index), step)
			if track >= 0 and _has_tower(track):
				return false
		elif step < META_STEP:
			var slot := step - (MAX_TRACK_STEPS + 1)
			if not _own_casa_tokens(player, slot).is_empty():
				return false
	return true

func _partner_in_tower(player: Dictionary, token: Dictionary) -> Dictionary:
	if token.is_police or token.location != "TRACK" or int(token.track_index) < 0:
		return {}
	for other in player.tokens:
		if not other.is_police and other.id != token.id and other.location == "TRACK" and int(other.track_index) == int(token.track_index):
			return other
	return {}

func _move_dict(token: Dictionary, kind: String, dice_used: Array, steps: int, to_steps: int, to_track: int, alt: Dictionary, casa_slot: int, victims: Array, tier: String, partner_id := "") -> Dictionary:
	var coord: Array = []
	if not alt.is_empty():
		coord = LANE_DATA[alt.side].coords[int(alt.slot)].duplicate()
	elif casa_slot >= 0:
		coord = CASA_COORDS[int(players[current_player_idx].seat_index)][casa_slot].duplicate()
	elif to_track >= 0:
		coord = get_coord_yx_for_track(to_track)
	return {
		"id": "%s_%s_%s_%s" % [token.id,kind,str(to_steps),str(dice_used)],
		"token_id": token.id,
		"partner_token_id": partner_id,
		"is_police_move": bool(token.is_police),
		"priority_tier": tier,
		"kind": kind,
		"dice_used": dice_used.duplicate(),
		"steps": steps,
		"from_steps": int(token.steps_walked),
		"to_steps": to_steps,
		"to_track_index": to_track,
		"to_alt_lane": alt.duplicate(),
		"to_casa_slot": casa_slot,
		"to_coord_yx": coord,
		"will_capture_token_ids": _victim_ids(victims),
		"will_reach_meta": to_steps == META_STEP,
		"will_land_safe_shadow": to_track >= 0 and is_safe_track(to_track)
	}

func _victim_ids(victims: Array) -> Array[String]:
	var ids: Array[String] = []
	for token in victims:
		ids.append(str(token.id))
	return ids

func _build_track_advance(token: Dictionary, dice_used: Array, steps: int, kind_override := "ADVANCE") -> Dictionary:
	if token.is_police or token.location == "CELDA" or token.location == "META" or token.location == "ALT_LANE":
		return {}
	var player: Dictionary = players[current_player_idx]
	var to_steps := int(token.steps_walked) + steps
	if to_steps > META_STEP or not _path_clear(current_player_idx, int(token.steps_walked), to_steps):
		return {}
	var to_track := get_track_index_for_steps(int(player.seat_index), to_steps)
	var casa_slot := to_steps - (MAX_TRACK_STEPS + 1) if to_steps >= MAX_TRACK_STEPS + 1 and to_steps < META_STEP else -1
	var victims: Array = []
	if to_track >= 0:
		var landing := _can_land(to_track, current_player_idx, 1)
		if not landing.ok:
			return {}
		victims = landing.victims
	elif casa_slot >= 0 and not _own_casa_tokens(player, casa_slot).is_empty():
		return {}
	return _move_dict(token, kind_override, dice_used, steps, to_steps, to_track, {}, casa_slot, victims, "PEGAR" if not victims.is_empty() else "MOVER")

func _build_tower_advance(token: Dictionary, partner: Dictionary, dice_used: Array, steps: int) -> Dictionary:
	if token.location != "TRACK" or partner.location != "TRACK" or str(token.id) > str(partner.id):
		return {}
	var player: Dictionary = players[current_player_idx]
	var to_steps := int(token.steps_walked) + steps
	if to_steps > MAX_TRACK_STEPS or not _path_clear(current_player_idx, int(token.steps_walked), to_steps):
		return {}
	var to_track := get_track_index_for_steps(int(player.seat_index), to_steps)
	if to_track < 0:
		return {}
	var landing := _can_land(to_track, current_player_idx, 2)
	if not landing.ok:
		return {}
	var move := _move_dict(token, "ADVANCE_TOWER", dice_used, steps, to_steps, to_track, {}, -1, landing.victims, "PEGAR" if not landing.victims.is_empty() else "MOVER", str(partner.id))
	return move

func _build_alt_moves(token: Dictionary, dice_used: Array, steps: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var player: Dictionary = players[current_player_idx]
	if token.location == "ALT_LANE" and not token.alt_lane.is_empty():
		var side: String = token.alt_lane.side
		var lane: Dictionary = LANE_DATA[side]
		var next_slot := int(token.alt_lane.slot) + steps
		for slot in range(int(token.alt_lane.slot) + 1, mini(6, next_slot) + 1):
			if not _tokens_at_lane(side, slot).is_empty():
				return result
		if next_slot <= 6:
			var alt := {"side":side,"slot":next_slot}
			result.append(_move_dict(token, "ENTER_ALT_LANE", dice_used, steps, int(token.steps_walked), -1, alt, -1, [], "MOVER"))
			return result
		var bif_step := posmod(int(lane.bif) - START_INDEX[int(player.seat_index)], 60)
		var conv_step := bif_step + 5
		var extra_after_conv := next_slot - 7
		var to_steps := conv_step + extra_after_conv
		if to_steps > META_STEP:
			return result
		if extra_after_conv > 0 and not _path_clear(current_player_idx, conv_step - 1, to_steps):
			return result
		var to_track := get_track_index_for_steps(int(player.seat_index), to_steps)
		var casa_slot := to_steps - 55 if to_steps >= 55 and to_steps < META_STEP else -1
		var victims: Array = []
		if to_track >= 0:
			var landing := _can_land(to_track, current_player_idx, 1)
			if not landing.ok:
				return result
			victims = landing.victims
		elif casa_slot >= 0 and not _own_casa_tokens(player, casa_slot).is_empty():
			return result
		result.append(_move_dict(token, "ADVANCE", dice_used, steps, to_steps, to_track, {}, casa_slot, victims, "PEGAR" if not victims.is_empty() else "MOVER"))
		return result
	if token.location == "TRACK":
		var seat: int = player.seat_index
		for bif_track in [5, 20, 35, 50]:
			var bif_step := posmod(bif_track - START_INDEX[seat], 60)
			if bif_step >= MAX_TRACK_STEPS:
				continue
			if int(token.steps_walked) > bif_step or int(token.steps_walked) + steps <= bif_step:
				continue
			if not _path_clear(current_player_idx, int(token.steps_walked), bif_step + 1):
				continue
			var side: String = BIF_SIDE[bif_track]
			var steps_into_alt := steps - (bif_step - int(token.steps_walked))
			if steps_into_alt < 1 or steps_into_alt > 7:
				continue
			var target_slot := steps_into_alt - 1
			var blocked := false
			for slot in range(target_slot + 1):
				if not _tokens_at_lane(side, slot).is_empty():
					blocked = true
					break
			if blocked:
				continue
			var alt := {"side":side,"slot":target_slot}
			result.append(_move_dict(token, "ENTER_ALT_LANE", dice_used, steps, bif_step, -1, alt, -1, [], "MOVER"))
	return result

func _build_police_arrest(token: Dictionary, die: int) -> Dictionary:
	if not corrupt_police_enabled or not token.is_police or token.location != "TRACK":
		return {}
	var player: Dictionary = players[current_player_idx]
	var start_track: int = COLORED3_INDEX[int(player.seat_index)]
	for offset in range(1, die):
		if _has_tower(posmod(start_track + offset, 60)):
			return {}
	var to_track := posmod(start_track + die, 60)
	var landing := _can_land(to_track, current_player_idx, 1, true)
	if not landing.ok:
		return {}
	var inmate_victims: Array[Dictionary] = []
	for victim in landing.victims:
		if not victim.is_police:
			inmate_victims.append(victim)
	if inmate_victims.is_empty():
		return {}
	var coord := get_coord_yx_for_track(to_track)
	return {
		"id": "%s_POLICE_ARREST_%d_%d" % [token.id,die,to_track],
		"token_id": token.id,
		"partner_token_id": "",
		"is_police_move": true,
		"from_track_index": start_track,
		"priority_tier": "PEGAR",
		"kind": "POLICE_ARREST",
		"dice_used": [die],
		"steps": die,
		"from_steps": POLICE_HOME_STEPS,
		"to_steps": posmod(to_track - START_INDEX[int(player.seat_index)], 60),
		"to_track_index": to_track,
		"to_alt_lane": {},
		"to_casa_slot": -1,
		"to_coord_yx": coord,
		"will_capture_token_ids": _victim_ids(inmate_victims),
		"will_reach_meta": false,
		"will_land_safe_shadow": false
	}

func _build_escape_moves(dice_pair: Array[int]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if dice_pair.size() != 2:
		return result
	var d1: int = dice_pair[0]
	var d2: int = dice_pair[1]
	var player: Dictionary = players[current_player_idx]
	var jailed: Array[Dictionary] = []
	for token in player.tokens:
		if token.location == "CELDA":
			jailed.append(token)
	if jailed.is_empty():
		return result
	var rules := [
		{"kind":"ESCAPE_DOUBLE6_PAIR","target":0,"count":2,"matches":d1 == 6 and d2 == 6},
		{"kind":"ESCAPE_DOUBLE6_ADV6","target":6,"count":1,"matches":d1 == 6 and d2 == 6},
		{"kind":"ESCAPE_6_3","target":3,"count":1,"matches":(d1 == 6 and d2 == 3) or (d1 == 3 and d2 == 6)},
		{"kind":"ESCAPE_SUM6","target":0,"count":1,"matches":d1 + d2 == 6 and d1 != 6 and d2 != 6}
	]
	for rule in rules:
		if not rule.matches or jailed.size() < int(rule.count):
			continue
		var target_steps: int = rule.target
		if target_steps > 0 and not _path_clear(current_player_idx, -1, target_steps):
			continue
		var target_track := posmod(START_INDEX[int(player.seat_index)] + target_steps, 60)
		var landing := _can_land(target_track, current_player_idx, int(rule.count))
		if not landing.ok:
			continue
		if int(rule.count) == 2:
			result.append(_move_dict(jailed[0], rule.kind, [d1,d2], target_steps, target_steps, target_track, {}, -1, landing.victims, "SACAR", str(jailed[1].id)))
		else:
			for token in jailed:
				result.append(_move_dict(token, rule.kind, [d1,d2], target_steps, target_steps, target_track, {}, -1, landing.victims, "SACAR"))
	return result

func compute_legal_moves() -> Array[Dictionary]:
	var player: Dictionary = players[current_player_idx]
	if winner_index >= 0:
		return []
	if not pending_bonus_steps.is_empty():
		var bonus_steps: int = pending_bonus_steps[0]
		var bonus_moves: Array[Dictionary] = []
		for token in player.tokens:
			if token.is_police:
				continue
			if token.location == "ALT_LANE":
				for move in _build_alt_moves(token, [], bonus_steps):
					var bonus_move: Dictionary = move.duplicate(true)
					bonus_move.kind = "CAPTURE_BONUS_10"
					bonus_move.id = "%s_bonus10_%d" % [token.id,int(move.to_steps)]
					bonus_moves.append(bonus_move)
			elif token.location == "TRACK" or token.location == "CASA":
				var move := _build_track_advance(token, [], bonus_steps, "CAPTURE_BONUS_10")
				if not move.is_empty():
					bonus_moves.append(move)
		var bonus_captures: Array[Dictionary] = []
		for move in bonus_moves:
			if not move.will_capture_token_ids.is_empty():
				bonus_captures.append(move)
		return bonus_captures if not bonus_captures.is_empty() else bonus_moves
	if remaining_dice.is_empty():
		return []
	var candidates: Array[Dictionary] = []
	var seen := {}
	var push_unique := func(move: Dictionary) -> void:
		if move.is_empty():
			return
		var alt: Dictionary = move.to_alt_lane
		var alt_key := "%s_%s" % [alt.get("side",""),str(alt.get("slot",""))] if not alt.is_empty() else ""
		var dice_key: Array = move.dice_used.duplicate()
		dice_key.sort()
		var key := "%s_%s_%s_%s_%s_%s" % [move.kind,move.token_id,move.partner_token_id,move.to_steps,alt_key,str(dice_key)]
		if not seen.has(key):
			seen[key] = true
			candidates.append(move)
	if remaining_dice.size() == 2:
		for move in _build_escape_moves(remaining_dice):
			push_unique.call(move)
	var unique_dice: Array[int] = []
	for die in remaining_dice:
		if not unique_dice.has(die):
			unique_dice.append(die)
	for die in unique_dice:
		for token in player.tokens:
			if token.is_police:
				if corrupt_police_enabled and token.location == "TRACK":
					push_unique.call(_build_police_arrest(token, die))
			elif token.location == "TRACK" or token.location == "CASA":
				push_unique.call(_build_track_advance(token, [die], die))
				for move in _build_alt_moves(token, [die], die):
					push_unique.call(move)
				var partner := _partner_in_tower(player, token)
				if not partner.is_empty():
					push_unique.call(_build_tower_advance(token, partner, [die], die))
			elif token.location == "ALT_LANE":
				for move in _build_alt_moves(token, [die], die):
					push_unique.call(move)
	if remaining_dice.size() == 2:
		var d1: int = remaining_dice[0]
		var d2: int = remaining_dice[1]
		var sum := d1 + d2
		for token in player.tokens:
			if token.is_police:
				continue
			if token.location == "TRACK" or token.location == "CASA":
				push_unique.call(_build_track_advance(token, [d1,d2], sum))
				for move in _build_alt_moves(token, [d1,d2], sum):
					push_unique.call(move)
				var partner := _partner_in_tower(player, token)
				if not partner.is_empty():
					push_unique.call(_build_tower_advance(token, partner, [d1,d2], sum))
			elif token.location == "ALT_LANE":
				for move in _build_alt_moves(token, [d1,d2], sum):
					push_unique.call(move)
	var sacar: Array[Dictionary] = []
	var pegar: Array[Dictionary] = []
	for move in candidates:
		if move.priority_tier == "SACAR":
			sacar.append(move)
		elif move.priority_tier == "PEGAR":
			pegar.append(move)
	return sacar if not sacar.is_empty() else (pegar if not pegar.is_empty() else candidates)

func legal_moves() -> Array[Dictionary]:
	legal_cache = compute_legal_moves()
	return legal_cache

func roll_dice(a := 0, b := 0) -> void:
	if not can_roll():
		return
	var d1: int = a if a >= 1 and a <= 6 else rng.randi_range(1, 6)
	var d2: int = b if b >= 1 and b <= 6 else rng.randi_range(1, 6)
	dice = [d1,d2]
	var is_double := d1 == d2
	var next_doubles := consecutive_doubles + 1 if is_double else 0
	if next_doubles >= 3:
		_apply_three_doubles_penalty()
		return
	consecutive_doubles = next_doubles
	pending_bonus_roll = is_double
	remaining_dice = [d1,d2]
	phase = "SELECCIONANDO_REO"
	legal_cache = compute_legal_moves()
	logs.push_front("%s tira %d + %d%s" % [players[current_player_idx].name,d1,d2," · REPITE" if is_double else ""])
	if legal_cache.is_empty():
		advance_after_animation()

func _progress_for_penalty(token: Dictionary) -> int:
	if token.location == "ALT_LANE" and not token.alt_lane.is_empty():
		return int(token.steps_walked) + int(token.alt_lane.slot) + 1
	if token.location == "META":
		return META_STEP + 1
	return int(token.steps_walked)

func _apply_three_doubles_penalty() -> void:
	var player: Dictionary = players[current_player_idx]
	var target: Dictionary = {}
	var furthest := -999
	for token in player.tokens:
		if token.is_police or token.location == "CELDA" or token.location == "META":
			continue
		var progress := _progress_for_penalty(token)
		if progress > furthest:
			furthest = progress
			target = token
	if not target.is_empty():
		_set_token_position(target, int(player.seat_index), -1, -1)
		logs.push_front("¡APAÑADO! %s sacó 3 pares seguidos y pierde ficha." % player.name)
	else:
		logs.push_front("¡APAÑADO! Tres pares seguidos; sin reo activo que devolver.")
	dice = [0,0]
	remaining_dice.clear()
	pending_bonus_steps.clear()
	consecutive_doubles = 0
	pending_bonus_roll = false
	_advance_player()

func _remove_used_dice(used: Array) -> void:
	for die in used:
		var idx := remaining_dice.find(int(die))
		if idx >= 0:
			remaining_dice.remove_at(idx)

func _capture_tokens_at(track_idx: int, mover_idx: int) -> Array[Dictionary]:
	var captured: Array[Dictionary] = []
	if track_idx < 0 or is_safe_track(track_idx):
		return captured
	var mover: Dictionary = players[mover_idx]
	for p in range(players.size()):
		if p == mover_idx:
			continue
		var on_tile: Array[Dictionary] = []
		for token in players[p].tokens:
			if token.location == "TRACK" and int(token.track_index) == track_idx:
				on_tile.append(token)
		var inmate_count := 0
		for token in on_tile:
			if not token.is_police:
				inmate_count += 1
		if inmate_count >= 2:
			continue
		for token in on_tile:
			captured.append(token)
			if token.is_police:
				var victim_seat: int = players[p].seat_index
				_set_token_position(token, victim_seat, POLICE_HOME_STEPS, COLORED3_INDEX[victim_seat])
			else:
				_set_token_position(token, int(players[p].seat_index), -1, -1)
			mover.captures = int(mover.captures) + 1
	return captured

func apply_move(chosen: Dictionary) -> void:
	var valid: Dictionary = {}
	for move in compute_legal_moves():
		if move.id == chosen.get("id",""):
			valid = move
			break
	if valid.is_empty():
		return
	var mover_idx := current_player_idx
	var mover: Dictionary = players[mover_idx]
	var token: Dictionary = {}
	for candidate in mover.tokens:
		if candidate.id == valid.token_id:
			token = candidate
			break
	if token.is_empty():
		return
	var partner: Dictionary = {}
	if str(valid.partner_token_id) != "":
		for candidate in mover.tokens:
			if candidate.id == valid.partner_token_id:
				partner = candidate
				break
	var is_escape: bool = valid.priority_tier == "SACAR"
	_set_token_position(token, int(mover.seat_index), int(valid.to_steps), int(valid.to_track_index), valid.to_alt_lane, int(valid.to_casa_slot))
	if not partner.is_empty():
		_set_token_position(partner, int(mover.seat_index), int(valid.to_steps), int(valid.to_track_index), valid.to_alt_lane, int(valid.to_casa_slot))
	if is_escape:
		var escaped_count := 2 if not partner.is_empty() else 1
		mover.escapes = int(mover.escapes) + escaped_count
		logs.push_front("%s liberó %d reo(s) a (%d,%d)." % [mover.name,escaped_count,valid.to_coord_yx[0],valid.to_coord_yx[1]])
	elif not partner.is_empty():
		logs.push_front("%s movió torre (+%d)." % [mover.name,int(valid.steps)])
	var captured: Array[Dictionary] = []
	if int(valid.to_track_index) >= 0:
		captured = _capture_tokens_at(int(valid.to_track_index), mover_idx)
	if token.is_police:
		var seat: int = mover.seat_index
		_set_token_position(token, seat, POLICE_HOME_STEPS, COLORED3_INDEX[seat])
		if not captured.is_empty():
			logs.push_front("¡ARRESTO! Policía de %s arrestó al rival y regresó a su casilla 3." % mover.name)
	elif not captured.is_empty():
		pending_bonus_steps.append(CAPTURE_BONUS)
		logs.push_front("¡GOLPE! %s capturó y gana +10 pasos." % mover.name)
	if valid.kind == "CAPTURE_BONUS_10" and not pending_bonus_steps.is_empty():
		pending_bonus_steps.pop_front()
	_remove_used_dice(valid.dice_used)
	var won := true
	for inmate in mover.tokens:
		if not inmate.is_police and inmate.location != "META":
			won = false
	if won:
		winner_index = mover_idx
		mover.finished_rank = 1
		remaining_dice.clear()
		pending_bonus_steps.clear()
		pending_bonus_roll = false
		phase = "PARTIDA_TERMINADA"
		logs.push_front("¡FUGA COMPLETADA! %s ganó la Poleana." % mover.name)
		return
	phase = "ANIMANDO_MOVIMIENTO"
	advance_after_animation()

func advance_after_animation() -> void:
	if winner_index >= 0:
		phase = "PARTIDA_TERMINADA"
		return
	if not pending_bonus_steps.is_empty():
		legal_cache = compute_legal_moves()
		if not legal_cache.is_empty():
			phase = "SELECCIONANDO_REO"
			return
		pending_bonus_steps.clear()
	if not remaining_dice.is_empty():
		legal_cache = compute_legal_moves()
		if not legal_cache.is_empty():
			phase = "SELECCIONANDO_REO"
			return
	if pending_bonus_roll:
		remaining_dice.clear()
		pending_bonus_steps.clear()
		pending_bonus_roll = false
		legal_cache.clear()
		phase = "ESPERANDO_TIRADA"
		return
	_advance_player()

func _advance_player() -> void:
	consecutive_doubles = 0
	var old_color: String = players[current_player_idx].color
	var next_idx := _next_player_index()
	if next_idx == current_player_idx:
		phase = "ESPERANDO_TIRADA"
		return
	current_player_idx = next_idx
	if current_player_idx == _find_starting_player():
		turn_number += 1
	remaining_dice.clear()
	pending_bonus_steps.clear()
	pending_bonus_roll = false
	legal_cache.clear()
	dice = [0,0]
	phase = "ESPERANDO_TIRADA"
	logs.push_front("Turno: %s → %s" % [old_color,players[current_player_idx].color])

func pass_turn() -> void:
	if winner_index >= 0:
		return
	remaining_dice.clear()
	pending_bonus_steps.clear()
	pending_bonus_roll = false
	_advance_player()

func choose_cpu_move(difficulty := "tactico") -> Dictionary:
	var moves := compute_legal_moves()
	if moves.is_empty():
		return {}
	if difficulty == "novato" and rng.randf() < 0.35:
		return moves[rng.randi_range(0,moves.size()-1)]
	var player: Dictionary = players[current_player_idx]
	var best: Dictionary = moves[0]
	var best_score := -INF
	for move in moves:
		var score := 0.0
		if move.priority_tier == "SACAR":
			score += 140.0
		if move.will_reach_meta:
			score += 120.0
		if not move.will_capture_token_ids.is_empty():
			score += (95.0 if difficulty == "despiadado" else 75.0) * move.will_capture_token_ids.size()
			if not move.is_police_move:
				score += 18.0
		if move.kind == "ESCAPE_DOUBLE6_PAIR":
			score += 35.0
		elif move.kind == "ESCAPE_6_3" or move.kind == "ESCAPE_DOUBLE6_ADV6":
			score += 28.0
		if int(move.to_steps) > MAX_TRACK_STEPS and int(move.from_steps) <= MAX_TRACK_STEPS and not move.is_police_move:
			score += 68.0
		if move.kind == "ENTER_ALT_LANE":
			score += 38.0
		if move.kind == "ADVANCE_TOWER":
			score += 24.0
		if move.will_land_safe_shadow:
			score += 34.0
		score += float(move.steps) * 1.4
		if not move.is_police_move:
			score += float(move.to_steps) * 0.35

		var final_safe: bool = bool(move.will_land_safe_shadow) or (bool(move.is_police_move) and not move.will_capture_token_ids.is_empty())
		if difficulty != "novato" and int(move.to_track_index) >= 0 and not final_safe:
			var threat := 0.0
			for other_idx in range(players.size()):
				if other_idx == current_player_idx:
					continue
				for other_token in players[other_idx].tokens:
					if other_token.location == "TRACK" and int(other_token.track_index) >= 0:
						var distance := posmod(int(move.to_track_index) - int(other_token.track_index),60)
						if distance >= 1 and distance <= 6:
							threat += 18.0
						elif distance >= 7 and distance <= 12:
							threat += 8.0
			var moving_token: Dictionary = {}
			for candidate in player.tokens:
				if candidate.id == move.token_id:
					moving_token = candidate
					break
			var in_tower := not _partner_in_tower(player,moving_token).is_empty() if not moving_token.is_empty() else false
			if not moving_token.is_empty() and int(moving_token.track_index) >= 0 and not in_tower and not is_safe_track(int(moving_token.track_index)):
				for other_idx in range(players.size()):
					if other_idx == current_player_idx:
						continue
					for other_token in players[other_idx].tokens:
						if other_token.location == "TRACK" and int(other_token.track_index) >= 0:
							var distance := posmod(int(moving_token.track_index) - int(other_token.track_index),60)
							if distance >= 1 and distance <= 6:
								score += 16.0
			score -= threat * (1.2 if difficulty == "despiadado" else 0.8)
		if score > best_score:
			best_score = score
			best = move
	return best

func set_corrupt_police_enabled(enabled: bool) -> void:
	if corrupt_police_enabled == enabled:
		return
	corrupt_police_enabled = enabled
	for p in range(players.size()):
		var player: Dictionary = players[p]
		var inmates: Array = []
		for token in player.tokens:
			if not token.is_police:
				inmates.append(token)
		player.tokens.clear()
		for inmate in inmates:
			player.tokens.append(inmate)
		if enabled:
			player.tokens.append(_make_police_token(int(player.seat_index), p))
	if phase == "SELECCIONANDO_REO":
		legal_cache = compute_legal_moves()
	else:
		legal_cache.clear()
	logs.push_front("Policías corruptos %s." % ("ACTIVADOS" if enabled else "DESACTIVADOS"))
