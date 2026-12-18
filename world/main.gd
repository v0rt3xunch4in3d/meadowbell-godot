extends Node2D
## Draws the meadow and the buttons. The rules live on the Game autoload.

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
	if Game.scene_id == "farm":
		draw_rect(Rect2(0, 0, 640, 360), Color("241e14"))
		draw_rect(Rect2(40, 48, 560, 70), Color("3a3224"))
		draw_string(ThemeDB.fallback_font, Vector2(270, 88), "Care Hall", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4efe2"))
		var ids: Array = Game.waiting_ids()
		for i in range(ids.size()):
			var id := int(ids[i])
			var creature: Dictionary = Game.creatures[id]
			var spot: Vector2 = Game._pen_pos(i)
			_draw_creature(spot, int(creature["color"]))
			draw_string(ThemeDB.fallback_font, spot + Vector2(-40, 28), str(creature["name"]).substr(0, 16), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f4efe2"))
		if int(Game.save["buildings"][0]) > 0:
			_draw_house(Vector2(70, 250), "Hall")
		if int(Game.save["buildings"][4]) > 0:
			_draw_house(Vector2(520, 250), "Spa")
		draw_rect(Rect2(250, 324, 140, 28), Color("5c4630"))
		draw_string(ThemeDB.fallback_font, Vector2(286, 344), "To the field", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4efe2"))
		return
	draw_rect(Rect2(0, 0, 640, 360), Color("24301b"))
	draw_rect(Rect2(40, 150, 560, 160), Color("2c3b20"))
	for i in range(5):
		var tuft: Vector2 = Game._tuft_pos(i)
		for blade in range(-2, 3):
			draw_line(tuft + Vector2(blade * 3, 0), tuft + Vector2(blade * 4, -14), Color("8fa56a"), 2.0)
	if int(Game.save.get("tutorial_step", 0)) >= 4:
		draw_rect(Rect2(240, 62, 160, 26), Color("5c4630"))
		draw_string(ThemeDB.fallback_font, Vector2(268, 80), "To the farm", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4efe2"))
	for animal in Game.alive:
		if not animal["alive"]:
			continue
		var pos := Vector2(float(animal["x"]), float(animal["y"]))
		_draw_creature(pos, int(animal["color"]))
		if int(animal["need"]) > 1:
			draw_string(ThemeDB.fallback_font, pos + Vector2(-8, -18), "%d" % (int(animal["need"]) - int(animal["clicks"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f4efe2"))

func _draw_creature(pos: Vector2, color_index: int) -> void:
	var color := Game.color_of(color_index)
	draw_rect(Rect2(pos + Vector2(-8, -6), Vector2(16, 12)), color)
	draw_rect(Rect2(pos + Vector2(-8, -10), Vector2(4, 4)), color)
	draw_rect(Rect2(pos + Vector2(4, -10), Vector2(4, 4)), color)
	draw_rect(Rect2(pos + Vector2(6, -2), Vector2(6, 3)), color.darkened(0.2))

func _draw_house(pos: Vector2, title: String) -> void:
	draw_rect(Rect2(pos + Vector2(-24, -8), Vector2(48, 28)), Color("5c4630"))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-28, -8), pos + Vector2(0, -24), pos + Vector2(28, -8)]), Color("c4a574"))
	draw_string(ThemeDB.fallback_font, pos + Vector2(-14, 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f4efe2"))

func _build_ui() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	treats_label = _label(Vector2(8, 4), 220)
	hint_label = _label(Vector2(8, 22), 620)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.size = Vector2(620, 36)
	toast_label = _label(Vector2(8, 300), 400)
	_button("Deeds", Vector2(430, 324), _toggle_deeds)
	_button("Buildings", Vector2(510, 324), _toggle_buildings)
	deeds_panel = _panel()
	buildings_panel = _panel()
	deed_list = _list_in(deeds_panel, "Deeds")
	building_list = _list_in(buildings_panel, "Buildings")
	intro_panel = _card("The field", "Animals step out of the grass. Catch them, take them to the farm, and care for them until they wake. Deeds pay a reward when you claim them. That is how the rest of the land opens.", "Okay", Game.dismiss_intro)
	note_panel = _card("The meadow is open", "The field and the farm stay open. The garden comes next, then training and the arena, then the portal. The mine, the forest, and the stair open later. This Godot version has the opening ready. The other places are locked on purpose until the next build.", "Explore", Game.finish_opening_note)

func _label(pos: Vector2, width: float) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(width, 32)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("f4efe2"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	return label

func _button(text: String, pos: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(90, 28)
	button.pressed.connect(action)
	layer.add_child(button)
	return button

func _panel() -> Panel:
	var panel := Panel.new()
	panel.position = Vector2(16, 36)
	panel.size = Vector2(400, 270)
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	return panel

func _list_in(panel: Panel, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(8, 8)
	box.size = Vector2(384, 254)
	panel.add_child(box)
	var title_label := Label.new()
	title_label.text = title
	box.add_child(title_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(384, 220)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(360, 0)
	scroll.add_child(list)
	return list

func _card(title: String, body: String, button_text: String, action: Callable) -> Panel:
	var panel := Panel.new()
	panel.position = Vector2(70, 50)
	panel.size = Vector2(500, 220)
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.position = Vector2(16, 12)
	box.size = Vector2(468, 196)
	panel.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 22)
	box.add_child(heading)
	var copy := Label.new()
	copy.text = body
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.custom_minimum_size = Vector2(460, 110)
	box.add_child(copy)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(120, 32)
	button.pressed.connect(action)
	box.add_child(button)
	return panel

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

func _fill_deeds() -> void:
	for child in deed_list.get_children():
		child.queue_free()
	var done := 0
	var total := 0
	for deed in Game.data["deeds"]:
		if bool(deed["hidden"]):
			continue
		total += 1
		if Game.save["achievements"].has(deed["id"]):
			done += 1
	var bar := Label.new()
	bar.text = "%d / %d deeds    stardust %s" % [done, total, str(Game.save["stardust"])]
	deed_list.add_child(bar)
	for deed in Game.deed_rows():
		var row := HBoxContainer.new()
		var label := Label.new()
		var earned: bool = Game.save["achievements"].has(deed["id"])
		var claimed: bool = Game.save["deed_claimed"].has(deed["id"])
		label.text = "%s\n%s" % [deed["name"], deed["hint"]]
		label.custom_minimum_size = Vector2(240, 36)
		row.add_child(label)
		if earned and not claimed:
			var button := Button.new()
			var reward: int = 20 if str(deed["id"]) == "first" else maxi(2, int(deed["dust"]))
			button.text = "Claim %d" % reward
			button.pressed.connect(Game.claim.bind(str(deed["id"])))
			row.add_child(button)
		elif claimed:
			var state := Label.new()
			state.text = "Claimed"
			row.add_child(state)
		deed_list.add_child(row)

func _fill_buildings() -> void:
	for child in building_list.get_children():
		child.queue_free()
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		var building: Dictionary = buildings[i]
		var level := int(Game.save["buildings"][i])
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s  %d/5\n%s" % [building["name"], level, building["blurb"]]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(250, 48)
		row.add_child(label)
		if level < 5:
			var button := Button.new()
			button.text = "Buy %d" % Game.building_cost_of(i)
			button.pressed.connect(Game.buy_building.bind(i))
			row.add_child(button)
		building_list.add_child(row)

func _refresh() -> void:
	if Game.save.is_empty():
		return
	treats_label.text = "Treats %d    Known %d / 1000" % [int(Game.save["treats"]), int(Game.save["discovered"])]
	hint_label.text = Game.hint()
	var step := int(Game.save["tutorial_step"])
	intro_panel.visible = step == 0
	note_panel.visible = step == 5
	if deeds_panel.visible:
		_fill_deeds()
	if buildings_panel.visible:
		_fill_buildings()
	queue_redraw()
