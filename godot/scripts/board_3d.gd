extends Node3D
class_name PoleanaBoard3D

const COLORS := [Color("#c62828"), Color("#1565c0"), Color("#2e7d32"), Color("#f2b705")]
const SIDE_LABELS := ["9","10","11","12","13","14","","1","2","3","4","5","6","7","8"]
const STAIRS := [
	[[1,14],[1,13],[2,14],[2,13],[2,12],[3,13],[3,12]],
	[[14,14],[13,14],[14,13],[13,13],[12,13],[13,12],[12,12]],
	[[14,1],[14,2],[13,1],[13,2],[13,3],[12,2],[12,3]],
	[[1,1],[2,1],[1,2],[2,2],[3,2],[2,3],[3,3]]
]
const ROWS := [
	[[5,14],[5.1,13],[6.3,13],[7.5,13],[8.7,13],[9.9,13],[10,14]],
	[[14,10],[13,9.9],[13,8.7],[13,7.5],[13,6.3],[13,5.1],[14,5]],
	[[10,1],[9.9,2],[8.7,2],[7.5,2],[6.3,2],[5.1,2],[5,1]],
	[[1,5],[2,5.1],[2,6.3],[2,7.5],[2,8.7],[2,9.9],[1,10]]
]
const YARDS := [
	[[4,10],[5,10],[4,11],[5,11]],
	[[11,10],[10,10],[11,11],[10,11]],
	[[11,5],[10,5],[11,4],[10,4]],
	[[4,5],[5,5],[4,4],[5,4]]
]
const START_OFFSETS := [0,15,30,45]
var camera: Camera3D
var orbit_angle := 0.0
var orbit_pitch := -0.82
var orbit_distance := 24.0
var dragging := false
var last_mouse := Vector2.ZERO

func _ready() -> void:
	_build_scene()

func _material(color: Color, roughness := 0.82, metalness := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metalness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness := 0.82) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color, roughness)
	parent.add_child(node)
	return node

func _cell_world(cell: Array) -> Vector3:
	return Vector3(float(cell[0]) - 7.5, 0.0, float(cell[1]) - 7.5)

func _track_xy(t: int) -> Array:
	if t < 15: return [t, 15]
	if t < 30: return [15, 30 - t]
	if t < 45: return [45 - t, 0]
	return [0, t - 45]

func _track_cell(t: int) -> Array:
	var cell := _track_xy(t)
	var pos := t % 15
	var side := int(t / 15)
	if pos >= 7 and pos <= 9:
		if side == 0: cell[1] -= 0.35
		elif side == 1: cell[0] -= 0.35
		elif side == 2: cell[1] += 0.35
		else: cell[0] += 0.35
	return cell

func progress_position(player: int, progress: int, piece_id: int) -> Vector3:
	if progress < 0:
		return _cell_world(YARDS[player][piece_id % 4]) + Vector3(0,0.32,0)
	if progress >= 69:
		var goals: Array[Vector2] = [Vector2(-0.72,0.72),Vector2(0.72,0.72),Vector2(0.72,-0.72),Vector2(-0.72,-0.72)]
		var q: Vector2 = goals[player]
		return Vector3(q.x,0.32,q.y)
	if progress <= 54:
		var circuit := posmod(START_OFFSETS[player] + progress, 60)
		return _cell_world(_track_cell(posmod(circuit + 6,60))) + Vector3(0,0.32,0)
	if progress < 62:
		return _cell_world(STAIRS[player][progress-55]) + Vector3(0,0.32,0)
	return _cell_world(ROWS[player][progress-62]) + Vector3(0,0.32,0)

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
	_build_prison()
	_build_center()
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	_update_camera()

func _build_grid() -> void:
	for i in range(-7,8):
		_box(self,Vector3(16.2,0.018,0.018),Vector3(0,0.012,i),Color("#555953"))
		_box(self,Vector3(0.018,0.018,16.2),Vector3(i,0.012,0),Color("#555953"))
	for t in range(60):
		var cell := _track_cell(t)
		var side := int(t/15)
		var label: String = SIDE_LABELS[t%15]
		_tile(cell,COLORS[side] if label == "" else Color("#c9c3b3"),label)
	for side in range(4):
		for i in range(7):
			_tile(STAIRS[side][i],COLORS[side].darkened(0.12),str(i+1))
			_tile(ROWS[side][i],Color("#e4dfd2"),str(i+1))

func _tile(cell: Array, color: Color, label: String) -> void:
	var p := _cell_world(cell)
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

func _build_prison() -> void:
	for side in range(4):
		var center := Vector3.ZERO
		for cell in YARDS[side]:
			var p := _cell_world(cell)
			_box(self,Vector3(0.93,0.12,0.93),Vector3(p.x,0.13,p.z),Color("#454a46"))
			for k in range(5):
				var angle := TAU*float(k)/5.0
				_box(self,Vector3(0.045,1.05,0.045),Vector3(p.x+cos(angle)*0.43,0.68,p.z+sin(angle)*0.43),Color("#252b2b"),0.35)
			center += p/4.0
		_box(self,Vector3(2.35,0.16,0.22),Vector3(center.x,1.35,center.z-0.62),Color("#aaa99e"))
	for i in range(17):
		var v := -7.85+float(i)*15.7/16.0
		for p in [Vector3(v,0.95,-7.85),Vector3(v,0.95,7.85),Vector3(-7.85,0.95,v),Vector3(7.85,0.95,v)]:
			_box(self,Vector3(0.07,1.9,0.07),p,Color("#303634"))
	for p in [Vector3(-7.2,0.9,-7.2),Vector3(7.2,0.9,-7.2),Vector3(7.2,0.9,7.2),Vector3(-7.2,0.9,7.2)]:
		_box(self,Vector3(0.75,1.8,0.75),p,Color("#414541"))
		_box(self,Vector3(0.95,0.14,0.95),p+Vector3(0,0.98,0),Color("#aaa99e"))

func _build_center() -> void:
	_box(self,Vector3(4,0.14,4),Vector3(0,0.1,0),Color("#343936"))
	_box(self,Vector3(1.8,0.2,1.8),Vector3(0,0.22,0),Color("#202522"))
	for i in range(4):
		var angle := TAU*float(i)/4.0
		_box(self,Vector3(0.55,0.05,0.55),Vector3(cos(angle)*0.75,0.36,sin(angle)*0.75),Color("#aaa99e"))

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
	root.rotation_degrees = Vector3(12.0, -18.0 + value*9.0, 8.0)
	var tween := create_tween()
	tween.tween_property(root,"rotation_degrees",Vector3(0,-12.0+value*7.0,0),0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_pieces(game: PoleanaGame, legal: Array[Dictionary]) -> void:
	for child in get_children():
		if child.is_in_group("poleana_piece"):
			child.queue_free()
	var allowed := {}
	for move in legal:
		for id in move.piece_ids:
			allowed[str(game.current_player)+":"+str(id)] = true
	for p in range(game.players.size()):
		for piece in game.players[p].pieces:
			var node := _make_character(p,piece.id)
			node.position = progress_position(p,piece.progress,piece.id)
			node.set_meta("player",p)
			node.set_meta("piece",piece.id)
			node.set_meta("selectable",allowed.has(str(p)+":"+str(piece.id)))
			add_child(node)
			node.add_to_group("poleana_piece")

func _make_character(player: int, piece_id: int) -> Node3D:
	var root := Node3D.new()
	var uniform := _material(COLORS[player])
	var skin := _material(Color("#b77c59"))
	var dark := _material(Color("#20252a"))
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.19
	torso.height = 0.65
	body.mesh = torso
	body.position.y = 0.55
	body.material_override = uniform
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
	base.material_override = _material(COLORS[player].darkened(0.2))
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
