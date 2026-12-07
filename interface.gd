extends CanvasLayer

const Selection = preload("res://selection.gd")
const LoadingScreen = preload("res://loading_screen.gd")
const INK = Color("#08090d")
const PANEL = Color("#11151f")
const CYAN = Color("#00e5ff")
const LILAC = Color("#a78bfa")
const WHITE = Color("#f5f7fa")
const MUTED = Color("#a4aec0")
const SAVE_PATH = "user://settings.cfg"

var game: Node
var root: Control
var menu: Control
var hud: Control
var overlay: ColorRect
var pause_button: Button
var reticle: Control
var health_text: Label
var hp_bar: ProgressBar
var score_text: Label
var status_text: Label
var location_text: Label
var ability_text: Label
var ability_bar: ProgressBar
var notice_text: Label
var mission_text: Label
var mission_bar: ProgressBar
var med_text: Label
var page := "menu"
var settings_back := "menu"
var settings := ConfigFile.new()
var resolution_index := 1
var graphics := 1
var full := false
var dimensions := [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

class ScopeMarks extends Control:
	var shield_on := false
	func _draw() -> void:
		var middle := size * 0.5
		var tint := Color("#00e5ff")
		for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(middle + axis * 7, middle + axis * 19, tint, 1.5, true)
		draw_circle(middle, 1.25, Color.WHITE)
		draw_arc(middle, 30, 0, TAU, 48, Color(0.0, 0.9, 1.0, 0.23), 1.0, true)
		if shield_on:
			draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Color(0.0, 0.9, 1.0, 0.64), false, 4)

func setup(controller: Node) -> void:
	game = controller
	layer = 5
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings.load(SAVE_PATH)
	game.look_sensitivity = clampf(float(settings.get_value("mouse", "look", 1.0)), 0.2, 2.5)
	game.move_sensitivity = clampf(float(settings.get_value("mouse", "move", 1.0)), 0.4, 2.5)
	game.dead_zone = clampf(float(settings.get_value("mouse", "dead_zone", 0.7)), 0.2, 2.0)
	resolution_index = clampi(int(settings.get_value("display", "resolution", 1)), 0, dimensions.size() - 1)
	graphics = clampi(int(settings.get_value("display", "graphics", 1)), 0, 1)
	full = bool(settings.get_value("display", "fullscreen", false))
	_apply_graphics()
	if DisplayServer.get_name() != "headless" and settings.has_section("display"):
		_apply_window()
	_build_hud()
	show_page("menu")

func _style(color: Color, line: Color, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = line
	box.set_border_width_all(width)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func _label(value: String, px: int, color: Color = WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", px)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(title: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 42
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", INK if primary else WHITE)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_stylebox_override("normal", _style(CYAN if primary else PANEL, CYAN if primary else Color("#344255")))
	button.add_theme_stylebox_override("hover", _style(Color("#91f4ff"), CYAN))
	button.add_theme_stylebox_override("pressed", _style(LILAC, LILAC))
	button.pressed.connect(action)
	return button

func _pin(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func _panel(parent: Control, anchor: Vector2, rect: Rect2) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _style(Color(0.031, 0.042, 0.065, 0.9), Color("#344255")))
	parent.add_child(frame)
	_pin(frame, anchor, rect)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(content)
	return content

func _progress(maximum: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 5
	bar.show_percentage = false
	bar.max_value = maximum
	var base := StyleBoxFlat.new()
	base.bg_color = Color("#273248")
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", base)
	bar.add_theme_stylebox_override("fill", fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vital := _panel(hud, Vector2.ZERO, Rect2(23, 23, 220, 95))
	health_text = _label("", 16, CYAN)
	vital.add_child(health_text)
	hp_bar = _progress(100, CYAN)
	vital.add_child(hp_bar)
	score_text = _label("", 22)
	vital.add_child(score_text)
	var mode := _panel(hud, Vector2(0.5, 0), Rect2(-171, 23, 342, 62))
	location_text = _label("", 13, CYAN)
	location_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode.add_child(location_text)
	status_text = _label("", 16)
	status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode.add_child(status_text)
	var mission := _panel(hud, Vector2(0.5, 0), Rect2(-195, 100, 390, 66))
	mission_text = _label("", 16, Color("#ffbc84"))
	mission_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission.add_child(mission_text)
	mission_bar = _progress(1.0, Color("#ffbc84"))
	mission.add_child(mission_bar)
	med_text = _label("", 15, Color("#80f6a4"))
	hud.add_child(med_text)
	_pin(med_text, Vector2(1, 1), Rect2(-310, -72, 287, 32))
	med_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pause_button = _button("Pause", game.pause_game)
	hud.add_child(pause_button)
	_pin(pause_button, Vector2(1, 0), Rect2(-122, 23, 99, 42))
	var abilities := _panel(hud, Vector2(0, 1), Rect2(23, -86, 245, 63))
	ability_text = _label("", 15, LILAC)
	abilities.add_child(ability_text)
	ability_bar = _progress(1, LILAC)
	abilities.add_child(ability_bar)
	notice_text = _label("", 17, CYAN)
	notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(notice_text)
	_pin(notice_text, Vector2(0.5, 1), Rect2(-220, -60, 440, 36))
	reticle = ScopeMarks.new()
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func blocks_movement() -> bool:
	return pause_button.visible and pause_button.get_global_rect().grow(9).has_point(root.get_global_mouse_position())

func refresh() -> void:
	if page != "play":
		return
	health_text.text = "VITALS   %03d / 100" % game.health
	hp_bar.value = game.health
	score_text.text = "%06d  SCORE" % game.score
	if game.boss_spawned:
		mission_text.text = "%s  ·  %d/%d" % [game.boss_name.to_upper(), game.boss_hp, game.boss_max_hp]
		mission_bar.value = float(game.boss_hp) / maxf(1.0, float(game.boss_max_hp))
	elif game.boss_pending:
		mission_text.text = "BOSS INCOMING"
		mission_bar.value = 1.0
	else:
		mission_text.text = "SUMMON BOSS  ·  %d / %d" % [game.score, game.BOSS_UNLOCK_SCORE]
		mission_bar.value = clampf(float(game.score) / float(game.BOSS_UNLOCK_SCORE), 0.0, 1.0)
	med_text.text = game.nearest_med_status()
	var zoom: float = 70.0 / game.scope.fov if game.scoped else 19.0 / game.overhead.size
	status_text.text = "%s   /   %.1f×" % ["3D SCOPE" if game.scoped else "2D EXPLORATION", zoom]
	var cooldown: float = game.shield_timer if game.scoped else game.dash_timer
	var maximum := 7.0 if game.scoped else 2.8
	ability_bar.value = 1.0 - cooldown / maximum
	ability_text.text = "%s   %s" % ["SHIELD" if game.scoped else "DASH", "%.1fs" % cooldown if cooldown > 0 else "READY"]
	reticle.visible = game.scoped
	reticle.shield_on = game.shield_left > 0
	reticle.queue_redraw()
	pause_button.text = "Release RMB" if game.scoped else "Pause"
	pause_button.disabled = game.scoped
	notice_text.text = game.feedback if game.feedback_time > 0 else ""
	# No synchronous GPU readback on RMB transitions.
	var flash: float = clampf(game.transition / 0.07, 0.0, 1.0)
	var damage: float = game.damage_flash / 0.32
	overlay.color = Color(0.82, 0.1, 0.35, damage * 0.24) if damage > flash else Color(0.11, 0.65, 0.88, flash * 0.25)

func show_page(name: String) -> void:
	page = name
	hud.visible = name == "play"
	if is_instance_valid(menu):
		root.remove_child(menu)
		menu.queue_free()
		menu = null
	if name == "play":
		location_text.text = game.active_map.name
		location_text.add_theme_color_override("font_color", game.active_map.accent)
		return
	menu = Control.new()
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if name == "loading":
		var loading := LoadingScreen.new()
		menu.add_child(loading)
		loading.setup(game.MAPS[game.map_index].name)
		return
	if name == "characters" or name == "maps":
		var selection := Selection.new()
		menu.add_child(selection)
		selection.setup(self, name == "characters")
		return
	var scrim := ColorRect.new()
	scrim.color = Color(0.025, 0.03, 0.058, 0.68 if name == "menu" else 0.8)
	menu.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var width := 480.0 if name == "controls" or name == "settings" else 412.0
	var height := 574.0 if name == "settings" else 485.0 if name == "controls" else 365.0
	var content := _panel(menu, Vector2(0.5, 0.5), Rect2(-width / 2, -height / 2, width, height))
	content.add_theme_constant_override("separation", 9)
	match name:
		"menu":
			var logo := TextureRect.new()
			logo.texture = load("res://logo.svg")
			logo.custom_minimum_size.y = 71
			logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(logo)
			var tagline := _label("One Mouse. Two Dimensions.", 17, MUTED)
			tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(tagline)
			content.add_child(_button("Play", func(): show_page("characters"), true))
			content.add_child(_button("Controls", func(): show_page("controls")))
			content.add_child(_button("Settings", func(): _open_settings("menu")))
			content.add_child(_button("Exit", func(): get_tree().quit()))
		"pause":
			content.add_child(_label("Paused", 35))
			content.add_child(_button("Resume", game.resume_game, true))
			content.add_child(_button("Restart", game.start))
			content.add_child(_button("Settings", func(): _open_settings("pause")))
			content.add_child(_button("Main menu", game.main_menu))
			content.add_child(_button("Exit game", func(): get_tree().quit()))
		"victory":
			content.add_child(_label("MISSION COMPLETE", 30, Color("#80f6a4")))
			content.add_child(_label(game.boss_name + " defeated", 19, WHITE))
			content.add_child(_label("%06d score  /  %02d:%02d" % [game.score, int(game.elapsed) / 60, int(game.elapsed) % 60], 20, CYAN))
			content.add_child(_button("Play again", game.start, true))
			content.add_child(_button("Choose arena", func(): show_page("maps")))
			content.add_child(_button("Main menu", game.main_menu))
			content.add_child(_button("Exit game", func(): get_tree().quit()))
		"defeat":
			content.add_child(_label("Signal lost", 38))
			content.add_child(_label("%06d score" % game.score, 22, CYAN))
			content.add_child(_button("Restart", game.start, true))
			content.add_child(_button("Main menu", game.main_menu))
			content.add_child(_button("Exit game", func(): get_tree().quit()))
		"controls":
			content.add_child(_label("Controls", 34))
			for line in ["Move the cursor to walk or run", "Hold right-click to aim in 3D", "Release right-click to return to 2D", "Left-click to interact or fire", "Approach green med stations in 2D to heal", "Earn 1,000 points, then defeat the boss", "Scroll to change zoom", "Middle-click to dash or shield", "Click Pause in 2D, or use Mouse Back"]:
				content.add_child(_label(line, 18, MUTED))
			content.add_child(_button("Back", func(): show_page("menu"), true))
		"settings":
			_build_settings(content)

func _open_settings(back: String) -> void:
	settings_back = back
	show_page("settings")

func _slider(parent: VBoxContainer, title: String, low: float, high: float, current: float, action: Callable) -> void:
	var label := _label("%s   %.2f" % [title, current], 17, MUTED)
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = current
	slider.custom_minimum_size.y = 20
	slider.value_changed.connect(func(value: float):
		label.text = "%s   %.2f" % [title, value]
		action.call(value))
	parent.add_child(slider)

func _select(parent: VBoxContainer, title: String, options: Array, selected: int, action: Callable) -> void:
	parent.add_child(_label(title, 16, MUTED))
	var option := OptionButton.new()
	option.custom_minimum_size.y = 34
	for value in options:
		option.add_item(value)
	option.select(selected)
	option.item_selected.connect(action)
	parent.add_child(option)

func _build_settings(content: VBoxContainer) -> void:
	content.add_child(_label("Settings", 34))
	_slider(content, "Mouse sensitivity", 0.2, 2.5, game.look_sensitivity, func(value): game.look_sensitivity = value)
	_slider(content, "Movement sensitivity", 0.4, 2.5, game.move_sensitivity, func(value): game.move_sensitivity = value)
	_slider(content, "Movement dead zone", 0.2, 2.0, game.dead_zone, func(value): game.dead_zone = value)
	_select(content, "Graphics quality", ["Performance", "Quality"], graphics, func(index):
		graphics = index
		_apply_graphics())
	_select(content, "Window resolution", ["1024 × 576", "1280 × 720", "1600 × 900", "1920 × 1080"], resolution_index, func(index):
		resolution_index = index
		_apply_window())
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = full
	fullscreen.toggled.connect(func(enabled):
		full = enabled
		_apply_window())
	content.add_child(fullscreen)
	content.add_child(_button("Done", func():
		_save_settings()
		show_page(settings_back), true))

func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	window.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
	if not full:
		var area := DisplayServer.screen_get_usable_rect()
		window.size = dimensions[resolution_index].min(area.size)
		window.position = area.position + (area.size - window.size) / 2

func _apply_graphics() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X if graphics == 1 else Viewport.MSAA_DISABLED
	for light in get_tree().get_nodes_in_group("district_shadows"):
		light.shadow_enabled = graphics == 1

func _save_settings() -> void:
	settings.set_value("mouse", "look", game.look_sensitivity)
	settings.set_value("mouse", "move", game.move_sensitivity)
	settings.set_value("mouse", "dead_zone", game.dead_zone)
	settings.set_value("display", "graphics", graphics)
	settings.set_value("display", "resolution", resolution_index)
	settings.set_value("display", "fullscreen", full)
	settings.save(SAVE_PATH)
