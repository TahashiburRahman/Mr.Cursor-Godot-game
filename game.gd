extends Node3D

const Models = preload("res://models.gd")
const District = preload("res://district.gd")
const Sectors = preload("res://sectors.gd")
const Roster = preload("res://roster.gd")
const Interface = preload("res://interface.gd")
const CYAN = Color("#00e5ff")
const PURPLE = Color("#a78bfa")
const PLAYER_RADIUS = 0.37
const DASH_RECOVERY = 2.8
const SHIELD_RECOVERY = 7.0
const SCOPE_SWITCH_TIME = 0.07
const SCOPE_GRACE = 0.4
const SCOPE_GRACE_COOLDOWN = 3.0
const SCOPE_ASSIST_RANGE = 16.0
const BOT_REACTION = 0.7
const ENEMY_VOLLEY_GAP = 0.55
const BOSS_UNLOCK_SCORE = 1000
const BOSS_REWARD = 1000
const MED_HEAL = 36
const MED_RANGE = 2.0
const MED_COOLDOWN = 14.0
const MED_TINT = Color("#80f6a4")
const BOSSES = [{"name": "Sentinel Prime", "hp": 14}, {"name": "Void Commander", "hp": 16}, {"name": "The Mutant", "hp": 12}, {"name": "Rift Titan", "hp": 18}]

const MAPS := [
	{"id": "digital", "name": "The Digital District", "faction": "Security robots", "kind": "robot", "accent": Color("#54e6ff"),
		"description": "Neon service halls, cargo yards, and open transit plazas in a walled industrial district.",
		"threat": "They hold the open streets with energy bolts. Duck into service halls to break line of sight.",
		"hp": 2, "speed": 2.5, "reach": 6.1, "projectile": 10.0, "damage": 12, "spawn_scale": 1.0},
	{"id": "orbit", "name": "Kepler Outpost", "faction": "Alien raiders", "kind": "alien", "accent": Color("#b4fd8a"),
		"description": "An abandoned research outpost with xenobiology labs, a payload station, and a crashed craft.",
		"threat": "They keep their distance and fire plasma faster than the district robots. Cross between cover.",
		"hp": 2, "speed": 2.85, "reach": 8.4, "projectile": 13.0, "damage": 12, "spawn_scale": 1.05},
	{"id": "quarantine", "name": "Quarantine Ward", "faction": "Zombies", "kind": "zombie", "accent": Color("#ffc26c"),
		"description": "A shuttered emergency complex with barricaded triage lanes and a decontamination hall.",
		"threat": "They close quickly and gather in crowds. A single hit drops one, but leave room to dash.",
		"hp": 1, "speed": 3.55, "reach": 1.23, "projectile": 0.0, "damage": 10, "spawn_scale": 0.74},
	{"id": "rift", "name": "Hollow Rift", "faction": "Rift monsters", "kind": "monster", "accent": Color("#f6a6ff"),
		"description": "A crystalline vault and a broken ring of stone ruins surround the rift.",
		"threat": "They take more hits and have a longer melee reach. Back out early if they get close.",
		"hp": 3, "speed": 3.05, "reach": 1.65, "projectile": 0.0, "damage": 18, "spawn_scale": 1.22},
]

var district: Node3D
var character_index := 0
var map_index := 0
var loaded_map_index := 0
var active_map: Dictionary = MAPS[0]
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
var boss_pending := false
var boss_spawned := false
var boss_hp := 0
var boss_max_hp := 0
var boss_name := ""
var elapsed := 0.0
var spawn_timer := 0.0
var fire_timer := 0.0
var dash_timer := 0.0
var dash_left := 0.0
var dash_direction := Vector3.ZERO
var shield_timer := 0.0
var shield_left := 0.0
var grace_left := 0.0
var grace_cooldown := 0.0
var volley_timer := 0.0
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

func create_map(index: int) -> Node3D:
	return District.new() if index == 0 else Sectors.new(MAPS[index].id)

func deploy() -> void:
	if ui.page != "maps" or state == "loading":
		return
	state = "loading"
	ui.show_page("loading")
	var tree := get_tree()
	if DisplayServer.get_name() != "headless":
		var visible_until := Time.get_ticks_msec() + 240
		await RenderingServer.frame_post_draw
		var remaining := visible_until - Time.get_ticks_msec()
		if remaining > 0:
			await tree.create_timer(remaining / 1000.0).timeout
	await tree.process_frame
	if state == "loading":
		start()

func start() -> void:
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
	bots.clear()
	bolts.clear()
	pickups.clear()
	sparks.clear()
	if loaded_map_index != map_index:
		remove_child(district)
		district.queue_free()
		district = create_map(map_index)
		add_child(district)
		loaded_map_index = map_index
		ui._apply_graphics()
	active_map = MAPS[map_index]
	arena = Node3D.new()
	add_child(arena)
	player = _body(2, 1 | 4, PLAYER_RADIUS, 1.65)
	player.position = Vector3(0, 0, 8)
	avatar = Roster.character(character_index)
	player.add_child(avatar)
	if is_instance_valid(weapon):
		scope.remove_child(weapon)
		weapon.queue_free()
	weapon = Roster.viewmodel(character_index)
	weapon.position = Vector3(0.38, -0.32, -0.64)
	scope.add_child(weapon)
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
	boss_pending = false
	boss_spawned = false
	boss_hp = 0
	boss_max_hp = 0
	boss_name = str(BOSSES[map_index].name)
	elapsed = 0
	spawn_timer = 2.8
	fire_timer = 0
	dash_timer = 0
	dash_left = 0
	shield_timer = 0
	shield_left = 0
	grace_left = 0
	grace_cooldown = 0
	volley_timer = 0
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
	var station_points: Array = district.pickup_points.duplicate()
	# The starting position is already a valid player spawn in every arena.
	station_points.append(player.position)
	for point: Vector3 in station_points:
		_create_med_station(point)
	ui.show_page("play")
	_notice("EARN 1,000 POINTS TO SUMMON THE BOSS", 4.0)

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
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if scoped != event.pressed:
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
	if enabled:
		yaw = player.rotation.y
		pitch = 0
		_face_nearest_bot()
		player.rotation.y = yaw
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
		transition = SCOPE_SWITCH_TIME
		if enabled and grace_cooldown <= 0:
			grace_left = SCOPE_GRACE
			grace_cooldown = SCOPE_GRACE_COOLDOWN
	scoped = enabled
	ui.refresh()
	avatar.visible = not enabled
	player.velocity = Vector3.ZERO
	dash_left = 0

func _face_nearest_bot() -> void:
	var eye := player.position + Vector3.UP * 1.54
	var best := SCOPE_ASSIST_RANGE
	for bot in bots:
		var aim: Vector3 = bot.body.position + Vector3.UP * 1.0 - eye
		var d := aim.length()
		if d > 0.1 and d < best:
			best = d
			yaw = atan2(-aim.x, -aim.z)
			pitch = clampf(asin(aim.y / d), -1.22, 1.22)

func _physics_process(delta: float) -> void:
	transition = maxf(0, transition - delta)
	if state != "play":
		if state == "defeat":
			defeat_time += delta
			Models.animate(avatar, "defeat", elapsed, minf(defeat_time / 0.46, 1.0), delta)
			elapsed += delta
		ui.refresh()
		return
	elapsed += delta
	fire_timer = maxf(0, fire_timer - delta)
	dash_timer = maxf(0, dash_timer - delta)
	shield_timer = maxf(0, shield_timer - delta)
	shield_left = maxf(0, shield_left - delta)
	grace_left = maxf(0, grace_left - delta)
	grace_cooldown = maxf(0, grace_cooldown - delta)
	volley_timer = maxf(0, volley_timer - delta)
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
	if boss_pending and not boss_spawned:
		_spawn_boss()
	elif not boss_spawned and spawn_timer <= 0 and bots.size() < 12:
		_spawn_bot()
		spawn_timer = maxf(1.25, 5.1 - elapsed * 0.038) * active_map.spawn_scale
	_update_bots(delta)
	if state != "play":
		return
	_update_bolts(delta)
	if state != "play":
		return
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
		animation = "aim"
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
	if scoped and fire_timer > 0:
		animation = "fire"
	Models.animate(avatar, animation, elapsed, fire_timer / 0.2 if animation == "fire" else minf(1.0, player.velocity.length() / 4.0), delta)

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
	if transition > 0 and not scoped:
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
	if fire_timer > 0:
		return
	fire_timer = 0.2
	var direction := -Basis.from_euler(Vector3(pitch, yaw, 0)).z
	var origin := player.position + Vector3.UP * 1.54
	_bolt(origin, direction, true)
	_burst(scope.to_global(Vector3(0.38, -0.29, -1.0)), CYAN, 4)

func _bolt(origin: Vector3, direction: Vector3, friendly: bool, damage: int = 0) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.095 if friendly else 0.15
	sphere.height = sphere.radius * 2
	var node := _mesh(sphere, CYAN if friendly else _enemy_tint())
	arena.add_child(node)
	node.position = origin
	node.look_at(origin + direction)
	node.scale.z = 3.5 if friendly else 1.6
	bolts.append({"node": node, "velocity": direction * (55.0 if friendly else active_map.projectile), "friendly": friendly, "life": 2.1, "damage": damage if damage > 0 else int(active_map.damage)})

func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))

func _spawn_bot(is_boss: bool = false) -> void:
	if not is_boss and (boss_pending or boss_spawned):
		return
	var points: Array = district.spawn_points.duplicate()
	points.shuffle()
	var chosen: Vector3 = points[0]
	var farthest := -INF
	for point in points:
		var distance := player.position.distance_to(point)
		if distance > 11.0 and not is_boss:
			chosen = point
			break
		if is_boss:
			# Prefer a distant spawn with separation from surviving enemies.
			for other in bots:
				distance -= maxf(0.0, 4.0 - Vector3(point).distance_to(other.body.position)) * 5.0
		if distance > farthest:
			chosen = point
			farthest = distance
	# Preserve the navigation footprint; extra boss height is visual and hittable.
	var body := _body(4, 1 | 2 | 4, 0.42, 2.35 if is_boss else 1.69)
	body.position = chosen
	var model := Roster.enemy(active_map.kind)
	body.add_child(model)
	var hp: int = boss_max_hp if is_boss else int(active_map.hp)
	if is_boss:
		model.scale = Vector3(1.35, 1.4, 1.35)
		var marker := Label3D.new()
		marker.text = boss_name.to_upper()
		marker.font_size = 48
		marker.pixel_size = 0.008
		marker.outline_size = 8
		marker.modulate = Color("#ffad73")
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		body.add_child(marker)
		marker.position.y = 2.65
	bots.append({"body": body, "model": model, "hp": hp, "boss": is_boss, "attack": rng.randf_range(0.6, 1.4), "route_time": 0.0, "route": PackedVector3Array(), "seen": false})

func _spawn_boss() -> void:
	if boss_spawned or not boss_pending or state != "play":
		return
	boss_pending = false
	boss_spawned = true
	boss_max_hp = int(BOSSES[map_index].hp)
	boss_hp = boss_max_hp
	_spawn_bot(true)
	_notice("BOSS ARRIVAL: " + boss_name.to_upper(), 4.0)

func _update_bots(delta: float) -> void:
	var ranged: bool = active_map.projectile > 0.0
	for bot in bots:
		var body: CharacterBody3D = bot.body
		var offset := player.position - body.position
		var dist := offset.length()
		var is_boss: bool = bot.boss
		var reach := float(active_map.reach) + (0.5 if is_boss else 0.0)
		var attack_damage := int(active_map.damage) + (6 if is_boss else 0)
		var eye := body.position + Vector3.UP * (1.65 if is_boss else 1.27)
		var sees := dist < 19 and _ray(eye, player.position + Vector3.UP * 1.08, 1).is_empty()
		if sees and not bot.seen:
			bot.attack = maxf(bot.attack, BOT_REACTION)
		bot.seen = sees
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
		var moving := (not sees or dist > reach) and step.length_squared() > 0.03
		body.velocity = step.normalized() * minf(4.1, float(active_map.speed) + elapsed * 0.009) if moving else Vector3.ZERO
		body.move_and_slide()
		if step.length_squared() > 0.01:
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-10 * delta))
		bot.attack -= delta
		if sees and dist <= (15.0 if ranged else reach) and bot.attack <= 0:
			if volley_timer > 0:
				bot.attack = rng.randf_range(0.1, 0.4)
			else:
				volley_timer = ENEMY_VOLLEY_GAP
				bot.attack = rng.randf_range(0.85, 1.45) if is_boss else rng.randf_range(1.25, 2.25)
				if ranged:
					_bolt(eye, (player.position + Vector3.UP * 1.08 - eye).normalized(), false, attack_damage)
				else:
					_burst(player.position + Vector3.UP * 0.9, active_map.accent, 5)
					_damage(attack_damage)
					if state != "play":
						return
		Models.animate(bot.model, "walk" if moving else "idle", elapsed, 0.7, delta)

func _update_bolts(delta: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var bolt := bolts[i]
		var node: Node3D = bolt.node
		var next: Vector3 = node.position + bolt.velocity * delta
		var hit := _ray(node.position, next, 1 | (4 if bolt.friendly else 2))
		bolt.life -= delta
		if not hit.is_empty():
			_burst(hit.position, CYAN if bolt.friendly else _enemy_tint(), 7)
			if bolt.friendly:
				_hit_bot(hit.collider)
			elif hit.collider == player and state == "play":
				_damage(int(bolt.damage))
		if bolt.life <= 0 or not hit.is_empty():
			node.queue_free()
			bolts.remove_at(i)
		else:
			node.position = next
		if state != "play":
			return

func _hit_bot(body: Object) -> void:
	if state != "play":
		return
	for i in range(bots.size()):
		var bot := bots[i]
		if bot.body != body:
			continue
		bot.hp -= 1
		if bot.boss:
			boss_hp = maxi(0, int(bot.hp))
		if bot.hp <= 0:
			var was_boss: bool = bot.boss
			score += BOSS_REWARD if was_boss else 100
			_burst(bot.body.position + Vector3.UP * 0.8, _enemy_tint(), 23)
			bot.body.queue_free()
			bots.remove_at(i)
			if was_boss:
				_win()
			elif score >= BOSS_UNLOCK_SCORE and not boss_spawned:
				boss_pending = true
		return

func _win() -> void:
	_set_scope(false)
	state = "victory"
	player.velocity = Vector3.ZERO
	shield.hide()
	ui.show_page("victory")

func _enemy_tint() -> Color:
	return PURPLE if active_map.kind == "robot" else active_map.accent

func _damage(amount: int = 12) -> void:
	if state != "play":
		return
	if shield_left > 0 or dash_left > 0 or grace_left > 0:
		return
	health = maxi(0, health - amount)
	damage_flash = 0.32
	if health == 0:
		_set_scope(false)
		defeat_time = 0.0
		state = "defeat"
		ui.show_page("defeat")

func _create_med_station(point: Vector3) -> void:
	var station := Node3D.new()
	arena.add_child(station)
	station.position = point
	var ring := TorusMesh.new()
	ring.inner_radius = 0.67
	ring.outer_radius = 0.86
	ring.rings = 16
	ring.ring_segments = 8
	var pad := _mesh(ring, MED_TINT)
	station.add_child(pad)
	pad.position.y = 0.13
	var beacon := Node3D.new()
	station.add_child(beacon)
	beacon.position.y = 0.85
	var vertical := _mesh(BoxMesh.new(), MED_TINT)
	vertical.scale = Vector3(0.23, 0.78, 0.20)
	beacon.add_child(vertical)
	var horizontal := _mesh(BoxMesh.new(), MED_TINT)
	horizontal.scale = Vector3(0.78, 0.23, 0.20)
	beacon.add_child(horizontal)
	var label := Label3D.new()
	label.text = "MED STATION"
	label.font_size = 36
	label.pixel_size = 0.009
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = MED_TINT
	station.add_child(label)
	label.position.y = 1.38
	pickups.append({"node": station, "beacon": beacon, "label": label, "pad": pad, "point": point, "delay": 0.0})

func _interact() -> void:
	var point := _cursor_offset() + player.position
	var nearest := INF
	var candidate: Dictionary = {}
	for item in pickups:
		var location: Vector3 = item.point
		var distance := location.distance_to(point)
		if distance < 2.0 and distance < nearest:
			nearest = distance
			candidate = item
	if not candidate.is_empty():
		_try_heal(candidate, true)

func _try_heal(item: Dictionary, announce: bool = false) -> bool:
	if state != "play" or scoped:
		return false
	if item.delay > 0:
		if announce:
			_notice("MED STATION RECHARGING", 1.5)
		return false
	if player.position.distance_to(item.point) > MED_RANGE:
		if announce:
			_notice("MOVE CLOSER TO THE MED STATION", 1.8)
		return false
	if player.position.distance_to(item.point) > 0.05 and not _ray(player.position + Vector3.UP, Vector3(item.point) + Vector3.UP, 1).is_empty():
		if announce:
			_notice("FIND A CLEAR PATH TO THE STATION", 1.8)
		return false
	if health >= 100:
		if announce:
			_notice("HEALTH FULL", 1.2)
		return false
	var recovered := mini(MED_HEAL, 100 - health)
	health += recovered
	item.delay = MED_COOLDOWN
	_burst(Vector3(item.point) + Vector3.UP * 0.7, MED_TINT, 12)
	_notice("HEALTH RESTORED +%d" % recovered, 2.0)
	return true

func _update_pickups(delta: float) -> void:
	var healed := false
	for item in pickups:
		item.delay = maxf(0, item.delay - delta)
		if not healed and health < 100 and not scoped:
			healed = _try_heal(item)
		var ready: bool = item.delay <= 0
		var beacon: Node3D = item.beacon
		var label: Label3D = item.label
		beacon.visible = ready
		beacon.rotation.y = elapsed * 1.2
		beacon.position.y = 0.85 + sin(elapsed * 2.8) * 0.09
		label.text = "MED STATION" if ready else "MED %ds" % ceili(item.delay)
		label.modulate = MED_TINT if ready else Color("#9da8ab")
		var pad_material := item.pad.material_override as StandardMaterial3D
		pad_material.emission_energy_multiplier = 0.9 if ready else 0.0

func nearest_med_status() -> String:
	if not is_instance_valid(player):
		return ""
	var nearest := INF
	for item in pickups:
		if item.delay <= 0:
			nearest = minf(nearest, player.position.distance_to(item.point))
	return "MED STATION  %dm" % roundi(nearest) if nearest < INF else "MED STATIONS RECHARGING"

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
	var splash_path := str(ProjectSettings.get_setting("application/boot_splash/image"))
	_expect(splash_path == "res://loading_apocalypse.png" and FileAccess.file_exists(splash_path)
		and ResourceLoader.exists(splash_path), "custom splash is available to boot and deployment")
	ui.show_page("controls")
	_expect(ui.page == "controls", "controls page")
	ui.show_page("settings")
	_expect(ui.page == "settings", "settings page")
	ui.show_page("menu")
	await get_tree().process_frame
	await get_tree().process_frame
	_click_button("Play")
	_expect(ui.page == "characters" and Roster.CHARACTERS.size() == 10, "Play opens the ten-character roster")
	await get_tree().process_frame
	for index in Roster.CHARACTERS.size():
		var entry: Dictionary = Roster.CHARACTERS[index]
		_click_button("%s\n%s" % [entry.name, entry.role])
		_expect(character_index == index and ui.menu.get_child(0).region_label.text == entry.region,
			"select and show home region for " + str(entry.name))
	_click_button("Choose map")
	_expect(ui.page == "maps", "character screen opens map selection")
	await get_tree().process_frame
	for index in MAPS.size():
		var entry: Dictionary = MAPS[index]
		_click_button("%s\n%s" % [entry.name, entry.faction])
		_expect(map_index == index, "select map " + str(entry.name))
	_click_button("Back")
	_expect(ui.page == "characters" and character_index == 9, "Back retains the chosen character")
	await get_tree().process_frame
	var first: Dictionary = Roster.CHARACTERS[0]
	_click_button("%s\n%s" % [first.name, first.role])
	_click_button("Choose map")
	await get_tree().process_frame
	_expect(map_index == 3, "returning to maps retains the chosen map")
	_click_button("%s\n%s" % [MAPS[0].name, MAPS[0].faction])
	_click_button("Deploy")
	_expect(ui.page == "loading" and state == "loading", "deploy enters loading page")
	for attempt in 120:
		if state == "play":
			break
		await get_tree().process_frame
	_expect(ui.page == "play" and state == "play", "loading completes in gameplay")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect(health == 100 and not scoped and overhead.current, "new run and overhead camera")
	var dressing := district.get_node_or_null("RenaissanceDressing")
	_expect(is_instance_valid(dressing), "Digital District has Renaissance dressing")
	if is_instance_valid(dressing):
		_expect(dressing.get_child_count() == 2 and dressing.get_node_or_null("WindblownOvergrowth") is MeshInstance3D
			and dressing.get_node_or_null("FoldedStreetLitter") is MeshInstance3D, "dressing is batched into two meshes")
		_expect(dressing.find_children("*", "CollisionObject3D", true, false).is_empty(), "dressing does not change collision")
	else:
		_expect(false, "dressing is batched into two meshes")
		_expect(false, "dressing does not change collision")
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
	for index in Roster.CHARACTERS.size():
		var fixture := Roster.character(index)
		Models.animate(fixture, "idle", 0.0, 0.0)
		var arm := fixture.get_node("Body/ArmR") as Node3D
		var before := arm.rotation.x
		Models.animate(fixture, "aim", 0.0, 0.0, 1.0 / 60.0)
		var blended := arm.rotation.x
		Models.animate(fixture, "aim", 0.0, 0.0)
		var target := arm.rotation.x
		_expect(absf(blended - before) > 0.001 and absf(blended - target) > 0.001,
			"aim pose blends for " + str(Roster.CHARACTERS[index].name))
		Models.animate(fixture, "walk", 0.0, 1.0, 1.0 / 60.0)
		var phase := float(fixture.get_meta("gait_phase"))
		Models.animate(fixture, "run", 100.0, 1.0, 1.0 / 60.0)
		_expect(is_equal_approx(float(fixture.get_meta("gait_phase")), fposmod(phase + 13.0 / 60.0, TAU)),
			"walk/run phase continuity for " + str(Roster.CHARACTERS[index].name))
		fixture.free()
	_spawn_bot()
	var bot: CharacterBody3D = bots[0].body
	_hit_bot(bot)
	_hit_bot(bot)
	_expect(score == 100 and bots.is_empty(), "robot defeat awards score")
	shield_left = 0
	grace_left = 0
	_damage()
	_expect(health == 88, "unshielded damage")
	for item in pickups:
		item.delay = MED_COOLDOWN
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
	for index in range(1, MAPS.size()):
		character_index = index
		map_index = index
		start()
		await get_tree().physics_frame
		_spawn_bot()
		_expect(loaded_map_index == index and active_map.kind == MAPS[index].kind
			and district.spawn_points.size() > 0 and not pickups.is_empty()
			and bots[0].hp == active_map.hp and is_instance_valid(avatar), "deploy and spawn " + str(active_map.faction))
		_expect(district.get_node_or_null("RenaissanceDressing") == null, "other arena unaffected: " + str(active_map.name))
	# Exercise the full finite run on all four maps, without relying on manual aim.
	for index in MAPS.size():
		map_index = index
		start()
		await get_tree().physics_frame
		var station: Dictionary = pickups.back()
		player.position = station.point
		health = 50
		_update_pickups(0.0)
		_expect(health == 86 and station.delay > 0.0, "automatic healing: " + str(active_map.name))
		_update_pickups(0.0)
		_expect(health == 86, "med cooldown prevents repeated heal: " + str(active_map.name))
		_update_pickups(MED_COOLDOWN)
		_expect(health == 100, "med recharges and caps health: " + str(active_map.name))
		_expect(not boss_spawned and not boss_pending, "boss starts locked: " + str(active_map.name))
		for kill in range(10):
			_spawn_bot()
			var target_body: CharacterBody3D = bots.back().body
			for hit in range(int(active_map.hp)):
				_hit_bot(target_body)
		_expect(score == BOSS_UNLOCK_SCORE and boss_pending and not boss_spawned, "ten kills unlock boss: " + str(active_map.name))
		_spawn_boss()
		_spawn_boss()
		_spawn_bot()
		_expect(bots.size() == 1 and boss_spawned and boss_hp == boss_max_hp, "one boss and no new minions: " + str(active_map.name))
		var boss_body: CharacterBody3D = bots[0].body
		_hit_bot(boss_body)
		_expect(boss_hp == boss_max_hp - 1 and state == "play", "boss health decreases: " + str(active_map.name))
		for hit in range(boss_max_hp - 1):
			_hit_bot(boss_body)
		_expect(state == "victory" and ui.page == "victory" and score == BOSS_UNLOCK_SCORE + BOSS_REWARD and not scoped, "boss defeat ends run: " + str(active_map.name))
		start()
		_expect(state == "play" and score == 0 and not boss_spawned and not boss_pending and boss_hp == 0, "restart clears boss progression: " + str(active_map.name))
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
