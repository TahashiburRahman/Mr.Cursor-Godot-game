extends Node3D
## Original, batched, non-colliding visual dressing for the Digital District.
## Keep all decorations outside the navigation/physics system.
const FoliageShader = preload("res://art/foliage.gdshader")

var _random := RandomNumberGenerator.new()


func build() -> void:
	_random.seed = 17017
	_build_overgrowth()
	_build_litter()


func _build_overgrowth() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# Irregular growth along the perimeter and the outside of the freight yards.
	# Central routes, entrances and pickups remain free.
	for side: float in [-1.0, 1.0]:
		for i: int in range(35):
			var center := Vector3(side * _random.randf_range(24.1, 25.15), 0.045, _random.randf_range(-24.0, 24.0))
			_tuft(surface, center)
		for i: int in range(19):
			var center := Vector3(side * _random.randf_range(8.0, 23.0), 0.045, _random.randf_range(22.1, 24.6))
			_tuft(surface, center)
	var material := ShaderMaterial.new()
	material.shader = FoliageShader
	_finish(surface, "WindblownOvergrowth", material)


func _tuft(surface: SurfaceTool, center: Vector3) -> void:
	for blade: int in range(_random.randi_range(4, 8)):
		var base := center + Vector3(_random.randf_range(-0.29, 0.29), 0, _random.randf_range(-0.29, 0.29))
		var angle := _random.randf_range(0.0, TAU)
		var axis := Vector3(cos(angle), 0, sin(angle))
		var bend := Vector3(-axis.z, 0, axis.x) * _random.randf_range(0.045, 0.23)
		var height := _random.randf_range(0.15, 0.49)
		var width := _random.randf_range(0.025, 0.059)
		var root_color := Color("#424737").lerp(Color("#777444"), _random.randf())
		var tip_color := root_color.lightened(_random.randf_range(0.10, 0.32))
		var mid := base + Vector3.UP * height * 0.57 + bend * 0.27
		var tip := base + Vector3.UP * height + bend
		_vertex(surface, base - axis * width, root_color, 0.0)
		_vertex(surface, mid - axis * width * 0.63, root_color.lerp(tip_color, 0.6), 0.57)
		_vertex(surface, base + axis * width, root_color, 0.0)
		_vertex(surface, base + axis * width, root_color, 0.0)
		_vertex(surface, mid - axis * width * 0.63, root_color.lerp(tip_color, 0.6), 0.57)
		_vertex(surface, mid + axis * width * 0.63, root_color.lerp(tip_color, 0.6), 0.57)
		_vertex(surface, mid - axis * width * 0.63, root_color.lerp(tip_color, 0.6), 0.57)
		_vertex(surface, tip, tip_color, 1.0)
		_vertex(surface, mid + axis * width * 0.63, root_color.lerp(tip_color, 0.6), 0.57)


func _build_litter() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# Folded scraps cluster near abandoned loading areas rather than scatter uniformly.
	for side: float in [-1.0, 1.0]:
		for i: int in range(32):
			var p := Vector3(side * _random.randf_range(10.0, 23.5), 0.075, _random.randf_range(9.5, 12.2))
			var yaw := _random.randf_range(0.0, TAU)
			var x := Vector3(cos(yaw), 0, sin(yaw)) * _random.randf_range(0.07, 0.18)
			var z := Vector3(-sin(yaw), 0, cos(yaw)) * _random.randf_range(0.045, 0.14)
			var c := Color("#796c59").lerp(Color("#b1a692"), _random.randf())
			var ridge := p + Vector3.UP * _random.randf_range(0.015, 0.065)
			for edge: Array in [[p-x-z, p+x-z], [p+x-z, p+x+z], [p+x+z, p-x+z], [p-x+z, p-x-z]]:
				_vertex(surface, edge[0], c.darkened(0.14), 0.0)
				_vertex(surface, ridge, c, 0.0)
				_vertex(surface, edge[1], c, 0.0)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.96
	_finish(surface, "FoldedStreetLitter", material)


func _vertex(surface: SurfaceTool, p: Vector3, color: Color, height: float) -> void:
	surface.set_color(color)
	surface.set_uv(Vector2(0.0, height))
	surface.add_vertex(p)


func _finish(surface: SurfaceTool, label: String, material: Material) -> void:
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = surface.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = 0.3
	add_child(mesh)
