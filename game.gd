extends Node3D

const Models = preload("res://models.gd")
const District = preload("res://district.gd")
const Interface = preload("res://interface.gd")
const CYAN = Color("#00e5ff")
const PURPLE = Color("#a78bfa")
const PLAYER_RADIUS = 0.37
const DASH_RECOVERY = 2.8
const SHIELD_RECOVERY = 7.0

var district: Node3D
var ui: CanvasLayer
var arena: Node3D
var player: CharacterBody3D
var avatar: Node3D
var shield: MeshInstance3D
var overhead: Camera3D
var scope: Camera3D
var weapon: Node3D
var bots: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

var state := "menu"
var scoped := false
var transition := 0.0
var motion_lock := false
var lock_origin := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var map_size := 19.0
var scope_fov := 70.0
var health := 100
var score := 0
var elapsed := 0.0
var spawn_timer := 0.0
var fire_timer := 0.0
var dash_timer := 0.0
var dash_left := 0.0
var dash_direction := Vector3.ZERO
var shield_timer := 0.0
var shield_left := 0.0
var feedback := ""
var feedback_time := 0.0
var damage_flash := 0.0
var defeat_time := 0.0
var look_sensitivity := 1.0
var move_sensitivity := 1.0
var dead_zone := 0.7
var simulate := false
var smoke_failed := false

func _ready() -> void:
	district = District.new()
	add_child(district)
	overhead = Camera3D.new()
	overhead.projection = Camera3D.PROJECTION_ORTHOGONAL
	overhead.rotation_degrees.x = -90
	overhead.size = map_size
	overhead.position = Vector3(0, 32, 8)
	add_child(overhead)
	overhead.make_current()
	scope = Camera3D.new()
	scope.near = 0.065
	add_child(scope)
	weapon = Models.blaster()
	scope.add_child(weapon)
	weapon.position = Vector3(0.38, -0.32, -0.64)
	var cursor := load("res://cursor.svg") as Texture2D
	Input.set_custom_mouse_cursor(cursor, Input.CURSOR_ARROW, Vector2(4, 3))
	ui = Interface.new()
	add_child(ui)
	ui.setup(self)
	simulate = "--smoke-test" in OS.get_cmdline_user_args()
	if simulate:
		call_deferred("_smoke_test")

func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func start() -> void:
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
	bots.clear()
	bolts.clear()
	pickups.clear()
	sparks.clear()
	arena = Node3D.new()
	add_child(arena)
	player = _body(2, 1 | 4, PLAYER_RADIUS, 1.65)
	player.position = Vector3(0, 0, 8)
	avatar = Models.player()
	player.add_child(avatar)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	shield = _mesh(sphere, CYAN)
	var material := shield.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.22
	shield.position.y = 0.86
	shield.scale.y = 1.12
	shield.hide()
	player.add_child(shield)
	health = 100
	score = 0
	elapsed = 0
	spawn_timer = 2.8
	fire_timer = 0
	dash_timer = 0
	dash_left = 0
	shield_timer = 0
	shield_left = 0
	damage_flash = 0
	map_size = 19.0
	scope_fov = 70.0
	overhead.size = map_size
	scope.fov = scope_fov
	overhead.position = player.position + Vector3.UP * 32.0
	state = "play"
	_set_scope(false)
	transition = 0.0
	motion_lock = true
	lock_origin = get_viewport().get_mouse_position()
	for point in district.pickup_points:
		var item := _mesh(BoxMesh.new(), CYAN)
		item.scale = Vector3.ONE * 0.36
		var cross := _mesh(BoxMesh.new(), Color.WHITE)
		cross.scale = Vector3(0.43, 1.35, 0.44)
		item.add_child(cross)
		var arm := _mesh(BoxMesh.new(), Color.WHITE)
		arm.scale = Vector3(1.35, 0.43, 0.44)
		item.add_child(arm)
		arena.add_child(item)
		item.position = point + Vector3.UP * 0.65
		pickups.append({"node": item, "point": point, "delay": 0.0})
	ui.show_page("play")
	_notice("SURVIVE THE DISTRICT", 2.5)

func pause_game() -> void:
	if state != "play":
		return
	_set_scope(false)
	state = "pause"
	ui.show_page("pause")

func resume_game() -> void:
	state = "play"
	motion_lock = true
	lock_origin = get_viewport().get_mouse_position()
	ui.show_page("play")

func main_menu() -> void:
	_set_scope(false)
	state = "menu"
	ui.show_page("menu")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not simulate:
		pause_game()

func _input(event: InputEvent) -> void:
	if state != "play":
		return
	if event is InputEventMouseMotion and scoped:
		yaw -= event.screen_relative.x * 0.0024 * look_sensitivity
		pitch = clampf(pitch - event.screen_relative.y * 0.0024 * look_sensitivity, -1.22, 1.22)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and (scoped or event.pressed):
			_set_scope(event.pressed)
			get_viewport().set_input_as_handled()
		elif scoped and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_fire()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_XBUTTON1 and event.pressed:
			pause_game()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if state != "play" or not event is InputEventMouseButton or not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			var step := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			if scoped:
				scope_fov = clampf(scope_fov - step * 7, 28, 70)
			else:
				map_size = clampf(map_size + step * 2.5, 11, 29)
		MOUSE_BUTTON_MIDDLE:
			_ability()
		MOUSE_BUTTON_LEFT:
			_interact()

func _set_scope(enabled: bool) -> void:
	if not is_instance_valid(player):
		return
	if scoped != enabled:
		ui.capture_view()
	if enabled:
		yaw = player.rotation.y
		pitch = 0
		scope.position = player.position + Vector3.UP * 1.54
		scope.rotation = Vector3(pitch, yaw, 0)
		scope.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		overhead.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if scoped and DisplayServer.get_name() != "headless":
			lock_origin = get_viewport().get_visible_rect().size * 0.5
			get_viewport().warp_mouse(lock_origin)
		else:
			lock_origin = get_viewport().get_mouse_position()
		motion_lock = true
	if scoped != enabled:
		transition = 0.18
	scoped = enabled
	ui.refresh()
	avatar.visible = not enabled
	player.velocity = Vector3.ZERO
	dash_left = 0

func _physics_process(delta: float) -> void:
	transition = maxf(0, transition - delta)
	if state != "play":
		if state == "defeat":
			defeat_time += delta
			Models.animate(avatar, "defeat", elapsed, minf(defeat_time / 0.46, 1.0))
			elapsed += delta
		ui.refresh()
		return
	elapsed += delta
	fire_timer = maxf(0, fire_timer - delta)
	dash_timer = maxf(0, dash_timer - delta)
	shield_timer = maxf(0, shield_timer - delta)
	shield_left = maxf(0, shield_left - delta)
	feedback_time = maxf(0, feedback_time - delta)
	damage_flash = maxf(0, damage_flash - delta)
	shield.visible = shield_left > 0 and not scoped
	_move_player(delta)
	district.update_roofs(player.position)
	overhead.position = overhead.position.lerp(player.position + Vector3.UP * 32.0, 1.0 - exp(-10 * delta))
	overhead.size = lerpf(overhead.size, map_size, 1.0 - exp(-11 * delta))
	scope.position = player.position + Vector3.UP * 1.54
	scope.rotation = Vector3(pitch, yaw, 0)
	scope.fov = lerpf(scope.fov, scope_fov, 1.0 - exp(-13 * delta))
	weapon.position.z = -0.64 + fire_timer * 0.34
	spawn_timer -= delta
	if spawn_timer <= 0 and bots.size() < 12:
		_spawn_bot()
		spawn_timer = maxf(1.25, 5.1 - elapsed * 0.038)
	_update_bots(delta)
	_update_bolts(delta)
	_update_sparks(delta)
	_update_pickups(delta)
	ui.refresh()

func _cursor_offset() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var target := overhead.project_position(mouse, overhead.position.y)
	return Vector3(target.x - player.position.x, 0, target.z - player.position.z)

func _move_player(delta: float) -> void:
	var desired := Vector3.ZERO
	var animation := "idle"
	if scoped:
		player.rotation.y = yaw
	elif transition <= 0:
		if motion_lock and get_viewport().get_mouse_position().distance_to(lock_origin) > 12:
			motion_lock = false
		if dash_left > 0:
			dash_left -= delta
			desired = dash_direction * 17.0
			animation = "dash"
		elif not motion_lock and not ui.blocks_movement():
			var offset := _cursor_offset()
			var speed := clampf((offset.length() - dead_zone) * 1.8 * move_sensitivity, 0, 7.0)
			desired = offset.normalized() * speed
			animation = "run" if speed > 4.8 else "walk" if speed > 0.45 else "idle"
		if desired.length_squared() > 0.06:
			var angle := atan2(-desired.x, -desired.z)
			if animation == "walk" and absf(angle_difference(player.rotation.y, angle)) > 0.9:
				animation = "turn"
			player.rotation.y = lerp_angle(player.rotation.y, angle, 1.0 - exp(-14 * delta))
	player.velocity = player.velocity.lerp(desired, 1.0 - exp(-21 * delta))
	player.move_and_slide()
	if fire_timer > 0:
		animation = "fire"
	Models.animate(avatar, animation, elapsed, fire_timer / 0.2 if animation == "fire" else minf(1.0, player.velocity.length() / 4.0))

func _body(layer: int, mask: int, radius: float, height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	body.collision_layer = layer
	body.collision_mask = mask
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height * 0.5 + 0.02
	body.add_child(shape)
	arena.add_child(body)
	return body

func _mesh(shape: Mesh, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.7
	node.material_override = material
	return node

func _ability() -> void:
	if transition > 0:
		return
	if scoped and shield_timer <= 0:
		shield_timer = SHIELD_RECOVERY
		shield_left = 2.1
		_notice("SHIELD ACTIVE", 1.4)
	elif not scoped and dash_timer <= 0:
		var offset := _cursor_offset()
		dash_direction = offset.normalized() if offset.length() > dead_zone else -player.basis.z
		dash_timer = DASH_RECOVERY
		dash_left = 0.19
		_burst(player.position + Vector3.UP * 0.3, CYAN, 8)

func _fire() -> void:
	if transition > 0 or fire_timer > 0:
		return
	fire_timer = 0.2
	var direction := -Basis.from_euler(Vector3(pitch, yaw, 0)).z
	var origin := player.position + Vector3.UP * 1.54
	_bolt(origin, direction, true)
	_burst(scope.to_global(Vector3(0.38, -0.29, -1.0)), CYAN, 4)

func _bolt(origin: Vector3, direction: Vector3, friendly: bool) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.095 if friendly else 0.15
	sphere.height = sphere.radius * 2
	var node := _mesh(sphere, CYAN if friendly else PURPLE)
	arena.add_child(node)
	node.position = origin
	node.look_at(origin + direction)
	node.scale.z = 3.5 if friendly else 1.6
	bolts.append({"node": node, "velocity": direction * (55.0 if friendly else 10.0), "friendly": friendly, "life": 2.1})

func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))

func _spawn_bot() -> void:
	var points: Array = district.spawn_points.duplicate()
	points.shuffle()
	var chosen: Vector3 = points[0]
	for point in points:
		if player.position.distance_to(point) > 11.0:
			chosen = point
			break
	var body := _body(4, 1 | 2 | 4, 0.42, 1.69)
	body.position = chosen
	var model := Models.robot()
	body.add_child(model)
	bots.append({"body": body, "model": model, "hp": 2, "attack": rng.randf_range(0.6, 1.4), "route_time": 0.0, "route": PackedVector3Array()})

func _update_bots(delta: float) -> void:
	for bot in bots:
		var body: CharacterBody3D = bot.body
		var offset := player.position - body.position
		var dist := offset.length()
		var eye := body.position + Vector3.UP * 1.27
		var sees := dist < 19 and _ray(eye, player.position + Vector3.UP * 1.08, 1).is_empty()
		var step := offset
		if not sees:
			bot.route_time -= delta
			if bot.route_time <= 0:
				bot.route = district.walk_path(body.position, player.position)
				bot.route_time = rng.randf_range(0.27, 0.48)
			var route: PackedVector3Array = bot.route
			for point in route:
				step = point - body.position
				step.y = 0
				if step.length() > 0.6:
					break
		var moving := (not sees or dist > 6.1) and step.length_squared() > 0.03
		body.velocity = step.normalized() * minf(4.1, 2.5 + elapsed * 0.009) if moving else Vector3.ZERO
		body.move_and_slide()
		if step.length_squared() > 0.01:
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-10 * delta))
		bot.attack -= delta
		if sees and dist < 15 and bot.attack <= 0:
			bot.attack = rng.randf_range(1.25, 2.25)
			_bolt(eye, (player.position + Vector3.UP * 1.08 - eye).normalized(), false)
		Models.animate(bot.model, "walk" if moving else "idle", elapsed, 0.7)

func _update_bolts(delta: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var bolt := bolts[i]
		var node: Node3D = bolt.node
		var next: Vector3 = node.position + bolt.velocity * delta
		var hit := _ray(node.position, next, 1 | (4 if bolt.friendly else 2))
		bolt.life -= delta
		if not hit.is_empty():
			_burst(hit.position, CYAN if bolt.friendly else PURPLE, 7)
			if bolt.friendly:
				_hit_bot(hit.collider)
			elif hit.collider == player and state == "play":
				_damage()
		if bolt.life <= 0 or not hit.is_empty():
			node.queue_free()
			bolts.remove_at(i)
		else:
			node.position = next

func _hit_bot(body: Object) -> void:
	for i in range(bots.size()):
		var bot := bots[i]
		if bot.body != body:
			continue
		bot.hp -= 1
		if bot.hp <= 0:
			score += 100
			_burst(bot.body.position + Vector3.UP * 0.8, PURPLE, 23)
			bot.body.queue_free()
			bots.remove_at(i)
		return

func _damage() -> void:
	if shield_left > 0 or dash_left > 0:
		return
	health = maxi(0, health - 12)
	damage_flash = 0.32
	if health == 0:
		_set_scope(false)
		defeat_time = 0.0
		state = "defeat"
		ui.show_page("defeat")

func _interact() -> void:
	var point := _cursor_offset() + player.position
	var nearest := INF
	var candidate: Dictionary = {}
	for item in pickups:
		var location: Vector3 = item.point
		var distance := location.distance_to(point)
		if item.delay <= 0 and distance < 1.5 and distance < nearest:
			nearest = distance
			candidate = item
	if candidate.is_empty():
		return
	if player.position.distance_to(candidate.point) > 3.1:
		_notice("MOVE CLOSER TO THE MED STATION", 1.8)
	elif not _ray(player.position + Vector3.UP, Vector3(candidate.point) + Vector3.UP, 1).is_empty():
		_notice("FIND A CLEAR PATH TO THE STATION", 1.8)
	elif health >= 100:
		_notice("HEALTH FULL", 1.2)
	else:
		health = mini(100, health + 36)
		candidate.delay = 14.0
		candidate.node.hide()
		_burst(candidate.node.position, CYAN, 15)
		_notice("HEALTH RESTORED", 1.5)

func _update_pickups(delta: float) -> void:
	for item in pickups:
		var node: Node3D = item.node
		item.delay = maxf(0, item.delay - delta)
		node.visible = item.delay <= 0
		node.rotation.y = elapsed * 1.7
		node.position.y = 0.71 + sin(elapsed * 2.8) * 0.11

func _burst(at: Vector3, color: Color, count: int) -> void:
	var shape := BoxMesh.new()
	shape.size = Vector3.ONE * 0.075
	for i in range(count):
		var node := _mesh(shape, color)
		arena.add_child(node)
		node.position = at
		var velocity := Vector3(rng.randf_range(-3, 3), rng.randf_range(0, 3), rng.randf_range(-3, 3))
		sparks.append({"node": node, "velocity": velocity, "life": rng.randf_range(0.16, 0.46)})

func _update_sparks(delta: float) -> void:
	for i in range(sparks.size() - 1, -1, -1):
		var spark := sparks[i]
		spark.life -= delta
		if spark.life <= 0:
			spark.node.queue_free()
			sparks.remove_at(i)
		else:
			spark.velocity.y -= 6.0 * delta
			spark.node.position += spark.velocity * delta
			spark.node.rotation.x += delta * 8.0
			spark.node.scale = Vector3.ONE * minf(1.0, spark.life * 6.0)

func _notice(message: String, seconds: float) -> void:
	feedback = message
	feedback_time = seconds

func _smoke_test() -> void:
	_expect(state == "menu", "boot to menu")
	ui.show_page("controls")
	_expect(ui.page == "controls", "controls page")
	ui.show_page("settings")
	_expect(ui.page == "settings", "settings page")
	ui.show_page("menu")
	await get_tree().process_frame
	await get_tree().process_frame
	_click_button("Play")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect(health == 100 and not scoped and overhead.current, "new run and overhead camera")
	var initial := player.position
	var previous_zoom := map_size
	_test_mouse(MOUSE_BUTTON_WHEEL_UP, true)
	_expect(map_size > previous_zoom, "wheel expands map")
	_test_mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
	_expect(is_equal_approx(map_size, previous_zoom), "wheel closes map")
	_test_mouse(MOUSE_BUTTON_MIDDLE, true)
	await get_tree().create_timer(0.12).timeout
	_expect(dash_timer > 0 and player.position.distance_to(initial) > 0.65, "dash moves the character")
	_test_mouse(MOUSE_BUTTON_RIGHT, true)
	var position_at_switch := player.position
	_expect(scoped and scope.current and not avatar.visible, "right mouse enters 3D")
	await get_tree().create_timer(0.25).timeout
	_expect(player.position.distance_to(position_at_switch) < 0.05, "scope holds world position")
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(35, -22)
	var old_yaw := yaw
	_input(motion)
	_expect(not is_equal_approx(old_yaw, yaw) and pitch > 0, "captured mouse look")
	_test_mouse(MOUSE_BUTTON_WHEEL_UP, true)
	_expect(scope_fov < 70, "wheel zooms scope")
	_test_mouse(MOUSE_BUTTON_MIDDLE, true)
	_damage()
	_expect(shield_left > 0 and health == 100, "shield absorbs damage")
	_test_mouse(MOUSE_BUTTON_LEFT, true)
	_expect(not bolts.is_empty(), "left mouse launches energy projectile")
	_test_mouse(MOUSE_BUTTON_RIGHT, false)
	_expect(not scoped and overhead.current and avatar.visible and motion_lock, "release restores 2D and movement lock")
	_spawn_bot()
	var bot: CharacterBody3D = bots[0].body
	_hit_bot(bot)
	_hit_bot(bot)
	_expect(score == 100 and bots.is_empty(), "robot defeat awards score")
	shield_left = 0
	_damage()
	_expect(health == 88, "unshielded damage")
	await get_tree().process_frame
	_click_button("Pause")
	_expect(state == "pause" and ui.page == "pause", "pause page")
	await get_tree().process_frame
	_click_button("Resume")
	_expect(state == "play", "resume")
	for i in range(8):
		_damage()
	_expect(state == "defeat" and ui.page == "defeat", "defeat page")
	await get_tree().process_frame
	_click_button("Restart")
	_expect(state == "play" and health == 100 and score == 0 and bots.is_empty() and bolts.is_empty(), "restart resets run")
	print("MR.CURSOR smoke: ", "FAIL" if smoke_failed else "PASS")
	get_tree().quit(1 if smoke_failed else 0)

func _click_button(caption: String) -> void:
	for control in ui.root.find_children("*", "Button", true, false):
		if control.text != caption or not control.is_visible_in_tree():
			continue
		var center: Vector2 = control.get_global_rect().get_center()
		var move := InputEventMouseMotion.new()
		move.position = center
		get_viewport().push_input(move, true)
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = center
			get_viewport().push_input(click, true)
		return
	_expect(false, "visible button " + caption)

func _test_mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	if button == MOUSE_BUTTON_RIGHT or (scoped and button == MOUSE_BUTTON_LEFT):
		_input(event)
	else:
		_unhandled_input(event)

func _expect(condition: bool, caption: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", caption])
	smoke_failed = smoke_failed or not condition
