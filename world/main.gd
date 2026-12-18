extends Node2D
## Draws the meadow, the farm map, and each building screen.

var layer: CanvasLayer
var treats_label: Label
var hint_label: Label
var toast_label: Label
var deeds_panel: Panel
var buildings_panel: Panel
var intro_panel: Panel
var note_panel: Panel
var deed_list: VBoxContainer
var building_list: VBoxContainer
var spa_panel: Panel
var spa_list: VBoxContainer
var place_panel: Panel
var place_body: VBoxContainer
var back_button: Button
var rail_button: Button
var garden_button: Button
var train_panel: Panel
var train_list: VBoxContainer
var arena_panel: Panel
var arena_list: VBoxContainer
var retreat_button: Button
var _refresh_queued := false
var tex_field: Texture2D = preload("res://art/regions/field.jpg")
var tex_farm: Texture2D = preload("res://art/regions/farm.jpg")
var tex_mine: Texture2D = preload("res://art/regions/mine.jpg")
var tex_stair: Texture2D = preload("res://art/regions/stair.jpg")
var tex_forest: Texture2D = preload("res://art/regions/forest.jpg")
var tex_arena: Texture2D = preload("res://art/regions/arena.jpg")
var tex_portal: Texture2D = preload("res://art/regions/portal.jpg")
var tex_train: Texture2D = preload("res://art/regions/train.jpg")
var tex_garden: Texture2D = preload("res://art/regions/garden.jpg")

func _ready() -> void:
	_build_ui()
	Game.changed.connect(_refresh)
	_refresh()

func _process(_delta: float) -> void:
	queue_redraw()
	if toast_label:
		toast_label.visible = Game.toast_left > 0.0
		toast_label.text = Game.toast

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Game.click_world(get_global_mouse_position())

func _draw() -> void:
	if Game.save.is_empty():
		return
	var scene: String = Game.scene_id
	if scene == "field":
		_draw_field()
	elif scene == "farm":
		_draw_farm()
	elif scene == "spa":
		_draw_spa()
	elif scene == "mine":
		_paint(tex_mine)
		_draw_outing("Mine", "Shallow stone. No relics yet.")
	elif scene == "stair":
		_paint(tex_stair)
		_draw_outing("Stair", "Almost no stardust until a pet has trained.")
	elif scene == "forest":
		_paint(tex_forest)
		_draw_outing("Forest", "Thin branches. No relics yet.")
	elif scene == "arena":
		_paint(tex_arena)
		_draw_rail()
		if Game.battle_running():
			_draw_battle()
	elif scene == "portal":
		_paint(tex_portal)
		_draw_portal_tags()
	elif scene == "train":
		_paint(tex_train)
		_draw_drill()
	elif scene == "garden":
		_paint(tex_garden)
		_draw_plots()
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("241e14"))

func _paint(tex: Texture2D) -> void:
	draw_texture_rect(tex, Rect2(0, 0, 1280, 720), false)

func _draw_field() -> void:
	_paint(tex_field)
	_draw_rustle()
	if int(Game.save.get("tutorial_step", 0)) >= 4:
		draw_rect(Rect2(500, 16, 280, 48), Color(0.2, 0.16, 0.1, 0.82))
		draw_string(ThemeDB.fallback_font, Vector2(560, 48), "To the farm", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4efe2"))
	for animal in Game.alive:
		if not animal["alive"]:
			continue
		var pos := Vector2(float(animal["x"]), float(animal["y"]))
		_draw_creature(pos, int(animal["color"]), 2.0)
		if int(animal["need"]) > 1:
			draw_string(ThemeDB.fallback_font, pos + Vector2(-16, -36), "%d" % (int(animal["need"]) - int(animal["clicks"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4efe2"))

func _draw_extra_bushes() -> void:
	for index in [4, 5]:
		var tuft: Vector2 = Game._tuft_pos(index)
		draw_circle(tuft + Vector2(0, 6), 28, Color("3f6a3a"))
		draw_circle(tuft + Vector2(0, -4), 22, Color("6d9a52"))

func _draw_rustle() -> void:
	var wobble: float = 7.0 if int(Time.get_ticks_msec() / 90) % 2 == 0 else -7.0
	for item in Game.rustle:
		var row: Dictionary = item
		var tuft: Vector2 = Game._tuft_pos(int(row["tuft"]))
		for blade in range(-2, 3):
			draw_line(tuft + Vector2(blade * 8, 10), tuft + Vector2(blade * 8 + wobble, -26), Color("dfe8b0"), 3.0)

func _draw_farm() -> void:
	_paint(tex_farm)
	_draw_sway()
	for gate in Game.farm_gates():
		var row: Dictionary = gate
		var area: Rect2 = row["rect"]
		draw_string(ThemeDB.fallback_font, area.position + Vector2(10, 28), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.15, 0.1, 0.06, 0.85))
		draw_string(ThemeDB.fallback_font, area.position + Vector2(8, 26), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		var rect: Rect2 = Game.building_rect(i)
		var built: bool = int(Game.save["buildings"][i]) > 0
		_draw_pixel_building(i, rect, built)
		var building: Dictionary = buildings[i]
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, rect.size.y - 6), "%s %d" % [str(building["short"]), int(Game.save["buildings"][i])], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2a2118"))

func _draw_pixel_building(index: int, rect: Rect2, built: bool) -> void:
	var p := rect.position
	var w := rect.size.x
	var fade := 1.0 if built else 0.45
	var wall := Color(0.77, 0.63, 0.45).lerp(Color(0.55, 0.58, 0.5), 1.0 - fade)
	var roof := Color(0.55, 0.32, 0.24).lerp(Color(0.4, 0.4, 0.38), 1.0 - fade)
	var ground := p.y + rect.size.y - 18.0
	if index == 3:
		draw_rect(Rect2(p.x + 18, ground - 36, 18, 40), wall)
		draw_rect(Rect2(p.x + w - 40, ground - 36, 18, 40), wall)
		draw_rect(Rect2(p.x + 14, ground - 44, w - 28, 12), Color("cfc3a4"))
		return
	if index == 6:
		draw_circle(Vector2(p.x + w * 0.5, ground - 16), 28, wall)
		draw_circle(Vector2(p.x + w * 0.5, ground - 28), 16, Color("9fd0c8") if built else wall)
		return
	draw_rect(Rect2(p.x + 16, ground - 34, w - 32, 36), wall)
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x + 8, ground - 32),
		Vector2(p.x + w * 0.5, ground - 58),
		Vector2(p.x + w - 8, ground - 32),
	]), roof)
	if index == 1:
		draw_rect(Rect2(p.x + w - 40, ground - 70, 12, 28), Color("6d6258"))
		if built:
			draw_circle(Vector2(p.x + w - 34, ground - 76), 4, Color("d9d2c8"))
	elif index == 2:
		draw_rect(Rect2(p.x + 20, ground - 40, w - 40, 8), Color("c4564a"))
	elif index == 4:
		draw_circle(Vector2(p.x + w * 0.5, ground - 16), 8, Color("8ec8d8"))
	elif index == 5:
		var spin := 16.0 if int(Time.get_ticks_msec() / 420) % 2 == 0 else -16.0
		var hub := Vector2(p.x + w * 0.72, ground - 48)
		draw_line(Vector2(p.x + w * 0.72, ground), hub, Color("8a6238"), 3.0)
		draw_line(hub, hub + Vector2(spin, -10), Color("f0e2c4"), 3.0)
		draw_line(hub, hub + Vector2(-spin, 8), Color("f0e2c4"), 3.0)
	draw_rect(Rect2(p.x + w * 0.45, ground - 16, 12, 16), Color("5c3b28"))

func _draw_plots() -> void:
	for i in range(4):
		var rect: Rect2 = Game.plot_rect(i)
		draw_rect(rect, Color(0.42, 0.3, 0.16, 0.82))
		draw_rect(Rect2(rect.position + Vector2(10, 10), rect.size - Vector2(20, 20)), Color(0.25, 0.4, 0.18, 0.9))
		draw_multiline_string(ThemeDB.fallback_font, rect.position + Vector2(18, 36), Game.plot_label(i), HORIZONTAL_ALIGNMENT_LEFT, 170, 22, 4, Color("f4efe2"))

func _draw_outing(title: String, line: String) -> void:
	draw_rect(Rect2(360, 80, 560, 90), Color(0.1, 0.1, 0.08, 0.55))
	draw_string(ThemeDB.fallback_font, Vector2(380, 114), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(380, 148), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4efe2"))

func _draw_battle() -> void:
	draw_rect(Rect2(40, 120, 1200, 500), Color(0.08, 0.1, 0.08, 0.72))
	var battle: Dictionary = Game.save["battle"]
	var party: Array = battle["party"]
	var hp: Array = battle["pet_hp"]
	var mx: Array = battle["pet_max"]
	for i in range(party.size()):
		if i >= hp.size() or i >= mx.size():
			break
		var col: int = i % 3
		var row: int = int(float(i) / 3.0)
		var spot := Vector2(90.0 + float(col) * 170.0, 200.0 + float(row) * 200.0)
		var pet_id: int = int(party[i])
		if pet_id >= 0 and pet_id < Game.creatures.size():
			var creature: Dictionary = Game.creatures[pet_id]
			_draw_creature(spot, int(creature["color"]), 3.0)
			draw_string(ThemeDB.fallback_font, spot + Vector2(-40, 36), str(creature["name"]).substr(0, 12), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4efe2"))
			draw_string(ThemeDB.fallback_font, spot + Vector2(-40, 56), "Lv %d" % Game.pet_level(pet_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4efe2"))
		_hp_bar(spot + Vector2(-46, 68), int(hp[i]), int(mx[i]))
	var enemy: Dictionary = Game._enemy(int(battle.get("tier", 1)))
	var foe := Vector2(980, 300)
	draw_rect(Rect2(foe + Vector2(-28, -10), Vector2(56, 40)), Color("8a6238"))
	draw_circle(foe + Vector2(0, -28), 16, Color("c4a574"))
	draw_line(foe + Vector2(-20, -8), foe + Vector2(-70, -36), Color("6b4a2a"), 4.0)
	draw_circle(foe + Vector2(34, 0), 16, Color("b9a07a"))
	draw_string(ThemeDB.fallback_font, foe + Vector2(-70, 56), str(enemy["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f4efe2"))
	_hp_bar(foe + Vector2(-60, 70), int(battle.get("enemy_hp", 0)), int(battle.get("enemy_max", 1)))
	var mode := "Active" if str(battle.get("mode", "")) == "active" else "Passive"
	draw_string(ThemeDB.fallback_font, Vector2(520, 160), mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("f4efe2"))

func _hp_bar(pos: Vector2, current: int, maximum: int) -> void:
	var cap: int = maxi(1, maximum)
	var shown: int = maxi(0, current)
	draw_rect(Rect2(pos, Vector2(110, 14)), Color(0.05, 0.05, 0.05))
	draw_rect(Rect2(pos, Vector2(110.0 * clampf(float(shown) / float(cap), 0.0, 1.0), 14)), Color("6dbf6a") if shown > 0 else Color("8a3a32"))
	draw_string(ThemeDB.fallback_font, pos + Vector2(0, -4), "%d/%d" % [shown, cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4efe2"))

func _draw_drill() -> void:
	if Game.train_id < 0 or Game.train_id >= Game.creatures.size():
		draw_string(ThemeDB.fallback_font, Vector2(180, 250), "Dummy", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
		return
	var hop := 10.0 if int(Time.get_ticks_msec() / 140) % 2 == 0 else 0.0
	var creature: Dictionary = Game.creatures[Game.train_id]
	_draw_creature(Vector2(250, 390 - hop), int(creature["color"]), 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(160, 250), "Earning treats", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4efe2"))

func _draw_sway() -> void:
	var frame: int = int(Time.get_ticks_msec() / 420) % 2
	var lean: float = -4.0 if frame == 0 else 4.0
	for i in range(10):
		var base := Vector2(90.0 + float(i) * 120.0, 690.0)
		draw_line(base, base + Vector2(lean, -16), Color(0.55, 0.72, 0.4, 0.85), 3.0)
		var high := Vector2(140.0 + float(i) * 110.0, 120.0)
		draw_line(high, high + Vector2(lean, -14), Color(0.62, 0.78, 0.46, 0.55), 2.0)

func _draw_rail() -> void:
	var level: int = int(Game.save.get("arena_rail", 0))
	if level <= 0:
		return
	var color := Color("8a6238")
	var thick: float = 6.0
	if level == 2:
		color = Color("9aa3a8")
		thick = 8.0
	elif level >= 3:
		color = Color("5d646c")
		thick = 10.0
	var lift: float = 18.0 * float(level)
	draw_rect(Rect2(250, 250 - lift, 780, thick), color)
	draw_rect(Rect2(250, 470, 780, thick), color)
	draw_rect(Rect2(250, 250 - lift, thick, 220 + lift), color)
	draw_rect(Rect2(1030 - thick, 250 - lift, thick, 220 + lift), color)

func _draw_portal_tags() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(280, 250), "Portal", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(560, 250), "Evolve", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(860, 250), "Later", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))

func _draw_extra_plots() -> void:
	if int(Game.save.get("garden_plots", 1)) < 2:
		return
	for i in range(3):
		var plot := Rect2(760, 220 + i * 110, 280, 80)
		draw_rect(plot, Color("6a5336"))
		draw_rect(Rect2(plot.position + Vector2(12, 16), Vector2(plot.size.x - 24, plot.size.y - 28)), Color("3f6a32"))

func _edge_sign(pos: Vector2, text: String) -> void:
	draw_string(ThemeDB.fallback_font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.1, 0.08, 0.05, 0.8))
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))

func _draw_spa() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("243428"))
	draw_string(ThemeDB.fallback_font, Vector2(760, 70), "Beds", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("f4efe2"))
	for i in range(6):
		var pet: int = Game.bed_pet(i)
		var open_bed: bool = i < Game.bed_count()
		if pet < 0 and not open_bed:
			continue
		var spot := Vector2(860, 120 + i * 90)
		draw_rect(Rect2(spot + Vector2(-20, 10), Vector2(220, 36)), Color("6a4a32"))
		if pet >= 0 and pet < Game.creatures.size():
			var creature: Dictionary = Game.creatures[pet]
			_draw_creature(spot + Vector2(40, 8), int(creature["color"]), 2.0)
			var left: int = Game.seconds_left(pet)
			draw_string(ThemeDB.fallback_font, spot + Vector2(-10, -28), _clock(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f6e27a"))
			draw_string(ThemeDB.fallback_font, spot + Vector2(80, 4), str(creature["name"]).substr(0, 18), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4efe2"))
		else:
			draw_string(ThemeDB.fallback_font, spot + Vector2(20, 8), "Empty bed", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("c8b89a"))

func _map_label(pos: Vector2, text: String) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("d7c7a1"))

func _draw_creature(pos: Vector2, color_index: int, scale: float) -> void:
	var color := Game.color_of(color_index)
	draw_rect(Rect2(pos + Vector2(-8, -6) * scale, Vector2(16, 12) * scale), color)
	draw_rect(Rect2(pos + Vector2(-8, -10) * scale, Vector2(4, 4) * scale), color)
	draw_rect(Rect2(pos + Vector2(4, -10) * scale, Vector2(4, 4) * scale), color)
	draw_rect(Rect2(pos + Vector2(6, -2) * scale, Vector2(6, 3) * scale), color.darkened(0.2))

func _clock(seconds: int) -> String:
	var mins: int = seconds / 60
	var secs: int = seconds % 60
	return "%d:%02d" % [mins, secs]

func _build_ui() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	treats_label = _label(Vector2(16, 8), 1100, 24)
	hint_label = _label(Vector2(16, 48), 900, 22)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.size = Vector2(900, 64)
	toast_label = _label(Vector2(16, 600), 700, 24)
	_button("Deeds", Vector2(860, 648), Vector2(180, 56), _toggle_deeds)
	_button("Buildings", Vector2(1060, 648), Vector2(190, 56), _toggle_buildings)
	deeds_panel = _panel(Vector2(40, 90), Vector2(820, 540))
	buildings_panel = _panel(Vector2(360, 90), Vector2(860, 540))
	deed_list = _list_in(deeds_panel, "Deeds")
	building_list = _list_in(buildings_panel, "Buildings")
	intro_panel = _card(Vector2(180, 140), Vector2(920, 400), "The field", "Animals step out of the grass. Catch them, take them to the farm, and care for them in the Health Spa until they feel better. Deeds pay a reward when you claim them. That is how the rest of the land opens.", "Okay", Game.dismiss_intro)
	note_panel = _card(Vector2(180, 160), Vector2(920, 360), "The meadow is open", "The field and the farm stay open. Click a building to go inside. The garden, training, arena, and portal open from the edges of the farm as you go. The other places are still locked on purpose.", "Explore", Game.finish_opening_note)
	spa_panel = _panel(Vector2(24, 100), Vector2(700, 520))
	spa_list = _list_in(spa_panel, "Kittens to treat")
	place_panel = _panel(Vector2(160, 80), Vector2(960, 520))
	place_body = _list_in(place_panel, "Building")
	back_button = _button("Back to farm", Vector2(24, 640), Vector2(240, 56), func() -> void: Game.go("farm"))
	rail_button = _button("Raise rail", Vector2(980, 24), Vector2(260, 56), Game.upgrade_arena)
	garden_button = _button("Plant the other half", Vector2(860, 24), Vector2(380, 56), Game.upgrade_garden)
	train_panel = _panel(Vector2(740, 80), Vector2(510, 540))
	train_list = _list_in(train_panel, "Training dummy")
	arena_panel = _panel(Vector2(24, 90), Vector2(460, 530))
	arena_list = _list_in(arena_panel, "Arena")
	retreat_button = _button("Retreat", Vector2(980, 620), Vector2(220, 56), Game.retreat)

func _label(pos: Vector2, width: float, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(width, font_size + 12)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f4efe2"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	return label

func _button(text: String, pos: Vector2, size: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	layer.add_child(button)
	return button

func _panel(pos: Vector2, size: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _box_style(Color(0.09, 0.08, 0.06, 0.94)))
	layer.add_child(panel)
	return panel

func _list_in(panel: Panel, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(12, 12)
	box.size = panel.size - Vector2(24, 24)
	panel.add_child(box)
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 28)
	box.add_child(title_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(panel.size.x - 24, panel.size.y - 70)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.custom_minimum_size = Vector2(panel.size.x - 48, 0)
	scroll.add_child(list)
	return list

func _card(pos: Vector2, size: Vector2, title: String, body: String, button_text: String, action: Callable) -> Panel:
	var panel := _panel(pos, size)
	var box := VBoxContainer.new()
	box.position = Vector2(24, 20)
	box.size = size - Vector2(48, 40)
	panel.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 40)
	box.add_child(heading)
	var copy := Label.new()
	copy.text = body
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.custom_minimum_size = Vector2(size.x - 64, 160)
	copy.add_theme_font_size_override("font_size", 24)
	box.add_child(copy)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(220, 56)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	box.add_child(button)
	return panel

func _box_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("e6c27a")
	style.set_border_width_all(4)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _toggle_deeds() -> void:
	deeds_panel.visible = not deeds_panel.visible
	buildings_panel.visible = false
	if deeds_panel.visible:
		_fill_deeds()

func _toggle_buildings() -> void:
	buildings_panel.visible = not buildings_panel.visible
	deeds_panel.visible = false
	if buildings_panel.visible:
		_fill_buildings()

func _clear(list: VBoxContainer) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()

func _fill_deeds() -> void:
	_clear(deed_list)
	var done: int = 0
	var total: int = 0
	for deed in Game.data["deeds"]:
		if bool(deed["hidden"]):
			continue
		total += 1
		if Game.save["achievements"].has(deed["id"]):
			done += 1
	var bar := Label.new()
	bar.text = "%d / %d deeds     stardust %s" % [done, total, str(Game.save["stardust"])]
	bar.add_theme_font_size_override("font_size", 22)
	deed_list.add_child(bar)
	for deed in Game.deed_rows():
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(0.16, 0.13, 0.09, 0.96)))
		row.custom_minimum_size = Vector2(740, 84)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		row.add_child(line)
		var label := Label.new()
		var earned: bool = Game.save["achievements"].has(deed["id"])
		var claimed: bool = Game.save["deed_claimed"].has(deed["id"])
		label.text = "%s\n%s" % [deed["name"], deed["hint"]]
		label.custom_minimum_size = Vector2(480, 64)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 20)
		line.add_child(label)
		if earned and not claimed:
			var button := Button.new()
			var reward: int = 20 if str(deed["id"]) == "first" else maxi(2, int(deed["dust"]))
			button.text = "Claim %d" % reward
			button.custom_minimum_size = Vector2(160, 56)
			button.add_theme_font_size_override("font_size", 20)
			button.pressed.connect(Game.claim.bind(str(deed["id"])))
			line.add_child(button)
		elif claimed:
			var state := Label.new()
			state.text = "Claimed"
			state.add_theme_font_size_override("font_size", 20)
			line.add_child(state)
		deed_list.add_child(row)

func _fill_buildings() -> void:
	_clear(building_list)
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		var building: Dictionary = buildings[i]
		var level: int = int(Game.save["buildings"][i])
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(0.16, 0.13, 0.09, 0.96)))
		var line := HBoxContainer.new()
		row.add_child(line)
		var label := Label.new()
		label.text = "%s  %d/5\n%s" % [building["name"], level, building["blurb"]]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(560, 72)
		label.add_theme_font_size_override("font_size", 18)
		line.add_child(label)
		if level < 5:
			var button := Button.new()
			button.text = "Buy %d" % Game.building_cost_of(i)
			button.custom_minimum_size = Vector2(140, 56)
			button.pressed.connect(Game.buy_building.bind(i))
			line.add_child(button)
		building_list.add_child(row)

func _fill_spa() -> void:
	_clear(spa_list)
	var ids: Array = Game.treatable_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "No kittens are waiting. Catch one in the field first."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(620, 60)
		empty.add_theme_font_size_override("font_size", 22)
		spa_list.add_child(empty)
		return
	for id in ids:
		var pet_id: int = int(id)
		var creature: Dictionary = Game.creatures[pet_id]
		var cost: int = Game._care_cost(int(creature["rarity"]), int(Game.save["buildings"][4]))
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(0.16, 0.13, 0.09, 0.96)))
		var line := HBoxContainer.new()
		row.add_child(line)
		var label := Label.new()
		label.text = str(creature["name"])
		label.custom_minimum_size = Vector2(380, 48)
		label.add_theme_font_size_override("font_size", 20)
		line.add_child(label)
		var button := Button.new()
		button.text = "Tend  %d" % cost
		button.custom_minimum_size = Vector2(180, 52)
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(Game.tend.bind(pet_id))
		line.add_child(button)
		spa_list.add_child(row)

func _fill_place() -> void:
	_clear(place_body)
	var index: int = _building_index(Game.scene_id)
	if index < 0:
		return
	var building: Dictionary = Game.data["buildings"][index]
	var node: Node = place_body.get_parent().get_parent().get_child(0)
	if node is Label:
		(node as Label).text = str(building["name"])
	var blurb := Label.new()
	blurb.text = str(building["blurb"])
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(860, 80)
	blurb.add_theme_font_size_override("font_size", 22)
	place_body.add_child(blurb)
	var level: int = int(Game.save["buildings"][index])
	var level_label := Label.new()
	level_label.text = "Level %d / 5" % level
	level_label.add_theme_font_size_override("font_size", 24)
	place_body.add_child(level_label)
	if level < 5:
		var button := Button.new()
		button.text = "Build" if level == 0 else "Upgrade  %d treats" % Game.building_cost_of(index)
		if level == 0:
			button.text = "Build for %d treats" % Game.building_cost_of(index)
		button.custom_minimum_size = Vector2(320, 56)
		button.pressed.connect(Game.buy_building.bind(index))
		place_body.add_child(button)
	if Game.scene_id == "hall":
		var header := Label.new()
		header.text = "Awakened pets staying here"
		header.add_theme_font_size_override("font_size", 22)
		place_body.add_child(header)
		var shown: int = 0
		var awakened: Array = Game.save["awakened"]
		for i in range(awakened.size()):
			if int(awakened[i]) <= 0:
				continue
			var pet := Label.new()
			pet.text = str(Game.creatures[i]["name"])
			pet.add_theme_font_size_override("font_size", 20)
			place_body.add_child(pet)
			shown += 1
			if shown >= 24:
				break
		if shown == 0:
			var none := Label.new()
			none.text = "Nobody is resting here yet."
			none.add_theme_font_size_override("font_size", 20)
			place_body.add_child(none)
	else:
		var later := Label.new()
		later.text = "This counter is ready for its shop. The goods come in a later visit."
		later.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		later.custom_minimum_size = Vector2(860, 70)
		later.add_theme_font_size_override("font_size", 22)
		place_body.add_child(later)

func _building_index(id: String) -> int:
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		if str(buildings[i]["id"]) == id:
			return i
	return -1

func _fill_train() -> void:
	_clear(train_list)
	var ids: Array = Game.trainable_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "Catch a pet in the field, then send them here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(440, 70)
		empty.add_theme_font_size_override("font_size", 20)
		train_list.add_child(empty)
		return
	for id in ids:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var creature: Dictionary = Game.creatures[pet_id]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(0.16, 0.13, 0.09, 0.96)))
		var line := HBoxContainer.new()
		row.add_child(line)
		var label := Label.new()
		label.text = "%s\nLv %d" % [str(creature["name"]), Game.pet_level(pet_id)]
		label.custom_minimum_size = Vector2(250, 52)
		label.add_theme_font_size_override("font_size", 18)
		line.add_child(label)
		var button := Button.new()
		button.text = "Stop" if Game.train_id == pet_id else "Train"
		button.custom_minimum_size = Vector2(120, 48)
		button.pressed.connect(Game.start_drill.bind(pet_id))
		line.add_child(button)
		train_list.add_child(row)

func _fill_arena() -> void:
	_clear(arena_list)
	var battle: Dictionary = Game.save["battle"]
	if Game.battle_running():
		var running := Label.new()
		running.text = "A %s battle is in progress." % str(battle.get("mode", ""))
		running.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		running.custom_minimum_size = Vector2(400, 60)
		arena_list.add_child(running)
		return
	var modes := HBoxContainer.new()
	arena_list.add_child(modes)
	var active := Button.new()
	active.text = "Active" if Game.pending_mode != "active" else "Active *"
	active.custom_minimum_size = Vector2(180, 48)
	active.pressed.connect(Game.choose_mode.bind("active"))
	modes.add_child(active)
	var passive := Button.new()
	passive.text = "Passive" if Game.pending_mode != "passive" else "Passive *"
	passive.custom_minimum_size = Vector2(180, 48)
	passive.pressed.connect(Game.choose_mode.bind("passive"))
	modes.add_child(passive)
	var picked: Array = battle["picked"] if typeof(battle.get("picked")) == TYPE_ARRAY else []
	var ids: Array = Game.trainable_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "Catch a pet before you can field a party."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		arena_list.add_child(empty)
	for id in ids:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var creature: Dictionary = Game.creatures[pet_id]
		var line := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s  Lv %d" % [str(creature["name"]), Game.pet_level(pet_id)]
		label.custom_minimum_size = Vector2(240, 40)
		line.add_child(label)
		var button := Button.new()
		button.text = "Out" if picked.has(pet_id) else "Bring"
		button.custom_minimum_size = Vector2(110, 40)
		button.pressed.connect(Game.toggle_pick.bind(pet_id))
		line.add_child(button)
		arena_list.add_child(line)
	var wood := Button.new()
	wood.text = "Fight wooden dummy"
	wood.custom_minimum_size = Vector2(400, 48)
	wood.pressed.connect(Game.start_battle.bind(1))
	arena_list.add_child(wood)
	var hard := Button.new()
	hard.text = "Fight reinforced dummy"
	hard.custom_minimum_size = Vector2(400, 48)
	hard.pressed.connect(Game.start_battle.bind(2))
	arena_list.add_child(hard)

func _refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_refresh_now")

func _refresh_now() -> void:
	_refresh_queued = false
	if Game.save.is_empty() or treats_label == null:
		return
	treats_label.text = "Treats %d    Gold %d    Wood %d    Stone %d" % [int(Game.save["treats"]), int(Game.save.get("gold", 0)), int(Game.save.get("wood", 0)), int(Game.save.get("stone", 0))]
	hint_label.text = Game.hint()
	var step: int = int(Game.save["tutorial_step"])
	intro_panel.visible = step == 0
	note_panel.visible = step == 5
	var inside: bool = Game._is_building(Game.scene_id)
	var on_map: bool = ["mine", "stair", "forest", "arena", "portal", "train", "garden"].has(Game.scene_id)
	back_button.visible = inside or on_map
	rail_button.visible = Game.scene_id == "arena" and int(Game.save.get("arena_rail", 0)) < 3
	if rail_button.visible:
		var level: int = int(Game.save.get("arena_rail", 0))
		var costs: Array[int] = [8, 20, 45]
		rail_button.text = "Raise rail  %d" % costs[level]
	garden_button.visible = false
	spa_panel.visible = Game.scene_id == "spa"
	place_panel.visible = inside and Game.scene_id != "spa"
	train_panel.visible = Game.scene_id == "train"
	arena_panel.visible = Game.scene_id == "arena" and not Game.battle_running()
	retreat_button.visible = Game.scene_id == "arena" and Game.battle_running()
	if deeds_panel.visible:
		_fill_deeds()
	if buildings_panel.visible:
		_fill_buildings()
	if spa_panel.visible:
		_fill_spa()
	if place_panel.visible:
		_fill_place()
	if train_panel.visible:
		_fill_train()
	if arena_panel.visible:
		_fill_arena()
	queue_redraw()
