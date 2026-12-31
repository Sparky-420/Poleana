extends Node3D
class_name PoleanaBoard3D

# Tablero 16x16 del motor AI-Studio. Todos los pares se leen y guardan como (Y,X).
const TRACK_COORDS := [
	[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0],[10,0],[11,0],[12,0],[13,0],[14,0],
	[15,0],[15,1],[15,2],[15,3],[15,4],[15,5],[15,6],[15,7],[15,8],[15,9],[15,10],[15,11],[15,12],[15,13],[15,14],
	[15,15],[14,15],[13,15],[12,15],[11,15],[10,15],[9,15],[8,15],[7,15],[6,15],[5,15],[4,15],[3,15],[2,15],[1,15],
	[0,15],[0,14],[0,13],[0,12],[0,11],[0,10],[0,9],[0,8],[0,7],[0,6],[0,5],[0,4],[0,3],[0,2],[0,1]
]
const TRACK_LABELS := ["9","10","11","12","13","14","X","1","2","3","4","5","6","7","8"]
const TRACK_COLORS := [Color("#1565c0"),Color("#c62828"),Color("#f2b705"),Color("#2e7d32")] # Azul, Rojo, Amarillo, Verde
const SEAT_COLORS := [Color("#1565c0"),Color("#2e7d32"),Color("#f2b705"),Color("#c62828")] # Blue, Green, Yellow, Red
const START_INDEX := [6,51,36,21]
const CASA := [
	[[1,1],[1,2],[2,1],[2,2],[2,3],[3,2],[3,3]],
	[[1,14],[2,14],[1,13],[2,13],[3,13],[2,12],[3,12]],
	[[14,14],[14,13],[13,14],[13,13],[13,12],[12,13],[12,12]],
	[[14,1],[13,1],[14,2],[13,2],[12,2],[13,3],[12,3]]
]
const LANES := {
	"left":[[5,1],[6,2],[7,2],[8,2],[9,2],[10,2],[10,1]],
	"bottom":[[14,5],[13,6],[13,7],[13,8],[13,9],[13,10],[14,10]],
	"right":[[10,14],[9,13],[8,13],[7,13],[6,13],[5,13],[5,14]],
	"top":[[1,10],[2,9],[2,8],[2,7],[2,6],[2,5],[1,5]]
}
const COURTYARD_ANCHORS := [
	[[6.24,6.45],[6.72,5.52],[7.42,6.42],[7.66,5.48]],
	[[6.24,9.55],[6.72,10.48],[7.42,9.58],[7.66,10.52]],
	[[8.55,9.55],[9.05,10.48],[9.85,9.55],[10.08,8.55]],
	[[8.55,6.45],[9.05,5.52],[9.85,6.45],[10.08,7.45]]
]
var camera: Camera3D
var orbit_angle := 0.0
var orbit_pitch := -0.82
var orbit_distance := 24.0
var dragging := false
var last_mouse := Vector2.ZERO

func _ready() -> void:
	_build_scene()

func _material(color: Color, roughness := 0.82, metalness := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metalness
	return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness := 0.82) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color, roughness)
	parent.add_child(node)
	return node

func _cell_world(yx: Array) -> Vector3:
	return Vector3(float(yx[1]) - 7.5, 0.0, float(yx[0]) - 7.5)

func _track_cell(index: int) -> Array:
	return TRACK_COORDS[posmod(index,60)]

func _build_scene() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#303633")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b7b1a3")
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	_box(self,Vector3(17.2,0.8,17.2),Vector3(0,-0.48,0),Color("#292b29"))
	_box(self,Vector3(16.85,0.08,16.85),Vector3(0,-0.04,0),Color("#777873"))
	_build_grid()
	_build_courtyard()
	_build_center_meta()
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	_update_camera()

func _build_grid() -> void:
	for i in range(-7,8):
		_box(self,Vector3(16.2,0.018,0.018),Vector3(0,0.012,i),Color("#555953"))
		_box(self,Vector3(0.018,0.018,16.2),Vector3(i,0.012,0),Color("#555953"))
	for index in range(60):
		var yx := _track_cell(index)
		var quadrant := int(index / 15)
		var label: String = TRACK_LABELS[index % 15]
		var tile_color := Color("#c9c3b3")
		if index % 15 == 0 or index % 15 == 6 or index % 15 == 9:
			tile_color = TRACK_COLORS[quadrant]
		_tile(yx,tile_color,label)
	for seat in range(4):
		for slot in range(7):
			_tile(CASA[seat][slot],SEAT_COLORS[seat].darkened(0.12),str(slot+1))
	for side in LANES.keys():
		for slot in range(7):
			_tile(LANES[side][slot],Color("#6c9b88"),str(slot+1))

func _tile(yx: Array, color: Color, label: String) -> void:
	var p := _cell_world(yx)
	_box(self,Vector3(0.91,0.1,0.91),Vector3(p.x,0.08,p.z),color)
	if label != "":
		var text := Label3D.new()
		text.text = label
		text.font_size = 42
		text.pixel_size = 0.004
		text.modulate = Color("#242521")
		text.position = Vector3(p.x,0.14,p.z)
		text.rotation_degrees.x = -90
		add_child(text)

func _build_courtyard() -> void:
	# Patio/celdas visuales centrales. Las posiciones de los reos se toman del motor.
	var center := Vector3.ZERO
	_box(self,Vector3(5.6,0.12,5.6),Vector3(0,0.13,0),Color("#454a46"))
	for i in range(25):
		var angle := TAU*float(i)/25.0
		var x := cos(angle)*3.0
		var z := sin(angle)*3.0
		_box(self,Vector3(0.055,1.0,0.055),Vector3(x,0.65,z),Color("#252b2b"),0.35)
	for i in range(4):
		var angle := TAU*float(i)/4.0
		var post := Vector3(cos(angle)*3.0,0.68,sin(angle)*3.0)
		_box(self,Vector3(0.16,1.25,0.16),post,Color("#aaa99e"))
	# Accesos abiertos hacia los cuatro corredores del patio.
	for p in [Vector3(0,0.08,-3.0),Vector3(3.0,0.08,0),Vector3(0,0.08,3.0),Vector3(-3.0,0.08,0)]:
		_box(self,Vector3(0.8,0.12,0.8),p,Color("#777873"))

func _build_center_meta() -> void:
	_box(self,Vector3(2.2,0.16,2.2),Vector3(0,0.18,0),Color("#343936"))
	_box(self,Vector3(1.2,0.22,1.2),Vector3(0,0.34,0),Color("#202522"))
	for seat in range(4):
		var p := Vector3(-0.68 if seat == 0 or seat == 3 else 0.68,0.48,-0.68 if seat == 0 or seat == 1 else 0.68)
		_box(self,Vector3(0.46,0.06,0.46),p,SEAT_COLORS[seat])

func progress_position(seat: int, progress: int, token_number: int, alt: Dictionary = {}, is_police := false) -> Vector3:
	if is_police:
		var track_idx := posmod(START_INDEX[seat] + 3,60)
		return _cell_world(_track_cell(track_idx)) + Vector3(0,0.34,0)
	if progress < 0:
		var anchor: Array = COURTYARD_ANCHORS[seat][token_number % 4]
		return Vector3(float(anchor[1])-7.5,0.34,float(anchor[0])-7.5)
	if progress >= 62:
		var goal_offsets := [Vector2(-0.62,-0.62),Vector2(0.62,-0.62),Vector2(0.62,0.62),Vector2(-0.62,0.62)]
		var offset: Vector2 = goal_offsets[seat]
		return Vector3(offset.x,0.52,offset.y)
	if not alt.is_empty():
		return _cell_world(LANES[alt.side][int(alt.slot)]) + Vector3(0,0.34,0)
	if progress <= 54:
		var track_idx := posmod(START_INDEX[seat] + progress,60)
		return _cell_world(_track_cell(track_idx)) + Vector3(0,0.34,0)
	return _cell_world(CASA[seat][clampi(progress-55,0,6)]) + Vector3(0,0.34,0)

func update_dice(first: int, second: int) -> void:
	for child in get_children():
		if child.is_in_group("poleana_dice"):
			child.queue_free()
	if first <= 0 or second <= 0:
		return
	_create_die(first,Vector3(-0.62,0.58,0.0))
	_create_die(second,Vector3(0.62,0.58,0.0))

func _create_die(value: int, position: Vector3) -> void:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	root.add_to_group("poleana_dice")
	var cube := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.56,0.56,0.56)
	cube.mesh = mesh
	cube.material_override = _material(Color("#eee9dc"),0.3)
	root.add_child(cube)
	var pip := Label3D.new()
	pip.text = str(value)
	pip.font_size = 96
	pip.pixel_size = 0.003
	pip.modulate = Color("#222522")
	pip.position = Vector3(0,0.286,0)
	pip.rotation_degrees.x = -90
	root.add_child(pip)
	root.rotation_degrees = Vector3(12.0,-18.0+value*9.0,8.0)
	var tween := create_tween()
	tween.tween_property(root,"rotation_degrees",Vector3(0,-12.0+value*7.0,0),0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_pieces(game: PoleanaGame, legal: Array[Dictionary]) -> void:
	for child in get_children():
		if child.is_in_group("poleana_piece"):
			child.queue_free()
	var allowed := {}
	for move in legal:
		allowed[str(move.token_id)] = true
		if str(move.partner_token_id) != "":
			allowed[str(move.partner_token_id)] = true
	for player in game.players:
		var seat: int = player.seat_index
		for token in player.tokens:
			var node := _make_character(seat,bool(token.is_police))
			node.position = progress_position(seat,int(token.steps_walked),int(token.token_number),token.alt_lane,bool(token.is_police))
			node.set_meta("player",player.id)
			node.set_meta("token",token.id)
			node.set_meta("selectable",allowed.has(str(token.id)))
			add_child(node)
			node.add_to_group("poleana_piece")

func _make_character(seat: int, is_police: bool) -> Node3D:
	var root := Node3D.new()
	var uniform := _material(SEAT_COLORS[seat])
	var skin := _material(Color("#b77c59"))
	var dark := _material(Color("#20252a"))
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.19
	torso.height = 0.65
	body.mesh = torso
	body.position.y = 0.55
	body.material_override = _material(Color("#30343a") if is_police else SEAT_COLORS[seat])
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	head.mesh = sphere
	head.position.y = 1.02
	head.material_override = skin
	root.add_child(head)
	var hat := MeshInstance3D.new()
	var hat_mesh := CylinderMesh.new()
	hat_mesh.top_radius = 0.12
	hat_mesh.bottom_radius = 0.2
	hat_mesh.height = 0.12
	hat.mesh = hat_mesh
	hat.position.y = 1.2
	hat.material_override = dark
	root.add_child(hat)
	if is_police:
		var beacon := MeshInstance3D.new()
		var beacon_mesh := SphereMesh.new()
		beacon_mesh.radius = 0.09
		beacon.mesh = beacon_mesh
		beacon.position.y = 1.31
		beacon.material_override = _material(Color("#e53935"),0.25,0.15)
		root.add_child(beacon)
	for side in [-1.0,1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.06
		arm_mesh.height = 0.42
		arm.mesh = arm_mesh
		arm.position = Vector3(side*0.25,0.58,0)
		arm.rotation.z = side*0.35
		arm.material_override = uniform
		root.add_child(arm)
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.07
		leg_mesh.height = 0.42
		leg.mesh = leg_mesh
		leg.position = Vector3(side*0.11,0.19,0)
		leg.material_override = dark
		root.add_child(leg)
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.25
	base_mesh.bottom_radius = 0.27
	base_mesh.height = 0.08
	base.mesh = base_mesh
	base.position.y = 0.04
	base.material_override = _material(SEAT_COLORS[seat].darkened(0.2))
	root.add_child(base)
	root.scale = Vector3.ONE*0.78
	return root

func _update_camera() -> void:
	if camera == null:
		return
	var offset := Vector3(sin(orbit_angle)*cos(orbit_pitch),-sin(orbit_pitch),cos(orbit_angle)*cos(orbit_pitch))*orbit_distance
	camera.position = offset
	camera.look_at(Vector3.ZERO,Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			orbit_distance = maxf(12.0,orbit_distance-1.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			orbit_distance = minf(34.0,orbit_distance+1.0)
			_update_camera()
	elif event is InputEventMouseMotion and dragging:
		var delta: Vector2 = event.position-last_mouse
		last_mouse = event.position
		orbit_angle -= delta.x*0.008
		orbit_pitch = clampf(orbit_pitch+delta.y*0.006,-1.35,-0.25)
		_update_camera()
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		last_mouse = event.position
	elif event is InputEventScreenDrag and dragging:
		var delta: Vector2 = event.position-last_mouse
		last_mouse = event.position
		orbit_angle -= delta.x*0.008
		orbit_pitch = clampf(orbit_pitch+delta.y*0.006,-1.35,-0.25)
		_update_camera()
