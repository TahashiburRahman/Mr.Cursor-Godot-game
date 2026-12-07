extends "res://district.gd"

const MAGENTA := Color("#f379cd")
const MINT := Color("#74f1c2")
const GREEN := Color("#b3e76c")
const RUST := Color("#a46b49")
const STONE := Color("#52465a")
const LILAC := Color("#c49aff")

var _sector: String


func _init(map_id: String) -> void:
	_sector = map_id


func _ready() -> void:
	if _sector not in ["orbit", "quarantine", "rift"]:
		super._ready()
		return
	_build_lighting()
	match _sector:
		"orbit":
			_ground(Color("#313749"), MINT, Color("#495778"), "KEPLER OUTPOST")
			_build_orbit()
		"quarantine":
			_ground(Color("#343832"), GREEN, Color("#485146"), "QUARANTINE WARD")
			_build_quarantine()
		"rift":
			_ground(Color("#262130"), LILAC, Color("#624057"), "HOLLOW RIFT")
			_build_rift()
	for pickup in pickup_points:
		_station(self, pickup, WHITE)
	_build_navigation()


func _ground(color: Color, accent: Color, sky: Color, title: String) -> void:
	var atmosphere := get_child(0) as WorldEnvironment
	atmosphere.environment.background_color = sky.darkened(0.45)
	atmosphere.environment.fog_light_color = sky
	atmosphere.environment.ambient_light_color = WHITE.lerp(sky, 0.38)
	_solid(self, Vector3(0, -0.4, 0), Vector3(53, 0.8, 53), color, false)
	for side in [-1.0, 1.0]:
		_boundary_panel(Vector3(side * EDGE, 1.25, 0), Vector3(0.5, 2.5, 52))
		_boundary_panel(Vector3(0, 1.25, side * EDGE), Vector3(52, 2.5, 0.5))
		_box(self, Vector3(side * 25.7, 2.4, 0), Vector3(0.05, 0.08, 51), accent, 0.55)
		_box(self, Vector3(0, 2.4, side * 25.7), Vector3(51, 0.08, 0.05), accent, 0.55)
	_label(self, title, Vector3(0, 0.095, 10.5), WHITE, 85, 0.006, true)


func _build_orbit() -> void:
	spawn_points = [Vector3(-22, 0, -19), Vector3(23, 0, -20), Vector3(-23, 0, 19), Vector3(23, 0, 22)]
	pickup_points = [Vector3(-13, 0, -12), Vector3(16, 0, 15), Vector3(2, 0, -20)]
	_pad(Vector3(0, 0, 12), 6.2, MINT)
	_pad(Vector3(13, 0, -10), 9.1, MAGENTA)
	_path_strip(Vector3(-12.9, 0, 4), Vector3(26, 0.036, 4.6), MINT)
	_path_strip(Vector3(0, 0, -9), Vector3(4.3, 0.037, 23), MINT)
	for side in [-1.0, 1.0]:
		for index in range(5):
			var stripe := _box(self, Vector3(13 + side * (4.6 + index * 0.53), 0.082, -5.2),
				Vector3(0.3, 0.024, 1.26), STEEL)
			stripe.rotation.y = -side * 0.56
		_box(self, Vector3(side * 3.15, 0.019, -7.9), Vector3(0.055, 0.02, 21.0), SHALE)
		_box(self, Vector3(side * 3.32, 0.022, -7.9), Vector3(0.045, 0.03, 21.0), MINT, 0.28)
		_label(self, "SERVICE", Vector3(side * 3.9, 0.038, 2.2), STEEL, 61, 0.0035, true)
	_room(Vector3(-13, 0, -10), Vector2(14, 12), "XENOBIOLOGY LAB", MINT, SHALE)
	_room(Vector3(16, 0, 15), Vector2(11, 11), "PAYLOAD CONTROL", MINT, SHALE)
	for x in [-17.0, -9.0]:
		for z in [-13.2, -9.2]:
			_solid(self, Vector3(x, 0.54, z), Vector3(1.9, 1.08, 1.7), STEEL)
			_cylinder(Vector3(x, 1.72, z), 0.67, 1.34, MINT, 14, 0.48)
			_cylinder(Vector3(x, 2.35, z), 0.72, 0.20, GRAPHITE)
	_ship(Vector3(13, 0, -10))
	for position in [Vector3(-20, 0, 12), Vector3(-14, 0, 16), Vector3(-20, 0, 21)]:
		_dish(position)
	_label(self, "IMPACT SITE", Vector3(13, 0.095, -2.8), MAGENTA, 70, 0.0065, true)


func _ship(at: Vector3) -> void:
	_solid(self, at + Vector3(0, 1.35, 0), Vector3(3.5, 2.7, 9.1), SHALE)
	_solid(self, at + Vector3(0, 0.4, 0.2), Vector3(10.6, 0.8, 3.15), STEEL)
	var canopy := _cylinder(at + Vector3(0, 2.75, -0.9), 1.49, 0.39, MAGENTA, 10, 0.58)
	canopy.scale.z = 1.55
	for side in [-1.0, 1.0]:
		_box(self, at + Vector3(side * 1.76, 1.93, 0.1), Vector3(0.045, 0.09, 8.65), MAGENTA, 0.8)
		_cylinder(at + Vector3(side * 3.65, 0.9, 0.2), 0.88, 1.24, DARK)
		_box(self, at + Vector3(side * 4.8, 0.82, 0.2), Vector3(0.43, 0.075, 2.9), MAGENTA, 0.7)
	_light(self, at + Vector3.UP * 3.6, MAGENTA, 1.43, 10.0)


func _dish(at: Vector3) -> void:
	_solid(self, at + Vector3.UP * 0.65, Vector3(1.5, 1.3, 1.5), DARK)
	_cylinder(at + Vector3.UP * 1.63, 0.25, 1.8, STEEL)
	var dish := _cylinder(at + Vector3.UP * 2.66, 1.3, 0.22, SHALE, 12)
	dish.rotation_degrees.z = 32
	_cylinder(at + Vector3.UP * 2.87, 0.28, 0.25, MINT, 12, 0.8)


func _build_quarantine() -> void:
	spawn_points = [Vector3(-23, 0, -23), Vector3(21, 0, -22), Vector3(-23, 0, 23), Vector3(21, 0, 23)]
	pickup_points = [Vector3(-12, 0, -11), Vector3(13, 0, 10), Vector3(0, 0, -19)]
	_path_strip(Vector3(0, 0, 2), Vector3(6.25, 0.036, 47), GREEN)
	_path_strip(Vector3(-10, 0, 1), Vector3(20, 0.039, 5), GREEN)
	_path_strip(Vector3(13, 0, 20), Vector3(25.4, 0.042, 5), GREEN)
	for side in [-1.0, 1.0]:
		for index in range(6):
			_box(self, Vector3(side * 2.59, 0.054, 5.7 + index * 0.62),
				Vector3(0.65, 0.012, 0.18), Color("#9aab7f"), 0.13)
		for index in range(4):
			var hatch := _box(self, Vector3(5.15 + index * 0.42, 0.023, 5.75 + side * 0.55), Vector3(0.23, 0.018, 0.82), AMBER)
			hatch.rotation.y = -0.54
	_room(Vector3(-12, 0, -11), Vector2(15, 12), "EMERGENCY WARD", GREEN, Color("#677a6b"))
	_room(Vector3(13, 0, 10), Vector2(14, 11), "DECONTAMINATION", AMBER, RUST)
	for side in [-1.0, 1.0]:
		for z in [-13.5, -9.2]:
			var bed := Vector3(-12 + 4.3 * side, 0, z)
			_solid(self, bed + Vector3.UP * 0.28, Vector3(1.4, 0.56, 2.45), DARK)
			_box(self, bed + Vector3.UP * 0.61, Vector3(1.38, 0.18, 2.39), WHITE)
			_box(self, bed + Vector3(0, 0.72, -0.78), Vector3(1.0, 0.14, 0.58), GREEN)
		for z in [7.0, 11.8]:
			_generator(self, Vector3(13 + 4.3 * side, 0, z), side, AMBER)
	for at in [Vector3(-12, 0, 8), Vector3(-8, 0, 14), Vector3(-16, 0, 17), Vector3(11, 0, -8), Vector3(18, 0, -13)]:
		_barricade(at)
	for at in [Vector3(9, 0, -16), Vector3(14, 0, -16), Vector3(19, 0, -16)]:
		_solid(self, at + Vector3.UP, Vector3(3.2, 2.0, 3.9), RUST)
		_box(self, at + Vector3(0, 1.55, 1.98), Vector3(2.7, 0.065, 0.04), AMBER, 0.6)
		_label(self, "SEALED", at + Vector3(0, 1.32, 1.97), AMBER, 60, 0.004)
	_label(self, "CORDON / CHECKPOINT", Vector3(-12, 0.063, 10.1), GREEN, 78, 0.0052, true)


func _barricade(at: Vector3) -> void:
	_solid(self, at + Vector3.UP * 0.52, Vector3(3.1, 1.04, 0.6), SHALE)
	for x in range(-2, 3):
		var band := _box(self, at + Vector3(x * 0.53, 0.66, 0.315), Vector3(0.18, 0.47, 0.04), AMBER, 0.37)
		band.rotation_degrees.z = -32


func _build_rift() -> void:
	var atmosphere := get_child(0) as WorldEnvironment
	atmosphere.environment.ambient_light_energy = 0.55
	spawn_points = [Vector3(-23, 0, 18), Vector3(23, 0, 20), Vector3(-22, 0, -21), Vector3(21, 0, -22)]
	pickup_points = [Vector3(0, 0, -17), Vector3(-15, 0, 9), Vector3(15, 0, 12)]
	_rift_paving()
	_pad(Vector3(0, 0, -2), 8.8, LILAC)
	_pad(Vector3(0, 0, 18), 5.4, LILAC)
	_room(Vector3(0, 0, -17), Vector2(12, 9), "RESONANCE VAULT", LILAC, STONE)
	for side in [-1.0, 1.0]:
		_solid(self, Vector3(side * 12, 0.62, -9), Vector3(1.25, 1.24, 9.0), STONE)
		_solid(self, Vector3(side * 17, 0.68, -5), Vector3(8.6, 1.36, 1.15), STONE)
		_solid(self, Vector3(side * 18.5, 0.55, 2), Vector3(1.25, 1.10, 7.5), STONE)
		_ruin_profile(Vector3(side * 12, 1.24, -9), 9.0, false)
		_ruin_profile(Vector3(side * 17, 1.36, -5), 8.6, true)
		_ruin_profile(Vector3(side * 18.5, 1.10, 2), 7.5, false)
		for index in range(4):
			var at := Vector3(side * (4.9 + index * 2.2), 0, 1.0 + index * 2.55)
			_solid(self, at + Vector3.UP * 1.23, Vector3(1.1, 2.46, 1.1), STONE)
			_box(self, at + Vector3.UP * 0.19, Vector3(1.11, 0.28, 1.11), DARK)
			_box(self, at + Vector3.UP * 2.47, Vector3(1.13, 0.19, 1.13), SHALE)
			var cap := _box(self, at + Vector3.UP * (2.67 + 0.11 * (index % 3)),
				Vector3(0.86, 0.23 + 0.15 * (index % 3), 0.84), STONE.lightened(0.15))
			cap.rotation.y = side * index * 0.1
			_box(self, at + Vector3(0, 1.49, 0.556), Vector3(0.62, 0.69, 0.027), DARK)
			_box(self, at + Vector3(0, 1.71, 0.57), Vector3(0.53, 0.07, 0.035), LILAC, 0.94)
		_crystal(Vector3(side * 4.9, 0, -4.8), 2.9)
		_crystal(Vector3(side * 19.0, 0, 12.5), 2.0)
		_crystal(Vector3(side * 16.4, 0, -13.0), 2.5)
	_crystal(Vector3(0, 0, -2.7), 4.1)
	_label(self, "RESONANCE RING", Vector3(0, 0.095, 2.8), LILAC, 72, 0.006, true)


func _rift_paving() -> void:
	var pavers := [Color("#41384a"), Color("#342e40"), Color("#4e4354"), Color("#3c3546")]
	for row in range(5):
		for column in range(-3, 4):
			var site := Vector3(column * 2.5 + 0.26 * (row % 2), 0.016, 6.1 + row * 1.8)
			var tone: Color = pavers[posmod(column + row * 3, pavers.size())]
			_box(self, site, Vector3(2.45, 0.032, 1.74), tone)
	for side in [-1.0, 1.0]:
		for index in range(4):
			var z := -13.0 + index * 3.0
			_box(self, Vector3(side * 9.96, 0.012, z), Vector3(3.0, 0.023, 2.92), pavers[index])
			_box(self, Vector3(side * 10.02, 0.031, z), Vector3(0.06, 0.02, 0.94), LILAC, 0.29)
		for index in range(3):
			var segment := _box(self, Vector3(side * (6.0 + index * 1.25), 0.039, 6.4 + index * 1.04),
				Vector3(0.055, 0.026, 1.32), LILAC, 0.36)
			segment.rotation.y = side * 0.87


func _ruin_profile(at: Vector3, run: float, along_x: bool) -> void:
	for index in range(5):
		var offset := (index - 2) * run / 5.0
		var spread := Vector3(offset, 0, 0) if along_x else Vector3(0, 0, offset)
		var upper := 0.17 + 0.14 * posmod(index * 2, 3)
		var cap := Vector3(run * 0.181, upper, 0.93) if along_x else Vector3(1.06, upper, run * 0.181)
		_box(self, at + spread + Vector3.UP * upper * 0.4, cap, STONE.lightened(0.13 + index * 0.025))
		var fascia := Vector3(run * 0.185, 0.15, 1.158) if along_x else Vector3(1.258, 0.15, run * 0.185)
		_box(self, at + spread - Vector3.UP * 0.69, fascia, DARK)


func _crystal(at: Vector3, height: float) -> void:
	_solid(self, at + Vector3.UP * 0.24, Vector3(1.85, 0.48, 1.85), STONE)
	for side in [-1.0, 0.0, 1.0]:
		var stake := height * (1.0 - absf(side) * 0.38)
		var prism := _cylinder(at + Vector3(side * 0.48, stake * 0.47, 0), 0.39, stake, LILAC, 6, 0.62, 0.03)
		prism.rotation_degrees.z = -side * 24
	_light(self, at + Vector3.UP * 1.0, LILAC, 1.05, 5.5)


func _room(center: Vector3, size: Vector2, title: String, accent: Color, wall: Color) -> void:
	var half := size * 0.5
	_box(self, center + Vector3.UP * 0.024, Vector3(size.x, 0.047, size.y), DARK)
	_box(self, center + Vector3.UP * 0.034, Vector3(3.02, 0.06, size.y - 0.37), GRAPHITE)
	for side in [-1.0, 1.0]:
		_solid(self, center + Vector3(side * half.x, 1.62, 0), Vector3(0.43, 3.24, size.y + 0.39), wall)
		_solid(self, center + Vector3(side * (half.x + 1.8) * 0.5, 1.62, half.y),
			Vector3(half.x - 1.8, 3.24, 0.42), wall)
		_box(self, center + Vector3(side * 1.77, 1.24, half.y + 0.18), Vector3(0.12, 2.43, 0.27), accent, 0.94)
		_box(self, center + Vector3(side * (half.x - 0.24), 1.73, 0), Vector3(0.07, 0.07, size.y * 0.84), accent, 0.52)
	_solid(self, center + Vector3(0, 1.62, -half.y), Vector3(size.x, 3.24, 0.44), wall)
	_solid(self, center + Vector3(0, 2.88, half.y), Vector3(3.65, 0.74, 0.44), wall, false)
	_label(self, title, center + Vector3(0, 2.85, half.y + 0.245), WHITE, 68, 0.004)
	_light(self, center + Vector3.UP * 2.5, accent, 1.16, 8.0)
	_interiors.append(Rect2(center.x - half.x, center.z - half.y, size.x, size.y + 0.25))
	var roof := Node3D.new()
	add_child(roof)
	roof.position = center
	_roofs.append(roof)
	_box(roof, Vector3.UP * 3.33, Vector3(size.x + 0.62, 0.2, size.y + 0.62), wall)
	for side in [-1.0, 1.0]:
		_box(roof, Vector3(side * half.x * 0.87, 3.47, 0), Vector3(0.09, 0.09, size.y + 0.14), accent, 0.62)
		_box(roof, Vector3(0, 3.47, side * half.y * 0.9), Vector3(size.x * 0.88, 0.09, 0.09), accent, 0.62)
	_label(roof, title, Vector3.UP * 3.45, WHITE, 79, 0.0065, true)


func _path_strip(at: Vector3, size: Vector3, accent: Color) -> void:
	_box(self, at + Vector3.UP * 0.019, size, DARK)
	var along_z := size.z > size.x
	var length := size.z if along_z else size.x
	for index in range(ceili(length / 3.0)):
		var offset := index * 3.0 + 0.5 - length / 2.0
		var spot := Vector3(0, 0.05, offset) if along_z else Vector3(offset, 0.05, 0)
		var marker := Vector3(0.08, 0.025, 1.2) if along_z else Vector3(1.2, 0.025, 0.08)
		_box(self, at + spot, marker, accent, 0.4)


func _pad(at: Vector3, radius: float, accent: Color) -> void:
	_cylinder(at + Vector3.UP * 0.022, radius, 0.04, accent, 24, 0.4)
	_cylinder(at + Vector3.UP * 0.034, radius - 0.1, 0.04, DARK, 24)
	_cylinder(at + Vector3.UP * 0.046, radius * 0.67, 0.033, accent, 24, 0.38)
	_cylinder(at + Vector3.UP * 0.054, radius * 0.67 - 0.08, 0.03, GRAPHITE, 24)


func _cylinder(at: Vector3, radius: float, height: float, color: Color, sides := 10,
		emission := 0.0, top_radius := -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius if top_radius < 0.0 else top_radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = sides
	node.mesh = shape
	node.material_override = _material(color, emission)
	add_child(node)
	node.position = at
	return node
