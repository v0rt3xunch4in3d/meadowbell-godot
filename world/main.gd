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
var field_crew_panel: Panel
var field_crew_list: VBoxContainer
var portal_panel: Panel
var portal_list: VBoxContainer
var field_crew_open := false
var train_panel: Panel
var train_list: VBoxContainer
var arena_panel: Panel
var arena_list: VBoxContainer
var retreat_button: Button
var road_button: Button
var side_button: Button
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
var tex_arena_low: Texture2D
var tex_arena_mid: Texture2D
var tex_arena_high: Texture2D
var tex_arena_stone: Texture2D
var tex_arena_copper: Texture2D
var tex_arena_steel: Texture2D
var tex_hall: Texture2D
var tex_smith: Texture2D
var tex_shop: Texture2D
var tex_spa_room: Texture2D
var tex_altar: Texture2D
var tex_field0: Texture2D
var tex_field1: Texture2D
var tex_field2: Texture2D
var tex_field3: Texture2D
var tex_field4: Texture2D
var tex_field5: Texture2D
var res_treats: Label
var res_gold: Label
var res_wood: Label
var res_stone: Label
var res_gems: Label
var res_known: Label
var deeds_button: Button
var chat_panel: Panel
var chat_label: Label
var chat_button: Button
var soon_button: Button
var hall_level: Label
var hall_up: Button
var worker_panel: Panel
var worker_list: VBoxContainer
var field_panel: Panel
var field_list: VBoxContainer
var menu_panel: Panel
var settings_panel: Panel
var character_panel: Panel
var settings_master: Label
var settings_music: Label
var settings_sfx: Label
var settings_full: Button
var character_name: LineEdit
var character_gear: Label
var pet_box: VBoxContainer
var keeper_view: TextureRect
var bag_open := false
var deed_tab := "general"
var pointer := Vector2(-999, -999)
var drag_kind := ""
var drag_key := ""
var gear_sig := ""
var slot_hits: Array = []
var beat_t := 0.0
var beat_len := 1.35
var beat_kind := "tap"
var beat_on := false
var beat_a := Vector2(640, 340)
var beat_r := 34.0
var note_hold := false
var seen_acc := -1.0
var round_age := 999.0
var motion_ghosts: Dictionary = {}
var challenge_panel: Panel
var challenge_list: VBoxContainer
var seed_panel: Panel
var seed_list: VBoxContainer
var skip_button: Button
var stash_root: Control
var equip_box: Control
var cat_view: TextureRect
var build_buttons: Array = []
var menu_page := "root"
var run_pick := 1
var run_timer: Label
var drag_label: Label
var train_bars: Array = []
var deed_scroll: ScrollContainer
var deed_tab_buttons: Array = []
var _deed_dragging := false
var bush_tex: Array = []
var cat_tex: Array = []
var dog_tex: Array = []
var pet_packs: Array = []
var party_panel: Panel
var party_active: VBoxContainer
var party_bench: VBoxContainer
var icon_heart: Texture2D
var icon_swords: Texture2D
var icon_shield: Texture2D
var icon_boots: Texture2D
var icon_bag: Texture2D
var tex_boy: Texture2D
var tex_girl: Texture2D

func _ready() -> void:
	tex_arena_low = _opt_tex("res://art/regions/arena_wood_low.jpg")
	tex_arena_mid = _opt_tex("res://art/regions/arena_wood_mid.jpg")
	tex_arena_high = _opt_tex("res://art/regions/arena_wood_high.jpg")
	tex_arena_stone = _opt_tex("res://art/regions/arena_stone.jpg")
	tex_arena_copper = _opt_tex("res://art/regions/arena_copper.jpg")
	tex_arena_steel = _opt_tex("res://art/regions/arena_steel.jpg")
	tex_hall = _opt_tex("res://art/interiors/hall.jpg")
	tex_smith = _opt_tex("res://art/interiors/smith.jpg")
	tex_shop = _opt_tex("res://art/interiors/shop.jpg")
	tex_spa_room = _opt_tex("res://art/interiors/spa.jpg")
	tex_altar = _opt_tex("res://art/interiors/altar.jpg")
	tex_field0 = _opt_tex("res://art/interiors/field0.jpg")
	tex_field1 = _opt_tex("res://art/interiors/field1.jpg")
	tex_field2 = _opt_tex("res://art/interiors/field2.jpg")
	tex_field3 = _opt_tex("res://art/interiors/field3.jpg")
	tex_field4 = _opt_tex("res://art/interiors/field4.jpg")
	tex_field5 = _opt_tex("res://art/interiors/field5.jpg")
	bush_tex = [
		_opt_tex("res://art/bushes/green.png"),
		_opt_tex("res://art/bushes/blue.png"),
		_opt_tex("res://art/bushes/red.png"),
		_opt_tex("res://art/bushes/silver.png"),
		_opt_tex("res://art/bushes/gold.png"),
	]
	cat_tex = _load_cats()
	dog_tex = _load_dogs()
	_load_pet_packs()
	icon_heart = _opt_tex("res://art/icons/heart.png")
	icon_swords = _opt_tex("res://art/icons/swords.png")
	icon_shield = _opt_tex("res://art/icons/shield.png")
	icon_boots = _opt_tex("res://art/icons/boots.png")
	icon_bag = _opt_tex("res://art/icons/bag.png")
	tex_boy = _opt_tex("res://art/keepers/boy.png")
	tex_girl = _opt_tex("res://art/keepers/girl.png")
	_build_ui()
	Game.changed.connect(_refresh)
	_refresh()

func _process(delta: float) -> void:
	pointer = get_global_mouse_position()
	_tick_beat(delta)
	_tick_strikes(delta)
	_track_drag()
	_track_train_bars()
	_track_run_timer()
	queue_redraw()
	_pin_chat()
	_sync_chat()

func _unhandled_input(event: InputEvent) -> void:
	if _beat_input(event):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if drag_kind != "" or _sheet_open():
			return
		Game.click_world(get_global_mouse_position())

func _input(event: InputEvent) -> void:
	if drag_kind != "" and _sheet_open() and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_finish_drag(get_global_mouse_position())
		get_viewport().set_input_as_handled()
		return
	_deed_scroll_input(event)

func _draw() -> void:
	if Game.save.is_empty():
		return
	var scene: String = Game.scene_id
	if scene == "field":
		_draw_field()
	elif scene == "farm":
		_draw_farm()
	elif scene == "spa":
		_paint(tex_spa_room)
		_draw_spa()
	elif scene == "arena":
		_paint(_arena_tex())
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
	elif scene == "tomorrow":
		_paint(_tomorrow_tex())
		_draw_bugs(int(Game.save["buildings"][5]))
		_draw_chest()
	elif scene == "hall":
		_paint(tex_hall)
	elif scene == "smith":
		_paint(tex_smith)
	elif scene == "shop":
		_paint(tex_shop)
	elif scene == "altar":
		_paint(tex_altar)
	elif scene == "mine":
		_paint(tex_mine)
	elif scene == "stair":
		_paint(tex_stair)
		_draw_outing("Stair", "Almost no stardust until a pet has trained.")
	elif scene == "forest":
		_paint(tex_forest)
	elif scene == "chamber":
		_paint(tex_altar)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("241e14"))
	if not Game.at_menu and not _sheet_open():
		_draw_exits()
	_draw_catch_stars()

func _paint(tex: Texture2D) -> void:
	if tex == null:
		draw_rect(Rect2(0, 0, 1280, 720), Color("241e14"))
		return
	draw_texture_rect(tex, Rect2(0, 0, 1280, 720), false)

func _opt_tex(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res
	return _png_bytes(path)

func _png_bytes(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 8 or bytes[0] != 137:
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.get_width() < 1:
		return null
	return ImageTexture.create_from_image(img)

func _load_cats() -> Array:
	return _load_pack("res://art/pets", "res://world/cat_art.gd")

func _load_dogs() -> Array:
	return _load_pack("res://art/dogs", "res://world/dog_art.gd")

func _art_helper(script_path: String):
	if not ResourceLoader.exists(script_path):
		return null
	var packed: Resource = load(script_path)
	if packed is GDScript and (packed as GDScript).can_instantiate():
		return (packed as GDScript).new()
	return null

func _load_pet_packs() -> void:
	pet_packs = [cat_tex, dog_tex]
	# Pack index is the catalog species: cat, dog, bird, axolotl, butterfly, wolf, bear, fish, dragon, phoenix.
	var kinds: Array = ["bird", "axolotl", "butterfly", "wolf", "bear", "fish", "dragon", "phoenix"]
	var folders: Array = ["res://art/birds", "res://art/axolotls", "res://art/butterflies", "res://art/wolves", "res://art/bears", "res://art/fish", "res://art/dragons", "res://art/phoenixes"]
	var helper_a = _art_helper("res://world/wild_art.gd")
	var helper_b = _art_helper("res://world/wild_more.gd")
	var coats: Array = ["cream", "white", "black", "gray", "orange", "brown", "gold", "blue", "pink", "green", "tan", "silver", "rust", "lilac", "mint", "navy", "peach", "sand"]
	for i in range(kinds.size()):
		var kind := str(kinds[i])
		var helper = helper_a if kind in ["bird", "axolotl", "butterfly", "dragon"] else helper_b
		var pack: Array = []
		for coat in coats:
			var tex: Texture2D = _png_bytes("%s/%s.png" % [str(folders[i]), str(coat)])
			if tex == null and helper != null:
				tex = helper.make(str(kinds[i]), str(coat))
			pack.append(tex)
		pet_packs.append(pack)

func _load_pack(folder: String, script_path: String) -> Array:
	var coats: Array = ["cream", "white", "black", "gray", "orange", "brown", "gold", "blue", "pink", "green", "tan", "silver", "rust", "lilac", "mint", "navy", "peach", "sand"]
	var helper = null
	if ResourceLoader.exists(script_path):
		var packed: Resource = load(script_path)
		if packed is GDScript and (packed as GDScript).can_instantiate():
			helper = (packed as GDScript).new()
	var out: Array = []
	for coat in coats:
		var tex: Texture2D = _png_bytes("%s/%s.png" % [folder, str(coat)])
		if tex == null and helper != null:
			tex = helper.make(str(coat))
		out.append(tex)
	return out

func _draw_field() -> void:
	_paint(tex_field)
	_draw_bushes()
	if Game.portal_left() > 0:
		draw_string(ThemeDB.fallback_font, Vector2(24, 78), "Brisk meadow", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	_draw_leaves()
	for animal in Game.alive:
		if not animal["alive"]:
			continue
		var pos := Vector2(float(animal["x"]), float(animal["y"]))
		var pet_id := int(animal["id"])
		var face := -1.0 if float(animal.get("vx", 0.0)) < 0.0 else 1.0
		_draw_creature(pos + Vector2(0.0, _life_bob(pet_id, 2.0, 2.0)), int(animal["color"]), 2.0, pet_id, face)
		if int(animal["need"]) > 1:
			draw_string(ThemeDB.fallback_font, pos + Vector2(-16, -36), "%d" % (int(animal["need"]) - int(animal["clicks"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4efe2"))

func _draw_bushes() -> void:
	var tier: int = Game.bush_tier()
	if tier < 1 or tier > bush_tex.size():
		return
	var tex: Texture2D = bush_tex[tier - 1] as Texture2D
	if tex == null:
		return
	var count: int = Game.bush_count()
	var chase_i: int = Game.chase_tuft()
	for i in range(count):
		var pos: Vector2 = Game._tuft_pos(i)
		if i == chase_i:
			_draw_chase_bush(pos, tex)
		else:
			draw_texture_rect(tex, Rect2(pos.x - 56, pos.y - 60, 112, 112), false)
	var pulse: float = 0.55 + 0.45 * abs(sin(float(Time.get_ticks_msec()) * 0.008))
	for spot in Game.gift_points():
		var at: Vector2 = spot
		draw_circle(at + Vector2(0, -18), 7.0, Color(0.95, 0.82, 0.35, pulse))
		draw_circle(at + Vector2(0, -18), 3.0, Color(1, 0.96, 0.75, pulse))

func _draw_chase_bush(pos: Vector2, tex: Texture2D) -> void:
	var t := float(Time.get_ticks_msec()) * 0.001
	var bob := sin(t * 7.5) * 10.0
	var squash := 1.0 + sin(t * 7.5) * 0.12
	var spin := sin(t * 5.0) * 0.14
	draw_circle(pos + Vector2(0, bob - 6), 40.0, Color(0.2, 0.95, 0.85, 0.28))
	draw_circle(pos + Vector2(sin(t * 4.2) * 22.0, bob - 24.0), 8.0, Color(0.95, 0.25, 0.72, 0.9))
	draw_circle(pos + Vector2(cos(t * 4.2) * 18.0, bob - 8.0), 6.0, Color(0.45, 1.0, 0.9, 0.9))
	draw_set_transform(pos + Vector2(0, bob), spin, Vector2(squash, 2.0 - squash))
	draw_texture_rect(tex, Rect2(-64, -70, 128, 128), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var age := Game.chase_hop_age()
	if age < 0.0 or age > 0.45:
		return
	var u := clampf(age / 0.45, 0.0, 1.0)
	var from := Game._tuft_pos(Game.chase_from())
	var spark := from.lerp(pos, u) + Vector2(0, -sin(u * PI) * 52.0)
	draw_circle(spark, 11.0, Color(1.0, 0.35, 0.8, 0.95))
	draw_circle(spark, 5.0, Color(0.75, 1.0, 0.95, 1.0))

func _draw_leaves() -> void:
	for item in Game.leaves:
		var leaf: Dictionary = item
		var life: float = float(leaf["life"])
		var fade: float = clampf(life / float(leaf["max"]), 0.0, 1.0)
		var color: Color = leaf["color"]
		color.a = fade
		var pos := Vector2(float(leaf["x"]), float(leaf["y"]))
		draw_set_transform(pos, float(leaf["rot"]), Vector2(1.0, 0.55 + fade * 0.45))
		draw_rect(Rect2(-5, -2, 10, 4), color)
		draw_rect(Rect2(-1, -2, 2, 4), Color(0.25, 0.35, 0.12, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_farm() -> void:
	_paint(tex_farm)
	_draw_sway()
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		var rect: Rect2 = Game.building_rect(i)
		if rect.size.x < 1.0:
			continue
		var built: bool = int(Game.save["buildings"][i]) > 0
		_draw_pixel_building(i, rect, built)
		var level: int = int(Game.save["buildings"][i])
		var building: Dictionary = buildings[i]
		if level > 0:
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, rect.size.y - 8), "%s %d" % [str(building["short"]), level], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2a2118"))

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
	var count: int = Game.plot_count()
	for i in range(count):
		var rect: Rect2 = Game.plot_rect(i)
		draw_rect(rect, Color(0.95, 0.9, 0.75, 0.9), false, 3.0)
		draw_multiline_string(ThemeDB.fallback_font, rect.position + Vector2(12, 28), Game.plot_label(i), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 18, 2, Color("f4efe2"))

func _draw_outing(title: String, line: String) -> void:
	draw_rect(Rect2(360, 70, 620, 130), Color(0.1, 0.1, 0.08, 0.55))
	draw_string(ThemeDB.fallback_font, Vector2(380, 114), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(380, 148), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4efe2"))
	if Game.scene_id == "mine" or Game.scene_id == "forest":
		draw_string(ThemeDB.fallback_font, Vector2(380, 176), "With you: " + Game.travel_line(), HORIZONTAL_ALIGNMENT_LEFT, 520, 16, Color("f4efe2"))

func _draw_battle() -> void:
	draw_rect(Rect2(40, 120, 1200, 500), Color(0.08, 0.1, 0.08, 0.72))
	var battle: Dictionary = Game.save["battle"]
	var party: Array = battle["party"]
	var hp: Array = battle["pet_hp"]
	var mx: Array = battle["pet_max"]
	var active: bool = str(battle.get("mode", "")) == "active"
	var step := 0.8 if active else 1.5
	var phase := clampf(float(battle.get("acc", 0.0)) / step, 0.0, 1.0)
	var pet_slide := _attack_slide(phase)
	var foe := Vector2(980, 300)
	var strike_at := Vector2.ZERO
	var have_target := false
	for i in range(party.size()):
		if i >= hp.size() or i >= mx.size():
			break
		var col: int = i % 3
		var row: int = int(float(i) / 3.0)
		var spot := Vector2(90.0 + float(col) * 170.0, 200.0 + float(row) * 200.0)
		var living: bool = int(hp[i]) > 0
		if living and not have_target:
			strike_at = spot
			have_target = true
		var drawn := spot
		if living and pet_slide > 0.0:
			var aim := foe - spot
			if aim.length() > 1.0:
				drawn = spot + aim.normalized() * (pet_slide * 36.0)
		var pet_id: int = int(party[i])
		if pet_id >= 0 and pet_id < Game.creatures.size():
			var creature: Dictionary = Game.creatures[pet_id]
			_draw_creature(drawn, int(creature["color"]), 3.0, pet_id)
			_draw_rarity_text(spot + Vector2(-48, 72), str(creature["name"]).substr(0, 12), int(creature["rarity"]), 16)
			draw_string(ThemeDB.fallback_font, spot + Vector2(-48, 92), "Lv %d" % Game.pet_level(pet_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4efe2"))
		_hp_bar(spot + Vector2(-48, 104), int(hp[i]), int(mx[i]))
	var enemy: Dictionary = Game._enemy(int(battle.get("tier", 1)), str(battle.get("mode", "active")))
	var foe_body := foe
	if active and have_target:
		var retal := _retaliation_slide(round_age)
		var back := strike_at - foe
		if retal > 0.0 and back.length() > 1.0:
			foe_body = foe + back.normalized() * (retal * 48.0)
	_draw_dummy(foe_body)
	draw_string(ThemeDB.fallback_font, foe + Vector2(-70, 56), str(enemy["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f4efe2"))
	_hp_bar(foe + Vector2(-60, 70), int(battle.get("enemy_hp", 0)), int(battle.get("enemy_max", 1)))
	if round_age < 0.22:
		_draw_slash(foe, round_age / 0.22, true)
	if active and have_target:
		var hit_t := round_age - 0.30
		if hit_t >= 0.08 and hit_t <= 0.28:
			_draw_slash(strike_at, (hit_t - 0.08) / 0.20, false)
	var mode := "Active" if active else "Passive"
	draw_string(ThemeDB.fallback_font, Vector2(520, 150), "%s  form %.0f%%" % [mode, float(battle.get("form", 1.0)) * 100.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	if active:
		_draw_beat()

func _draw_dummy(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-28, -10), Vector2(56, 40)), Color("8a6238"))
	draw_circle(at + Vector2(0, -28), 16, Color("c4a574"))
	draw_line(at + Vector2(-20, -8), at + Vector2(-70, -36), Color("6b4a2a"), 4.0)
	draw_circle(at + Vector2(34, 0), 16, Color("b9a07a"))

func _attack_slide(phase: float) -> float:
	if round_age > 4.0:
		return 0.0
	if phase >= 0.82:
		return (phase - 0.82) / 0.18
	if phase <= 0.16:
		return 1.0 - phase / 0.16
	return 0.0

func _retaliation_slide(age: float) -> float:
	var start := 0.26
	var span := 0.36
	if age < start or age > start + span:
		return 0.0
	return sin((age - start) / span * PI)

func _draw_slash(at: Vector2, t: float, from_left: bool) -> void:
	var along := clampf(t, 0.0, 1.0)
	var a := at + (Vector2(-48, -34) if from_left else Vector2(48, -34))
	var b := at + (Vector2(52, 38) if from_left else Vector2(-52, 38))
	var tip := a.lerp(b, clampf(along * 1.25, 0.0, 1.0))
	var fade := 1.0 - clampf((along - 0.45) / 0.55, 0.0, 1.0)
	if fade <= 0.01:
		return
	draw_line(a, tip, Color(1.0, 0.97, 0.86, 0.4 * fade), 8.0)
	draw_line(a, tip, Color(1.0, 0.92, 0.45, fade), 3.0)
	var a2 := a + Vector2(0, 11)
	var b2 := b + Vector2(8 if from_left else -8, 4)
	draw_line(a2, a2.lerp(b2, clampf(along * 1.25, 0.0, 1.0)), Color(1.0, 0.98, 0.9, 0.85 * fade), 2.0)

func _hp_bar(pos: Vector2, current: int, maximum: int) -> void:
	var cap: int = maxi(1, maximum)
	var shown: int = maxi(0, current)
	draw_rect(Rect2(pos, Vector2(110, 14)), Color(0.05, 0.05, 0.05))
	draw_rect(Rect2(pos, Vector2(110.0 * clampf(float(shown) / float(cap), 0.0, 1.0), 14)), Color("6dbf6a") if shown > 0 else Color("8a3a32"))
	draw_string(ThemeDB.fallback_font, pos + Vector2(0, -4), "%d/%d" % [shown, cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4efe2"))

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
	var mat := Game.rail_material(level)
	var color := Color("8a5a32")
	if mat == "stone":
		color = Color("9aa0a4")
	elif mat == "copper":
		color = Color("c47a45")
	elif mat == "steel":
		color = Color("d5dbe0")
	elif mat == "gilt":
		color = Color("f0d56a")
	var within: int = mini(20, level)
	var thick: float = 8.0 + float(level) * 0.18
	var inset: float = 220.0 - float(within) * 4.0
	draw_rect(Rect2(inset, 150.0, 1280.0 - inset * 2.0, thick), color)
	draw_rect(Rect2(inset, 560.0, 1280.0 - inset * 2.0, thick), color)
	draw_rect(Rect2(inset, 150.0, thick, 410.0), color)
	draw_rect(Rect2(1280.0 - inset - thick, 150.0, thick, 410.0), color)
	if level >= 40:
		draw_rect(Rect2(inset + 18.0, 168.0, 1280.0 - (inset + 18.0) * 2.0, 3.0), color.lightened(0.2))
		draw_rect(Rect2(inset + 18.0, 548.0, 1280.0 - (inset + 18.0) * 2.0, 3.0), color.lightened(0.2))
	draw_string(ThemeDB.fallback_font, Vector2(390, 130), "%s rail %d/100    durability %d" % [mat, level, Game.rail_durability(level)], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))

func _arena_tex() -> Texture2D:
	var key := Game.rail_art_key(int(Game.save.get("arena_rail", 0)))
	if key == "wood_low" and tex_arena_low != null:
		return tex_arena_low
	if key == "wood_mid" and tex_arena_mid != null:
		return tex_arena_mid
	if key == "wood_high" and tex_arena_high != null:
		return tex_arena_high
	if key == "stone" and tex_arena_stone != null:
		return tex_arena_stone
	if key == "copper" and tex_arena_copper != null:
		return tex_arena_copper
	if key == "steel" and tex_arena_steel != null:
		return tex_arena_steel
	return tex_arena

func _tomorrow_tex() -> Texture2D:
	var level: int = mini(5, int(Game.save["buildings"][5]))
	if level <= 0:
		return tex_field0
	if level == 1:
		return tex_field1
	if level == 2:
		return tex_field2
	if level == 3:
		return tex_field3
	if level == 4:
		return tex_field4
	return tex_field5

func _draw_bugs(level: int) -> void:
	var count: int = 8 + level * 6
	var tick: int = int(Time.get_ticks_msec() / 140)
	for i in range(count):
		var x := 70.0 + float((i * 97) % 1140)
		var y := 90.0 + float((i * 61) % 560)
		var flicker: int = (tick + i * 5) % 18
		var col := Color(1, 1, 1, 0.85)
		var rainbow: int = 2 + level
		if flicker < rainbow:
			if flicker % 3 == 0:
				col = Color(1.0, 0.45, 0.6, 0.95)
			elif flicker % 3 == 1:
				col = Color(0.45, 1.0, 0.7, 0.95)
			else:
				col = Color(0.5, 0.75, 1.0, 0.95)
		draw_circle(Vector2(x, y), 3.0, col)

func _draw_chest() -> void:
	var box: Rect2 = Game.chest_rect()
	var ready: bool = Game.chest_wait() <= 0
	var body := Rect2(box.position.x + 30, box.position.y + 58, 140, 78)
	var lid_y: float = body.position.y - (22.0 if ready else 14.0)
	draw_rect(body, Color("7a4b28"))
	draw_rect(Rect2(body.position.x, lid_y, body.size.x, 22), Color("a56a3a"))
	draw_rect(Rect2(body.position.x + 62, body.position.y - 6, 16, 28), Color("e2c48a"))
	var wait: int = Game.chest_wait()
	var line := "Open the chest" if ready else "Shut %d:%02d" % [int(wait / 60), wait % 60]
	draw_string(ThemeDB.fallback_font, box.position + Vector2(18, 24), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4efe2"))

func _draw_exits() -> void:
	var pulse: float = 0.45 + 0.55 * abs(sin(float(Time.get_ticks_msec()) * 0.008))
	for gate in Game.exits_for(Game.scene_id):
		var row: Dictionary = gate
		var area: Rect2 = row["rect"]
		if not area.has_point(pointer):
			continue
		var glow := Color(1, 0.95, 0.78, pulse)
		draw_string(ThemeDB.fallback_font, area.position + Vector2(9, 29), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.12, 0.08, 0.05, pulse))
		draw_string(ThemeDB.fallback_font, area.position + Vector2(8, 28), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, glow)

func _draw_drill() -> void:
	var level := Game.yard_level()
	var mat := Game.yard_material(level)
	var ring := Color("6b4a2a")
	if mat == "wood":
		ring = Color("8a5a32")
	elif mat == "stone":
		ring = Color("9aa0a4")
	elif mat == "copper":
		ring = Color("c47a45")
	elif mat == "steel":
		ring = Color("d5dbe0")
	elif mat == "gilt":
		ring = Color("f0d56a")
	var spots: Array[Vector2] = [
		Vector2(190, 250), Vector2(400, 250), Vector2(610, 250),
		Vector2(190, 480), Vector2(400, 480), Vector2(610, 480),
	]
	var open: int = Game.train_slots()
	var drills: Array = Game._drill_list()
	draw_string(ThemeDB.fallback_font, Vector2(150, 150), "%s yard %d/100    %d/%d training" % [mat, level, drills.size(), open], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	var gates: Array[int] = [0, 20, 40, 60, 80, 100]
	for i in range(spots.size()):
		var center: Vector2 = spots[i]
		var unlocked := i < open
		var ink := ring if unlocked else Color(0.35, 0.3, 0.24, 0.45)
		var radius := 78.0 + float(mini(level, 40)) * 0.15
		_draw_yard_ring(center, radius, ink, level if unlocked else 0)
		if not unlocked:
			draw_string(ThemeDB.fallback_font, center + Vector2(-28, 6), "Lv %d" % gates[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c8b89a"))
			continue
		var drill: Dictionary = {}
		if i < drills.size() and typeof(drills[i]) == TYPE_DICTIONARY:
			drill = drills[i]
		if drill.is_empty():
			draw_string(ThemeDB.fallback_font, center + Vector2(-24, 6), "Open", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4efe2"))
			continue
		var pet_id := int(drill.get("id", -1))
		var dummy_at := center + Vector2(22, 6)
		_draw_dummy(dummy_at)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var cycle := fposmod(_fx_time() * 0.7 + float(pet_id) * 0.37, 1.0)
		var slide := 0.0
		if cycle < 0.22:
			slide = cycle / 0.22
		elif cycle < 0.62:
			slide = 1.0
		else:
			slide = 1.0 - (cycle - 0.62) / 0.38
		var home := center + Vector2(-30, 8)
		var pet_at := home.lerp(dummy_at + Vector2(-8, 4), slide * 0.7)
		var creature: Dictionary = Game.creatures[pet_id]
		_draw_creature(pet_at, int(creature["color"]), 1.35, pet_id, 1.0)
		if cycle >= 0.28 and cycle <= 0.58:
			_draw_slash(dummy_at + Vector2(0, -8), (cycle - 0.28) / 0.3, true)

func _draw_yard_ring(center: Vector2, radius: float, color: Color, level: int) -> void:
	_draw_ellipse(center, radius, radius * 0.42, 0.0, color, 3.0 + float(mini(level, 50)) * 0.04)
	if level >= 20:
		_draw_ellipse(center, radius * 0.72, radius * 0.28, 0.0, color.lightened(0.15), 1.5)
	var posts := mini(8, 2 + int(level / 15))
	for i in range(posts):
		var ang := TAU * float(i) / float(maxi(posts, 1))
		var at := center + Vector2(cos(ang) * radius, sin(ang) * radius * 0.42)
		draw_line(at, at + Vector2(0, -10 - float(level) * 0.05), color, 2.0)
		if level >= 40:
			draw_circle(at + Vector2(0, -12 - float(level) * 0.05), 2.5, Color("f0d56a") if level >= 85 else color.lightened(0.25))

func _tick_strikes(delta: float) -> void:
	var watching := false
	if not Game.save.is_empty():
		watching = Game.battle_running() and Game.scene_id == "arena"
	if not watching:
		seen_acc = -1.0
		round_age = 999.0
		return
	var acc := float(Game.save["battle"].get("acc", 0.0))
	if seen_acc < 0.0:
		seen_acc = acc
		round_age = 999.0
		return
	if acc + 0.02 < seen_acc:
		round_age = 0.0
	else:
		round_age += delta
	seen_acc = acc

func _tick_beat(delta: float) -> void:
	if Game.save.is_empty():
		return
	var battle: Dictionary = Game.save.get("battle", {})
	var live: bool = Game.battle_running() and str(battle.get("mode", "")) == "active" and Game.scene_id == "arena" and not Game.at_menu and not bag_open
	if not live:
		beat_on = false
		note_hold = false
		return
	if not beat_on:
		_arm_beat()
	beat_t += delta
	if beat_t >= beat_len:
		note_hold = false
		Game.rhythm_miss()
		_arm_beat()

func _arm_beat() -> void:
	var tier: int = int(Game.save.get("battle", {}).get("tier", 1))
	beat_t = 0.0
	beat_on = true
	note_hold = false
	beat_len = maxf(0.72, 1.55 - float(tier - 1) * 0.09)
	beat_r = maxf(16.0, 34.0 - float(tier - 1) * 2.0)
	beat_a = Vector2(500.0 + randf() * 220.0, 250.0 + randf() * 150.0)

func _note_phase() -> String:
	if beat_len <= 0.0:
		return "gone"
	var along: float = beat_t / beat_len
	if along < 0.22:
		return "white"
	if along < 0.50:
		return "green"
	if along < 0.72:
		return "yellow"
	if along < 0.90:
		return "red"
	return "gone"

func _beat_input(event: InputEvent) -> bool:
	if not beat_on or not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	var at: Vector2 = event.position
	if at.distance_to(beat_a) > beat_r + 8.0:
		return false
	var phase := _note_phase()
	if phase == "green" or phase == "yellow" or phase == "red":
		Game.rhythm_hit()
	else:
		Game.rhythm_miss()
	_arm_beat()
	return true

func _draw_beat() -> void:
	if not beat_on:
		return
	var phase := _note_phase()
	if phase == "gone":
		return
	var col := Color("f4f4f4")
	if phase == "green":
		col = Color("3dba4a")
	elif phase == "yellow":
		col = Color("f0d056")
	elif phase == "red":
		col = Color("d4553a")
	draw_circle(beat_a, beat_r, col)
	draw_arc(beat_a, beat_r + 3.0, 0, TAU, 24, Color(0.1, 0.08, 0.06, 0.85), 2.0)

func _draw_portal_tags() -> void:
	var left: int = Game.portal_left()
	var portal_line := "Feed 5 treats" if left <= 0 else "Brisk %ds" % left
	draw_string(ThemeDB.fallback_font, Vector2(210, 230), portal_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(560, 220), "Chamber", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	draw_string(ThemeDB.fallback_font, Vector2(940, 230), "Later", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))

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
	draw_string(ThemeDB.fallback_font, Vector2(620, 78), "Beds", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4efe2"))
	for i in range(6):
		var pet: int = Game.bed_pet(i)
		var open_bed: bool = i < Game.bed_count()
		if pet < 0 and not open_bed:
			continue
		var spot := Vector2(700, 96 + i * 74)
		draw_rect(Rect2(spot + Vector2(0, 8), Vector2(200, 28)), Color("6a4a32"))
		if pet >= 0 and pet < Game.creatures.size():
			var creature: Dictionary = Game.creatures[pet]
			var bob := _life_bob(pet, 1.0, 2.0)
			_draw_creature(spot + Vector2(28, 18.0 + bob), int(creature["color"]), 1.2, pet, 1.0, _spa_blink(pet))
			var left: int = Game.seconds_left(pet)
			draw_string(ThemeDB.fallback_font, spot + Vector2(90, 6), _clock(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f6e27a"))
			_draw_rarity_text(spot + Vector2(90, 28), str(creature["name"]).substr(0, 14), int(creature["rarity"]), 14)
		else:
			draw_string(ThemeDB.fallback_font, spot + Vector2(16, 28), "Empty bed", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c8b89a"))

func _map_label(pos: Vector2, text: String) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("d7c7a1"))

func _cat_sprite(pet_id: int) -> Texture2D:
	if pet_id < 0 or pet_id >= Game.creatures.size():
		return null
	var creature: Dictionary = Game.creatures[pet_id]
	var species: int = int(creature.get("species", 0))
	if species < 0 or species >= pet_packs.size():
		return null
	var pack: Array = pet_packs[species]
	if pack.is_empty():
		return null
	var color_index: int = int(creature.get("color", 0))
	if color_index < 0 or color_index >= pack.size():
		return null
	return pack[color_index] as Texture2D

func _life_bob(pet_id: int, speed: float, reach: float) -> float:
	var t := float(Time.get_ticks_msec()) * 0.001
	return round(sin(t * speed + float(pet_id) * 1.37) * reach)

func _spa_blink(pet_id: int) -> bool:
	var span := 2.9 + float(pet_id % 6) * 0.48
	var phase := fposmod(float(Time.get_ticks_msec()) * 0.001 + float(pet_id) * 1.17, span)
	return phase < 0.12

func _draw_creature(pos: Vector2, color_index: int, scale: float, pet_id: int = -1, face: float = 1.0, blink: bool = false) -> void:
	var tex := _cat_sprite(pet_id)
	var rarity := _pet_rarity(pet_id)
	var power := _effect_power(pet_id)
	var px := _pet_px(scale)
	var face_x := -1.0 if face < 0.0 else 1.0
	if rarity == 10 and tex != null:
		_paint_ghosts(tex, px, pet_id, power)
		if _moving_scene():
			_remember_ghost(pet_id, pos, face_x)
	draw_set_transform(pos, 0.0, Vector2(face_x, 1.0))
	if tex != null:
		_draw_rarity_back(tex, px, rarity, power, pet_id)
		_draw_rarity_body(tex, px, rarity, power, pet_id)
		if blink:
			_draw_blink(px, color_index, pet_id)
		_draw_rarity_front(px, rarity, power, pet_id)
	else:
		var color := Game.color_of(color_index)
		if rarity == 0:
			color = color.darkened(0.16 * power)
		draw_rect(Rect2(Vector2(-8, -6) * scale, Vector2(16, 12) * scale), color)
		draw_rect(Rect2(Vector2(-8, -10) * scale, Vector2(4, 4) * scale), color)
		draw_rect(Rect2(Vector2(4, -10) * scale, Vector2(4, 4) * scale), color)
		draw_rect(Rect2(Vector2(6, -2) * scale, Vector2(6, 3) * scale), color.darkened(0.2))
		if blink:
			draw_rect(Rect2(-6.0 * scale, -7.0 * scale, 12.0 * scale, 2.0 * scale), Color(0.08, 0.06, 0.05))
		_draw_rarity_front(px, rarity, power, pet_id)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _pet_px(scale: float) -> float:
	if scale >= 2.5:
		return 128.0
	if scale < 1.5:
		return 72.0
	return 112.0

func _pet_rarity(pet_id: int) -> int:
	if pet_id < 0 or pet_id >= Game.creatures.size():
		return 1
	return int(Game.creatures[pet_id].get("rarity", 1))

func _effect_power(_pet_id: int) -> float:
	# Evolution will multiply this later. Every rarity effect uses it for size, count, and reach.
	return 1.0

func _fx_time() -> float:
	return float(Time.get_ticks_msec()) * 0.001

func _moving_scene() -> bool:
	if Game.scene_id == "train":
		return true
	return Game.scene_id == "arena" and Game.battle_running()

func _draw_rarity_back(tex: Texture2D, px: float, rarity: int, power: float, pet_id: int) -> void:
	var body := Vector2(0.0, -px * 0.28)
	if rarity == 2:
		_draw_silhouette(tex, px, 2.2 * power, Color(0.08, 0.05, 0.03, 0.95))
		_draw_silhouette(tex, px, 4.0 * power, Color(0.95, 0.9, 0.75, 0.55))
	elif rarity == 3:
		draw_circle(body, px * 0.46 * power, Color(0.35, 0.62, 1.0, 0.22))
		_draw_silhouette(tex, px, 5.0 * power, Color(0.45, 0.72, 1.0, 0.4))
	elif rarity == 6:
		draw_circle(body, px * 0.48 * power, Color(1.0, 0.55, 0.62, 0.16))
		draw_circle(body, px * 0.34 * power, Color(1.0, 0.95, 0.95, 0.1))
	elif rarity == 8:
		_draw_orbits(px, power, pet_id, false)
	elif rarity == 9:
		draw_circle(body, px * 0.5 * power, Color(1.0, 0.82, 0.28, 0.16))
		_draw_wings(px, power, pet_id, true)
	elif rarity == 10:
		var hue := Color.from_hsv(fposmod(_fx_time() * 0.15 + float(pet_id) * 0.02, 1.0), 0.65, 1.0, 0.2)
		draw_circle(body, px * 0.52 * power, hue)
		_draw_wings(px, power, pet_id, false)

func _draw_rarity_body(tex: Texture2D, px: float, rarity: int, power: float, pet_id: int) -> void:
	var rect := Rect2(-px * 0.5, -px * 0.62, px, px)
	if rarity == 0:
		var dim := clampf(1.0 - 0.16 * power, 0.4, 1.0)
		draw_texture_rect(tex, rect, false, Color(dim, dim, minf(1.0, dim + 0.02), 1.0))
	elif rarity == 7 and _secret_glitching(pet_id):
		_draw_glitch(tex, px, pet_id, power)
	elif rarity == 3:
		draw_texture_rect(tex, rect, false, Color(0.86, 0.93, 1.0, 1.0))
	else:
		draw_texture_rect(tex, rect, false)

func _draw_rarity_front(px: float, rarity: int, power: float, pet_id: int) -> void:
	if rarity == 4:
		_draw_bubbles(px, power, pet_id)
	elif rarity == 5:
		_draw_sparkles(px, power, pet_id, Color("fffaf0"), Color("ffe27a"), int(8.0 * power))
	elif rarity == 6:
		_draw_sparkles(px, power, pet_id, Color("fff6f6"), Color("ff4a4a"), int(9.0 * power))
	elif rarity == 8:
		_draw_orbits(px, power, pet_id, true)
	elif rarity == 9:
		_draw_halo(px, power, Color("ffe9a0"), Color("f0c14a"))
		_draw_lightning(px, power, pet_id)
	elif rarity == 10:
		_draw_sparkles(px, power, pet_id, _rarity_color(10, pet_id), _rarity_color(10, pet_id + 3), int(10.0 * power))
		_draw_halo(px, power, _rarity_color(10, int(_fx_time() * 6.0)), _rarity_color(10, int(_fx_time() * 6.0) + 2))

func _draw_silhouette(tex: Texture2D, px: float, radius: float, tint: Color) -> void:
	var reach := maxf(1.0, radius)
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var off := Vector2(cos(ang), sin(ang)) * reach
		draw_texture_rect(tex, Rect2(-px * 0.5 + off.x, -px * 0.62 + off.y, px, px), false, tint)

func _draw_bubbles(px: float, power: float, pet_id: int) -> void:
	var count := maxi(3, int(round(5.0 * power)))
	for i in count:
		var phase := fposmod(_fx_time() * 0.55 + float(pet_id) * 0.17 + float(i) * 0.23, 1.0)
		var x := sin(float(i) * 2.3 + float(pet_id)) * px * 0.26
		var y := -px * 0.05 - phase * px * 0.72 * power
		var pop := 1.0
		if phase > 0.78:
			pop = (1.0 - phase) / 0.22
		var rad := (3.2 + float(i % 3)) * power * pop
		var alpha := 0.4 * (1.0 - phase * 0.35) * pop
		draw_circle(Vector2(x, y), rad, Color(0.72, 0.42, 0.95, alpha * 0.55))
		draw_arc(Vector2(x, y), rad + 0.5, 0.0, TAU, 12, Color(0.9, 0.78, 1.0, alpha), 1.2)

func _draw_sparkles(px: float, power: float, pet_id: int, first: Color, second: Color, count: int) -> void:
	for i in count:
		var flicker := 0.5 + 0.5 * sin(_fx_time() * 7.0 + float(i) * 1.7 + float(pet_id))
		if flicker < 0.4:
			continue
		var u := fposmod(sin(float(i) * 12.9898 + float(pet_id) * 0.17) * 43758.5453, 1.0)
		var v := fposmod(sin(float(i) * 78.233 + float(pet_id) * 0.31) * 24634.6345, 1.0)
		var at := Vector2(-px * 0.42 + u * px * 0.84, -px * 0.55 + v * px * 0.7)
		var col := first if i % 2 == 0 else second
		col.a = flicker
		var r := (1.4 + float(i % 3) * 0.6) * power
		draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), col, 1.5)
		draw_line(at + Vector2(0, -r), at + Vector2(0, r), col, 1.5)

func _secret_glitching(pet_id: int) -> bool:
	var span := 2.5 + float(pet_id % 4) * 0.4
	var phase := fposmod(_fx_time() + float(pet_id) * 0.53, span)
	return phase < 0.16

func _draw_glitch(tex: Texture2D, px: float, pet_id: int, power: float) -> void:
	var rect := Rect2(-px * 0.5, -px * 0.62, px, px)
	draw_texture_rect(tex, rect, false)
	var tick := int(_fx_time() * 14.0)
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	for s in 4:
		var band := (tick * 5 + s * 7 + pet_id) % 20
		var lw := px * 0.2
		var lh := px * 0.07
		var lx := -px * 0.38 + fposmod(float(band) * 17.0, px * 0.62)
		var ly := -px * 0.55 + fposmod(float(band * 3 + s * 11), px * 0.62)
		var shift := px * 0.08 * power * (1.0 if (s + tick) % 2 == 0 else -1.0)
		draw_rect(Rect2(lx, ly, lw, lh), Color(0.0, 0.0, 0.0, 0.94))
		var u := clampf((lx + px * 0.5) / px, 0.0, 1.0)
		var v := clampf((ly + px * 0.62) / px, 0.0, 1.0)
		var src := Rect2(u * tw, v * th, minf(lw / px, 1.0 - u) * tw, minf(lh / px, 1.0 - v) * th)
		draw_texture_rect_region(tex, Rect2(lx + shift, ly - shift * 0.2, src.size.x / tw * px, src.size.y / th * px), src)

func _draw_ellipse(center: Vector2, rx: float, ry: float, rot: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var ang := TAU * float(i) / 28.0
		var p := Vector2(cos(ang) * rx, sin(ang) * ry).rotated(rot)
		pts.append(center + p)
	pts.append(pts[0])
	draw_polyline(pts, color, width)

func _draw_orbits(px: float, power: float, pet_id: int, planets_only: bool) -> void:
	var t := _fx_time()
	var center := Vector2(0.0, -px * 0.3)
	var rings: Array = [
		[0.56, 0.18, 0.4 + t * 0.1, t * 0.85 + float(pet_id) * 0.1],
		[0.42, 0.28, -0.35 - t * 0.08, t * 1.1 + 2.1],
		[0.3, 0.16, 1.0 + t * 0.05, t * 1.35 + 4.2],
	]
	for i in rings.size():
		var ring: Array = rings[i]
		var rx := px * float(ring[0]) * power
		var ry := px * float(ring[1]) * power
		var rot := float(ring[2])
		if not planets_only:
			var ink := Color(0.78, 0.86, 1.0, 0.75) if i != 1 else Color(0.95, 0.84, 0.55, 0.6)
			_draw_ellipse(center, rx, ry, rot, ink, 1.3)
		else:
			var spin := float(ring[3])
			var at := center + Vector2(cos(spin) * rx, sin(spin) * ry).rotated(rot)
			var rad := (2.6 + float(i)) * power
			var body := Color("c4a574")
			if i == 1:
				body = Color("6aa0d4")
			elif i == 2:
				body = Color("ece7dc")
			draw_circle(at, rad, body)

func _draw_wings(px: float, power: float, pet_id: int, gold: bool) -> void:
	var reach := px * 0.62 * power
	for side in [-1.0, 1.0]:
		var root := Vector2(side * px * 0.1, -px * 0.28)
		var tip := Vector2(side * reach, -px * 0.62)
		var mid := Vector2(side * reach * 0.92, -px * 0.32)
		var low := Vector2(side * reach * 0.62, -px * 0.08)
		var upper := Color("ffe08a") if gold else _rarity_color(10, pet_id + int(side) + 4)
		var lower := Color("e0a030") if gold else _rarity_color(10, pet_id + int(side) + 1)
		draw_colored_polygon(PackedVector2Array([root, tip, mid]), upper)
		draw_colored_polygon(PackedVector2Array([root, mid, low]), lower)

func _draw_halo(px: float, power: float, core: Color, edge: Color) -> void:
	var pulse := 1.0 + 0.06 * sin(_fx_time() * 3.0)
	var center := Vector2(0.0, -px * 0.74)
	_draw_ellipse(center, px * 0.2 * power * pulse, px * 0.055 * power * pulse, 0.0, edge, 3.0 * power)
	_draw_ellipse(center, px * 0.12 * power * pulse, px * 0.03 * power, 0.0, core, 1.5)

func _draw_lightning(px: float, power: float, pet_id: int) -> void:
	var flash := sin(_fx_time() * 18.0 + float(pet_id))
	if flash < 0.45:
		return
	var col := Color(1.0, 0.92, 0.45, (flash - 0.45) / 0.55)
	for bolt in 2:
		var side := -1.0 if bolt == 0 else 1.0
		var pts := PackedVector2Array()
		var at := Vector2(side * px * 0.15, -px * 0.7)
		pts.append(at)
		var dir := Vector2(side, 0.35).normalized()
		for step in 5:
			var wobble := sin(_fx_time() * 36.0 + float(step) * 2.2 + float(bolt)) * 7.0 * power
			at += dir * (px * 0.16 * power) + Vector2(-dir.y, dir.x) * wobble
			pts.append(at)
		draw_polyline(pts, col, 2.0 * power)

func _paint_ghosts(tex: Texture2D, px: float, pet_id: int, power: float) -> void:
	if not _moving_scene() or not motion_ghosts.has(pet_id):
		return
	var now := _fx_time()
	var list: Array = motion_ghosts[pet_id]
	var keep: Array = []
	for item in list:
		var ghost: Dictionary = item
		var age := now - float(ghost["t"])
		if age > 0.5 or age < 0.0:
			continue
		keep.append(ghost)
		var at: Vector2 = ghost["at"]
		var face := float(ghost["face"])
		var fade := (1.0 - age / 0.5) * 0.4 * power
		var col := _rarity_color(10, int(age * 18.0) + pet_id)
		col.a = clampf(fade, 0.0, 0.55)
		draw_set_transform(at, 0.0, Vector2(face, 1.0))
		draw_texture_rect(tex, Rect2(-px * 0.5, -px * 0.62, px, px), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	motion_ghosts[pet_id] = keep

func _remember_ghost(pet_id: int, at: Vector2, face: float) -> void:
	var now := _fx_time()
	if not motion_ghosts.has(pet_id):
		motion_ghosts[pet_id] = []
	var list: Array = motion_ghosts[pet_id]
	if not list.is_empty():
		var last: Dictionary = list[list.size() - 1]
		if now - float(last["t"]) < 0.06:
			return
	list.append({"t": now, "at": at, "face": face})
	if list.size() > 7:
		list.remove_at(0)

func _draw_catch_stars() -> void:
	var age := _fx_time() - Game.star_burst_at
	if age < 0.0 or age > 1.45:
		return
	var power := _effect_power(Game.star_burst_pet)
	var origin: Vector2 = Game.star_burst
	var count := maxi(24, int(round(52.0 * power)))
	for i in count:
		var fade := 1.0 - age / 1.45
		var spread := clampf(age / 0.28, 0.0, 1.0)
		var ang := float((i * 47) % 360) / 360.0 * TAU
		var dist := (70.0 + float((i * 97) % 620)) * spread * power
		var at := origin + Vector2(cos(ang), sin(ang)) * dist
		if i % 4 == 0:
			at = Vector2(float((i * 211) % 1280), float((i * 139) % 720))
			at = origin.lerp(at, spread)
		var col := _rarity_color(10, i)
		col.a = fade
		var r := (2.5 + float(i % 4)) * power * (0.6 + fade)
		draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), col, 2.0)
		draw_line(at + Vector2(0, -r), at + Vector2(0, r), col, 2.0)
		draw_line(at + Vector2(-r * 0.6, -r * 0.6), at + Vector2(r * 0.6, r * 0.6), col, 1.2)
		draw_line(at + Vector2(r * 0.6, -r * 0.6), at + Vector2(-r * 0.6, r * 0.6), col, 1.2)

func _draw_blink(px: float, color_index: int, pet_id: int) -> void:
	var coat := Game.color_of(color_index)
	var lid := Color(0.1, 0.07, 0.05, 0.95)
	if coat.get_luminance() < 0.28:
		lid = Color(0.86, 0.82, 0.74, 0.95)
	var species := 0
	if pet_id >= 0 and pet_id < Game.creatures.size():
		species = int(Game.creatures[pet_id].get("species", 0))
	var eye_w := maxf(3.0, round(px * 0.07))
	var eye_h := maxf(2.0, round(px * 0.03))
	var eyes := [
		[0.275, 0.26, 0.39],
		[0.388, 0.30, 0.48],
		[0.312, 0.36, 0.52],
		[0.463, 0.30, 0.46],
		[0.425, 0.38, 0.56],
		[0.463, 0.32, 0.52],
		[0.463, 0.32, 0.50],
		[0.463, 0.36, 0.50],
		[0.388, 0.36, 0.54],
		[0.463, 0.36, 0.52],
	]
	var row: Array = eyes[0]
	if species >= 0 and species < eyes.size():
		row = eyes[species]
	var eye_y := -px * 0.62 + float(row[0]) * px - eye_h * 0.5
	for slot in [1, 2]:
		var cx := -px * 0.5 + float(row[slot]) * px
		draw_rect(Rect2(cx - eye_w * 0.5, eye_y, eye_w, eye_h), lid)

func _clock(seconds: int) -> String:
	var mins: int = seconds / 60
	var secs: int = seconds % 60
	return "%d:%02d" % [mins, secs]

func _build_ui() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	_build_resource_bar()
	hint_label = _label(Vector2(16, 62), 900, 20)
	hint_label.visible = false
	toast_label = _label(Vector2(16, 600), 700, 24)
	toast_label.visible = false
	_build_chat()
	_build_build_buttons()
	hall_level = _label(Vector2(1040, 66), 90, 18)
	hall_up = _button("Up", Vector2(1130, 62), Vector2(130, 36), _upgrade_open_building)
	hall_up.add_theme_font_size_override("font_size", 16)
	worker_panel = _panel(Vector2(560, 80), Vector2(680, 500))
	worker_panel.z_index = 24
	worker_list = _list_in(worker_panel, "Hall workers")
	field_panel = _panel(Vector2(16, 78), Vector2(520, 410))
	field_list = _list_in(field_panel, "Field purchases")
	_build_deeds()
	_build_party()
	buildings_panel = _panel(Vector2(360, 70), Vector2(760, 470))
	building_list = _list_in(buildings_panel, "Buildings")
	intro_panel = Panel.new()
	note_panel = Panel.new()
	intro_panel.visible = false
	note_panel.visible = false
	spa_panel = _panel(Vector2(16, 64), Vector2(430, 390))
	spa_list = _list_in(spa_panel, "Kittens to treat")
	place_panel = _panel(Vector2(16, 64), Vector2(460, 420))
	place_body = _list_in(place_panel, "Building")
	back_button = _button("Back to farm", Vector2(1000, 560), Vector2(240, 52), func() -> void: Game.go("farm"))
	back_button.z_index = 40
	back_button.visible = false
	road_button = _button("Arena", Vector2(760, 560), Vector2(180, 52), _leave_road)
	road_button.z_index = 40
	road_button.visible = false
	side_button = _button("Stairway", Vector2(560, 560), Vector2(180, 52), func() -> void: Game.go("stair"))
	side_button.z_index = 40
	side_button.visible = false
	rail_button = _button("Raise rail", Vector2(980, 460), Vector2(260, 48), Game.upgrade_arena)
	garden_button = _button("Plant the other half", Vector2(860, 24), Vector2(380, 56), Game.upgrade_garden)
	train_panel = _panel(Vector2(760, 70), Vector2(480, 460))
	train_list = _list_in(train_panel, "Training dummy")
	arena_panel = _panel(Vector2(16, 70), Vector2(420, 460))
	arena_list = _list_in(arena_panel, "Arena")
	challenge_panel = _panel(Vector2(168, 78), Vector2(430, 470))
	challenge_panel.z_index = 8
	challenge_list = _list_in(challenge_panel, "Challenge")
	seed_panel = _panel(Vector2(790, 68), Vector2(460, 460))
	seed_panel.z_index = 8
	seed_list = _list_in(seed_panel, "Seeds")
	field_crew_panel = _panel(Vector2(16, 70), Vector2(280, 420))
	field_crew_panel.z_index = 8
	field_crew_list = _list_in(field_crew_panel, "Field crew")
	portal_panel = _panel(Vector2(16, 470), Vector2(300, 200))
	portal_panel.z_index = 8
	portal_list = _list_in(portal_panel, "Portal crew")
	retreat_button = _button("Retreat", Vector2(980, 520), Vector2(220, 48), Game.retreat)
	_build_menu()
	drag_label = Label.new()
	drag_label.z_index = 200
	drag_label.visible = false
	drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_label.add_theme_font_size_override("font_size", 16)
	drag_label.add_theme_color_override("font_color", Color("f4efe2"))
	layer.add_child(drag_label)

func _build_menu() -> void:
	menu_panel = Panel.new()
	menu_panel.position = Vector2(340, 80)
	menu_panel.size = Vector2(600, 520)
	menu_panel.add_theme_stylebox_override("panel", _box_style(Color("243028")))
	layer.add_child(menu_panel)
	var title := Label.new()
	title.text = "Petopia Universe"
	title.position = Vector2(40, 28)
	title.size = Vector2(520, 64)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("f4efe2"))
	menu_panel.add_child(title)
	var carry := Button.new()
	carry.text = "Continue"
	carry.position = Vector2(40, 120)
	carry.size = Vector2(520, 64)
	carry.add_theme_font_size_override("font_size", 26)
	carry.pressed.connect(Game.close_menu)
	menu_panel.add_child(carry)
	var fresh := Button.new()
	fresh.text = "New game"
	fresh.position = Vector2(40, 200)
	fresh.size = Vector2(520, 64)
	fresh.add_theme_font_size_override("font_size", 26)
	fresh.pressed.connect(_new_game)
	menu_panel.add_child(fresh)
	var character := Button.new()
	character.text = "Character"
	character.position = Vector2(40, 280)
	character.size = Vector2(520, 64)
	character.add_theme_font_size_override("font_size", 26)
	character.pressed.connect(func() -> void:
		menu_page = "character"
		_sync_menu()
	)
	menu_panel.add_child(character)
	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.position = Vector2(40, 360)
	settings_button.size = Vector2(520, 64)
	settings_button.add_theme_font_size_override("font_size", 26)
	settings_button.pressed.connect(func() -> void:
		menu_page = "settings"
		_sync_menu()
	)
	menu_panel.add_child(settings_button)
	var quit_button := Button.new()
	quit_button.text = "Close game"
	quit_button.position = Vector2(40, 440)
	quit_button.size = Vector2(520, 56)
	quit_button.add_theme_font_size_override("font_size", 26)
	quit_button.pressed.connect(_close_game)
	menu_panel.add_child(quit_button)
	_build_settings()
	_build_character()

func _build_settings() -> void:
	settings_panel = Panel.new()
	settings_panel.position = Vector2(340, 80)
	settings_panel.size = Vector2(600, 520)
	settings_panel.add_theme_stylebox_override("panel", _box_style(Color("243028")))
	settings_panel.visible = false
	layer.add_child(settings_panel)
	var title := Label.new()
	title.text = "Settings"
	title.position = Vector2(40, 24)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("f4efe2"))
	settings_panel.add_child(title)
	settings_master = _setting_row(settings_panel, "Master", 100, "audio", "master")
	settings_music = _setting_row(settings_panel, "Music", 180, "audio", "music")
	settings_sfx = _setting_row(settings_panel, "Effects", 260, "audio", "sfx")
	settings_full = Button.new()
	settings_full.position = Vector2(40, 340)
	settings_full.size = Vector2(520, 52)
	settings_full.add_theme_font_size_override("font_size", 22)
	settings_full.pressed.connect(_toggle_fullscreen)
	settings_panel.add_child(settings_full)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(40, 420)
	back.size = Vector2(520, 52)
	back.add_theme_font_size_override("font_size", 22)
	back.pressed.connect(func() -> void:
		menu_page = "root"
		_sync_menu()
	)
	settings_panel.add_child(back)

func _setting_row(parent: Control, caption: String, y: float, section: String, key: String) -> Label:
	var name_label := Label.new()
	name_label.text = caption
	name_label.position = Vector2(40, y)
	name_label.size = Vector2(180, 40)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color("f4efe2"))
	parent.add_child(name_label)
	var down := Button.new()
	down.text = "-"
	down.position = Vector2(230, y)
	down.size = Vector2(64, 44)
	down.pressed.connect(_nudge_setting.bind(section, key, -0.1))
	parent.add_child(down)
	var value := Label.new()
	value.position = Vector2(310, y)
	value.size = Vector2(120, 40)
	value.add_theme_font_size_override("font_size", 22)
	value.add_theme_color_override("font_color", Color("f4efe2"))
	parent.add_child(value)
	var up := Button.new()
	up.text = "+"
	up.position = Vector2(440, y)
	up.size = Vector2(64, 44)
	up.pressed.connect(_nudge_setting.bind(section, key, 0.1))
	parent.add_child(up)
	return value

func _nudge_setting(section: String, key: String, delta: float) -> void:
	var current := float(Game.settings.get_value(section, key, 1.0))
	Game.set_setting(section, key, clampf(current + delta, 0.0, 1.0))
	_sync_menu()

func _toggle_fullscreen() -> void:
	var on := bool(Game.settings.get_value("display", "fullscreen", true))
	Game.set_setting("display", "fullscreen", not on)
	_sync_menu()

func _build_character() -> void:
	character_panel = Panel.new()
	character_panel.position = Vector2(48, 64)
	character_panel.size = Vector2(1184, 560)
	character_panel.z_index = 80
	character_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	character_panel.add_theme_stylebox_override("panel", _box_style(Color("14110e")))
	character_panel.visible = false
	layer.add_child(character_panel)
	var title := Label.new()
	title.text = "Character"
	title.position = Vector2(40, 20)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("f4efe2"))
	character_panel.add_child(title)
	character_name = LineEdit.new()
	character_name.position = Vector2(40, 80)
	character_name.size = Vector2(520, 48)
	character_name.placeholder_text = "Keeper name"
	character_name.add_theme_font_size_override("font_size", 22)
	character_name.text_changed.connect(func(value: String) -> void:
		Game.set_setting("character", "name", value)
	)
	character_panel.add_child(character_name)
	keeper_view = TextureRect.new()
	keeper_view.position = Vector2(40, 140)
	keeper_view.size = Vector2(140, 220)
	keeper_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	keeper_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	character_panel.add_child(keeper_view)
	var swap := Button.new()
	swap.text = "Swap keeper"
	swap.position = Vector2(40, 370)
	swap.size = Vector2(140, 36)
	swap.pressed.connect(_swap_keeper)
	character_panel.add_child(swap)
	cat_view = TextureRect.new()
	cat_view.position = Vector2(260, 348)
	cat_view.size = Vector2(200, 170)
	cat_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cat_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cat_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cat_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	character_panel.add_child(cat_view)
	equip_box = Control.new()
	equip_box.position = Vector2(200, 78)
	equip_box.size = Vector2(250, 250)
	equip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_panel.add_child(equip_box)
	stash_root = Control.new()
	stash_root.position = Vector2(500, 110)
	stash_root.size = Vector2(640, 280)
	stash_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_panel.add_child(stash_root)
	var grid_title := Label.new()
	grid_title.text = "Bag"
	grid_title.position = Vector2(500, 72)
	grid_title.add_theme_font_size_override("font_size", 22)
	grid_title.add_theme_color_override("font_color", Color("f4efe2"))
	character_panel.add_child(grid_title)
	pet_box = VBoxContainer.new()
	pet_box.position = Vector2(520, 430)
	pet_box.size = Vector2(620, 90)
	character_panel.add_child(pet_box)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(40, 470)
	back.size = Vector2(200, 48)
	back.add_theme_font_size_override("font_size", 22)
	back.pressed.connect(func() -> void:
		bag_open = false
		menu_page = "root"
		_sync_menu()
	)
	character_panel.add_child(back)

func _sync_menu() -> void:
	if Game.at_menu:
		bag_open = false
	elif not Game.at_menu:
		menu_page = "root"
	var open := Game.at_menu
	if menu_panel:
		menu_panel.visible = open and menu_page == "root"
	if settings_panel:
		settings_panel.visible = open and menu_page == "settings"
	if character_panel:
		character_panel.visible = (open and menu_page == "character") or (not open and bag_open)
	if not open and not bag_open:
		return
	if settings_master:
		settings_master.text = "%d%%" % int(round(float(Game.settings.get_value("audio", "master", 1.0)) * 100.0))
		settings_music.text = "%d%%" % int(round(float(Game.settings.get_value("audio", "music", 0.8)) * 100.0))
		settings_sfx.text = "%d%%" % int(round(float(Game.settings.get_value("audio", "sfx", 0.8)) * 100.0))
	if settings_full:
		var on := bool(Game.settings.get_value("display", "fullscreen", true))
		settings_full.text = "Fullscreen on" if on else "Fullscreen off"
	if character_name and character_panel.visible and not character_name.has_focus():
		character_name.text = str(Game.settings.get_value("character", "name", "Keeper"))
	if character_panel and character_panel.visible:
		character_panel.move_to_front()
		var sig := _sheet_sig()
		if sig != gear_sig:
			gear_sig = sig
			slot_hits.clear()
			_fill_equips()
			_fill_stash()
		_fill_pets()
		_show_keeper()

func _show_keeper() -> void:
	if keeper_view == null:
		return
	var which := str(Game.settings.get_value("character", "sprite", "boy"))
	keeper_view.texture = tex_girl if which == "girl" else tex_boy
	if cat_view == null:
		return
	var pet: int = Game.first_caught()
	cat_view.texture = _cat_sprite(pet)

func _fill_equips() -> void:
	if equip_box == null or typeof(Game.save.get("gear")) != TYPE_DICTIONARY:
		return
	_clear(equip_box)
	var gear: Dictionary = Game.save["gear"]
	var slots: Array[String] = ["necklace", "main_hand", "clothes", "off_hand", "ring_1", "ring_2"]
	var names: Array[String] = ["Neck", "Main", "Armor", "Off", "Ring", "Ring"]
	var spots: Array[Vector2] = [
		Vector2(88, 4),
		Vector2(4, 84),
		Vector2(88, 84),
		Vector2(172, 84),
		Vector2(4, 168),
		Vector2(172, 168),
	]
	for i in range(slots.size()):
		var worn := str(gear.get(slots[i], ""))
		var caption := names[i] if worn == "" else worn
		_make_slot(equip_box, "gear", slots[i], spots[i], 64.0, caption, worn == "")

func _fill_stash() -> void:
	if stash_root == null:
		return
	_clear(stash_root)
	var cols := 8
	var rows := 4
	var cell := 68.0
	var bag: Array = Game.save.get("bag", []) if typeof(Game.save.get("bag")) == TYPE_ARRAY else []
	for i in range(cols * rows):
		var caption := ""
		var key := "drop"
		var empty := true
		if i < bag.size():
			caption = str(bag[i])
			key = str(i)
			empty = false
		_make_slot(stash_root, "bag", key, Vector2(float(i % cols) * cell, float(int(i / cols)) * cell), 64.0, caption, empty)

func _swap_keeper() -> void:
	var which := str(Game.settings.get_value("character", "sprite", "boy"))
	Game.set_setting("character", "sprite", "boy" if which == "girl" else "girl")
	_show_keeper()

func _fill_pets() -> void:
	if pet_box == null:
		return
	_clear(pet_box)
	var rows: Array = Game.active_pet_rows()
	if rows.is_empty():
		var none := Label.new()
		none.text = "No pet is working or fighting."
		none.add_theme_font_size_override("font_size", 16)
		none.add_theme_color_override("font_color", Color("f4efe2"))
		pet_box.add_child(none)
		return
	for item in rows:
		var row: Dictionary = item
		var line := HBoxContainer.new()
		line.add_child(_name_node(str(row["name"]).substr(0, 12), int(row.get("rarity", 0)), 14))
		var lv := Label.new()
		lv.text = "%d/%d" % [int(row["lv"]), int(row["cap"])]
		lv.custom_minimum_size = Vector2(52, 22)
		lv.add_theme_font_size_override("font_size", 14)
		lv.add_theme_color_override("font_color", Color("f4efe2"))
		line.add_child(lv)
		var hp_text := "%d/%d" % [int(row["hp"]), int(row["max"])] if bool(row["combat"]) else str(int(row["max"]))
		_stat_bit(line, icon_heart, hp_text)
		_stat_bit(line, icon_swords, str(int(row["atk"])))
		_stat_bit(line, icon_shield, str(int(row["def"])))
		_stat_bit(line, icon_boots, str(int(row["spd"])))
		pet_box.add_child(line)

func _stat_bit(line: HBoxContainer, icon: Texture2D, value: String) -> void:
	if icon != null:
		var pic := TextureRect.new()
		pic.texture = icon
		pic.custom_minimum_size = Vector2(22, 22)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(pic)
	var label := Label.new()
	label.text = value
	label.custom_minimum_size = Vector2(42, 22)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("f4efe2"))
	line.add_child(label)

func _close_game() -> void:
	Game.write_save()
	get_tree().quit()

func _gear_text(gear: Dictionary, key: String) -> String:
	var item := str(gear.get(key, ""))
	if item == "":
		return "empty"
	return item

func _new_game() -> void:
	Game.at_menu = false
	Game.start_over()

func _build_resource_bar() -> void:
	var bar := Panel.new()
	bar.position = Vector2(8, 6)
	bar.size = Vector2(1264, 50)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2433")
	style.border_color = Color("e2c48a")
	style.set_border_width_all(4)
	bar.add_theme_stylebox_override("panel", style)
	layer.add_child(bar)
	res_treats = _chip(bar, Vector2(16, 10), Color("f2a3c7"))
	res_gold = _chip(bar, Vector2(210, 10), Color("f0d056"))
	res_wood = _chip(bar, Vector2(390, 10), Color("a56a3a"))
	res_stone = _chip(bar, Vector2(570, 10), Color("b7b7b7"))
	res_gems = _chip(bar, Vector2(700, 10), Color("d7f4ff"))
	res_gems.size = Vector2(70, 30)
	res_known = _chip(bar, Vector2(780, 10), Color("f4efe2"))
	res_known.size = Vector2(180, 30)
	var bag_button := Button.new()
	bag_button.text = "Bag"
	bag_button.position = Vector2(980, 6)
	bag_button.size = Vector2(160, 36)
	bag_button.add_theme_font_size_override("font_size", 20)
	if icon_bag != null:
		bag_button.icon = icon_bag
		bag_button.expand_icon = true
	bag_button.pressed.connect(_toggle_bag)
	bar.add_child(bag_button)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.position = Vector2(1168, 6)
	close_button.size = Vector2(80, 36)
	close_button.add_theme_font_size_override("font_size", 22)
	close_button.pressed.connect(Game.open_menu)
	bar.add_child(close_button)
	treats_label = res_treats

func _toggle_bag() -> void:
	if Game.at_menu:
		menu_page = "character"
		_sync_menu()
		return
	bag_open = not bag_open
	_sync_menu()

func _build_chat() -> void:
	chat_panel = Panel.new()
	chat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_panel.z_index = 20
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	chat_panel.offset_left = 0
	chat_panel.offset_right = 0
	chat_panel.offset_top = -118
	chat_panel.offset_bottom = 0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.64)
	style.border_color = Color("e2c48a")
	style.set_border_width_all(4)
	style.set_content_margin_all(12)
	chat_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(chat_panel)
	chat_label = Label.new()
	chat_label.position = Vector2(16, 14)
	chat_label.size = Vector2(860, 96)
	chat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_label.add_theme_font_size_override("font_size", 16)
	chat_label.add_theme_color_override("font_color", Color("f4efe2"))
	chat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_panel.add_child(chat_label)
	skip_button = Button.new()
	skip_button.text = "Skip tutorial"
	skip_button.position = Vector2(860, 50)
	skip_button.size = Vector2(180, 36)
	skip_button.add_theme_font_size_override("font_size", 16)
	skip_button.pressed.connect(Game.skip_tutorial)
	chat_panel.add_child(skip_button)
	chat_button = Button.new()
	chat_button.position = Vector2(1060, 50)
	chat_button.size = Vector2(180, 36)
	chat_button.add_theme_font_size_override("font_size", 16)
	chat_button.pressed.connect(_chat_advance)
	chat_panel.add_child(chat_button)
	soon_button = Button.new()
	soon_button.text = "Go"
	soon_button.position = Vector2(860, 8)
	soon_button.size = Vector2(120, 36)
	soon_button.visible = false
	soon_button.add_theme_font_size_override("font_size", 16)
	soon_button.pressed.connect(_go_soon)
	chat_panel.add_child(soon_button)
	_pin_chat()

func _pin_chat() -> void:
	if chat_panel == null:
		return
	var width := chat_panel.size.x
	if width < 200.0:
		width = 1280.0
	chat_label.size.x = maxf(200.0, width - 420.0)
	if skip_button:
		skip_button.position = Vector2(width - 380, 40)
	if chat_button:
		chat_button.position = Vector2(width - 190, 70)
	if soon_button:
		soon_button.position = Vector2(width - 320, 70)

func _build_build_buttons() -> void:
	for i in range(6):
		var button := Button.new()
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.z_index = 12
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", Color("f4efe2"))
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.1, 0.08, 0.06, 0.94)
		plate.border_color = Color("e2c48a")
		plate.set_border_width_all(3)
		plate.set_content_margin_all(6)
		button.add_theme_stylebox_override("normal", plate)
		button.add_theme_stylebox_override("hover", plate)
		button.add_theme_stylebox_override("pressed", plate)
		button.visible = false
		button.pressed.connect(Game.buy_building.bind(i))
		layer.add_child(button)
		build_buttons.append(button)

func _sync_build_buttons() -> void:
	if build_buttons.is_empty() or Game.save.is_empty():
		return
	var show := not Game.at_menu and Game.scene_id == "farm" and not bag_open
	var buildings: Array = Game.data["buildings"]
	for i in range(build_buttons.size()):
		var button: Button = build_buttons[i]
		var rect: Rect2 = Game.building_rect(i)
		var level := 0
		if i < Game.save["buildings"].size():
			level = int(Game.save["buildings"][i])
		button.visible = show and level <= 0 and rect.size.x > 1.0 and i < buildings.size()
		if not button.visible:
			continue
		button.position = rect.position
		button.size = rect.size
		var lock := Game.building_lock(i)
		if lock != "":
			button.text = "%s\nNot yet" % str(buildings[i]["name"])
		else:
			button.text = "%s\n%d treats" % [str(buildings[i]["name"]), Game.building_cost_of(i)]

func _go_soon() -> void:
	var place := Game.soonest_place()
	if place != "":
		Game.go(place)

func _chat_advance() -> void:
	var step: int = int(Game.save.get("tutorial_step", 0))
	if step == 0:
		Game.dismiss_intro()
	elif str(Game.save.get("guide_now", "")) != "":
		Game.dismiss_guide()

func _sync_chat() -> void:
	if chat_panel == null or Game.save.is_empty():
		return
	if Game.at_menu:
		chat_panel.visible = false
		return
	chat_panel.visible = true
	var step: int = int(Game.save.get("tutorial_step", 0))
	var guide := str(Game.save.get("guide_now", ""))
	skip_button.visible = step == 0
	if step == 0:
		chat_label.text = "Animals step out of the grass. Catch one, then follow the notes. The farm is north and the Town Hall is already built."
		chat_button.visible = true
		chat_button.text = "Okay"
		if soon_button:
			soon_button.visible = false
	elif step < 6:
		chat_label.text = Game.hint()
		chat_button.visible = false
		if soon_button:
			soon_button.visible = false
	elif guide != "":
		chat_label.text = Game.guide_line()
		chat_button.visible = true
		chat_button.text = "Okay"
		if soon_button:
			soon_button.visible = false
	else:
		var body := Game.chat_body()
		chat_label.text = body if body != "" else Game.hint()
		chat_button.visible = false
		if soon_button:
			soon_button.visible = Game.soonest_place() != ""

func _chip(parent: Control, pos: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(200, 30)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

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
	title_label.add_theme_font_size_override("font_size", 18)
	box.add_child(title_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(panel.size.x - 24, panel.size.y - 52)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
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

func _upgrade_open_building() -> void:
	var index: int = _building_index(Game.scene_id)
	if index >= 0:
		Game.buy_building(index)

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

func _clear(list: Node) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.free()

func _fill_deeds() -> void:
	if deed_list == null:
		return
	_clear(deed_list)
	_mark_tabs()
	var done := 0
	var total := 0
	for deed in Game.data["deeds"]:
		if bool(deed["hidden"]):
			continue
		total += 1
		if Game.save["achievements"].has(deed["id"]):
			done += 1
	var bar := Label.new()
	bar.text = "%d / %d shown     stardust %s" % [done, total, str(Game.save["stardust"])]
	bar.add_theme_font_size_override("font_size", 18)
	bar.add_theme_color_override("font_color", Color("3a2a1a"))
	deed_list.add_child(bar)
	var found := 0
	for deed in Game.data["deeds"]:
		if Game.deed_group(str(deed["id"])) != deed_tab:
			continue
		found += 1
		var earned: bool = Game.save["achievements"].has(deed["id"])
		var sealed: bool = bool(deed["hidden"]) and not earned
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_theme_stylebox_override("panel", _box_style(Color("e7d7b4")))
		row.custom_minimum_size = Vector2(420, 72)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_STOP
		line.add_theme_constant_override("separation", 10)
		row.add_child(line)
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		if sealed:
			label.text = "Sealed\nA hidden page. It names itself once you earn it."
		else:
			label.text = "%s\n%s" % [deed["name"], deed["hint"]]
		label.custom_minimum_size = Vector2(280, 60)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color("3a2a1a"))
		line.add_child(label)
		if not sealed:
			var claimed: bool = Game.save["deed_claimed"].has(deed["id"])
			if earned and not claimed:
				var button := Button.new()
				var reward: int = 8 if str(deed["id"]) == "first" else maxi(2, int(deed["dust"]))
				button.text = "Claim %d" % reward
				button.custom_minimum_size = Vector2(110, 48)
				button.add_theme_font_size_override("font_size", 16)
				button.pressed.connect(Game.claim.bind(str(deed["id"])))
				line.add_child(button)
			elif claimed:
				var state := Label.new()
				state.mouse_filter = Control.MOUSE_FILTER_IGNORE
				state.text = "Claimed"
				state.add_theme_font_size_override("font_size", 16)
				state.add_theme_color_override("font_color", Color("6a5030"))
				line.add_child(state)
		deed_list.add_child(row)
	if found == 0:
		var empty := Label.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.text = "Nothing on this page yet."
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", Color("3a2a1a"))
		deed_list.add_child(empty)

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
		label.text = "%s  %d/%d\n%s" % [building["name"], level, Game._building_cap(i), building["blurb"]]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(560, 72)
		label.add_theme_font_size_override("font_size", 18)
		line.add_child(label)
		if level < Game._building_cap(i):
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
		empty.custom_minimum_size = Vector2(380, 40)
		empty.add_theme_font_size_override("font_size", 16)
		spa_list.add_child(empty)
	else:
		for id in ids:
			var pet_id: int = int(id)
			var creature: Dictionary = Game.creatures[pet_id]
			var cost: int = Game._care_cost(int(creature["rarity"]), int(Game.save["buildings"][4]))
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _box_style(Color(0.16, 0.13, 0.09, 0.96)))
			var line := HBoxContainer.new()
			row.add_child(line)
			line.add_child(_name_node(str(creature["name"]), int(creature["rarity"]), 16))
			var button := Button.new()
			button.text = "Tend %d" % cost
			button.custom_minimum_size = Vector2(110, 32)
			button.add_theme_font_size_override("font_size", 14)
			button.pressed.connect(Game.tend.bind(pet_id))
			line.add_child(button)
			spa_list.add_child(row)
	_fill_crew(spa_list, "spa")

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
	level_label.text = "Level %d / %d" % [level, Game._building_cap(index)]
	level_label.add_theme_font_size_override("font_size", 24)
	place_body.add_child(level_label)
	if level < Game._building_cap(index):
		var button := Button.new()
		button.text = "Build" if level == 0 else "Upgrade  %d treats" % Game.building_cost_of(index)
		if level == 0:
			button.text = "Build for %d treats" % Game.building_cost_of(index)
		button.custom_minimum_size = Vector2(320, 56)
		button.pressed.connect(Game.buy_building.bind(index))
		place_body.add_child(button)
	if Game.scene_id == "shop" and level > 0:
		var scoop := Button.new()
		scoop.text = "Buy treat scoop  3 treats"
		scoop.custom_minimum_size = Vector2(360, 52)
		scoop.pressed.connect(Game.buy_scoop)
		place_body.add_child(scoop)
	if Game.scene_id == "smith" and level > 0:
		var mallet := Button.new()
		mallet.text = "Buy wooden mallet  8 treats"
		mallet.custom_minimum_size = Vector2(360, 52)
		mallet.pressed.connect(Game.buy_mallet)
		place_body.add_child(mallet)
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
			place_body.add_child(_name_node(str(Game.creatures[i]["name"]), int(Game.creatures[i]["rarity"]), 20))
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
	var crew_place := Game.scene_id
	if crew_place == "chamber":
		crew_place = "portal"
	if Game._staff_places().has(crew_place):
		_fill_crew(place_body, crew_place)

func _building_index(id: String) -> int:
	var buildings: Array = Game.data["buildings"]
	for i in range(buildings.size()):
		if str(buildings[i]["id"]) == id:
			return i
	return -1

func _fill_field() -> void:
	_clear(field_list)
	var link := Label.new()
	var wood_m: float = float(Game.save.get("forest_best", 0)) * 0.25
	var stone_m: float = float(Game.save.get("mine_best", 0)) * 0.25
	link.text = "Forest best adds %.2f wood/min. Mine best adds %.2f stone/min. Standing in those regions no longer pays by itself." % [wood_m, stone_m]
	link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link.custom_minimum_size = Vector2(480, 56)
	link.add_theme_font_size_override("font_size", 15)
	field_list.add_child(link)
	var keys: Array[String] = ["bushes", "treats", "gold", "wood", "stone", "gems", "offline_hours", "offline_rate"]
	for key in keys:
		var rank: int = Game.field_rank(key)
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s  %d/100" % [Game._field_name(key), rank]
		label.custom_minimum_size = Vector2(280, 36)
		label.add_theme_font_size_override("font_size", 16)
		row.add_child(label)
		if rank < 100:
			var button := Button.new()
			var need: int = rank + 1
			if int(Game.save["buildings"][5]) < need:
				button.text = "Needs Lv %d" % need
				button.disabled = true
			else:
				button.text = "Buy %d" % Game.field_cost(key, rank)
				button.pressed.connect(Game.buy_field.bind(key))
			button.custom_minimum_size = Vector2(150, 36)
			button.add_theme_font_size_override("font_size", 14)
			row.add_child(button)
		field_list.add_child(row)
	_fill_crew(field_list, "tomorrow")

func _fill_desk(index: int) -> void:
	var header := Label.new()
	header.text = "Desk"
	header.add_theme_font_size_override("font_size", 22)
	place_body.add_child(header)
	var sitting: int = Game.desk_pet(index)
	var desk := Button.new()
	if sitting >= 0 and sitting < Game.creatures.size():
		desk.text = "Send %s back" % str(Game.creatures[sitting]["name"])
	else:
		desk.text = "Desk is empty"
		desk.disabled = true
	desk.custom_minimum_size = Vector2(360, 44)
	desk.pressed.connect(Game.assign_desk.bind(index, -1))
	place_body.add_child(desk)
	var shown := 0
	var awakened: Array = Game.save["awakened"]
	for i in range(awakened.size()):
		if int(awakened[i]) <= 0 or i >= Game.creatures.size():
			continue
		if Game._worker_slot(i) >= 0:
			continue
		var line := HBoxContainer.new()
		line.add_child(_name_node(str(Game.creatures[i]["name"]), int(Game.creatures[i]["rarity"]), 16))
		var pick := Button.new()
		pick.text = "Assign"
		pick.custom_minimum_size = Vector2(120, 36)
		pick.pressed.connect(Game.assign_desk.bind(index, i))
		line.add_child(pick)
		place_body.add_child(line)
		shown += 1
		if shown >= 6:
			break
	if shown == 0 and sitting < 0:
		var none := Label.new()
		none.text = "Awaken a pet in the spa. A click sends a party pet to a desk."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		place_body.add_child(none)

func _fill_workers() -> void:
	_clear(worker_list)
	var shut := Button.new()
	shut.text = "Close desks"
	shut.custom_minimum_size = Vector2(180, 36)
	shut.pressed.connect(func() -> void:
		Game.workers_open = false
		Game.changed.emit()
	)
	worker_list.add_child(shut)
	_fill_crew(worker_list, "hall")

func _fill_train() -> void:
	_clear(train_list)
	train_bars.clear()
	var level := Game.yard_level()
	var head := Label.new()
	head.text = "Yard %d/100    slots %d/6\nShort visits pay a little more XP per second. A long drill pays much more if you will be away." % [level, Game.train_slots()]
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(430, 64)
	head.add_theme_font_size_override("font_size", 15)
	head.add_theme_color_override("font_color", Color("f4efe2"))
	train_list.add_child(head)
	if level < 100:
		var raise := Button.new()
		raise.text = "Raise yard  %d treats" % Game.yard_cost(level)
		raise.custom_minimum_size = Vector2(280, 36)
		raise.pressed.connect(Game.upgrade_yard)
		train_list.add_child(raise)
	var now := Time.get_unix_time_from_system()
	for item in Game._drill_list():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var drill: Dictionary = item
		var pet_id := int(drill.get("id", -1))
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var left := maxi(0, int(ceil(float(drill.get("ready", now)) - now)))
		var row := Label.new()
		row.text = "%s  %s  %s" % [str(Game.creatures[pet_id]["name"]), str(drill.get("len", "")), _clock(left)]
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", Color("f4efe2"))
		train_list.add_child(row)
	var ids: Array = Game.roster_ids()
	if ids.is_empty() and Game._drill_list().is_empty():
		var empty := Label.new()
		empty.text = "Catch a pet. Free pets join the party, and the party trains here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(440, 50)
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", Color("f4efe2"))
		train_list.add_child(empty)
		return
	for id in ids:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		if Game.train_ids.has(pet_id):
			continue
		var creature: Dictionary = Game.creatures[pet_id]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		line.add_child(_name_node(str(creature["name"]).substr(0, 12), int(creature["rarity"]), 14))
		var busy := Game.job_of(pet_id)
		for kind in ["short", "mid", "long"]:
			var button := Button.new()
			button.text = kind.capitalize()
			button.disabled = busy != ""
			button.custom_minimum_size = Vector2(70, 32)
			button.add_theme_font_size_override("font_size", 13)
			button.pressed.connect(Game.start_drill.bind(pet_id, kind))
			line.add_child(button)
		train_list.add_child(line)
	_fill_crew(train_list, "train")

func _fill_arena() -> void:
	_clear(arena_list)
	var battle: Dictionary = Game.save["battle"]
	if Game.battle_running():
		var running := Label.new()
		running.text = "A %s battle is in progress." % str(battle.get("mode", ""))
		running.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		running.custom_minimum_size = Vector2(400, 60)
		arena_list.add_child(running)
		_fill_crew(arena_list, "arena")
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
	var ids: Array = Game.roster_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "Put pets in the party at the Town Hall before a fight."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		arena_list.add_child(empty)
	for id in ids:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var creature: Dictionary = Game.creatures[pet_id]
		var line := HBoxContainer.new()
		line.add_child(_name_node(str(creature["name"]), int(creature["rarity"]), 16))
		var lv := Label.new()
		lv.text = "Lv %d" % Game.pet_level(pet_id)
		lv.custom_minimum_size = Vector2(64, 40)
		lv.add_theme_font_size_override("font_size", 16)
		lv.add_theme_color_override("font_color", Color("f4efe2"))
		line.add_child(lv)
		var button := Button.new()
		var busy := Game.job_of(pet_id)
		button.text = "Out" if picked.has(pet_id) else ("Busy" if busy != "" else "Bring")
		button.disabled = busy != "" and not picked.has(pet_id)
		button.custom_minimum_size = Vector2(110, 40)
		button.pressed.connect(Game.toggle_pick.bind(pet_id))
		line.add_child(button)
		arena_list.add_child(line)
	var mode_now := Game.pending_mode
	for tier in range(1, 11):
		var fight := Button.new()
		var asked: int = Game.tier_level(tier)
		var open: bool = Game.tier_unlocked(mode_now, tier)
		var cleared: bool = mode_now == "active" or mode_now == "passive"
		if cleared:
			cleared = Game.clears_of(mode_now) >= tier
		var mark := ""
		if mode_now != "active" and mode_now != "passive":
			mark = "  pick a mode"
		elif not open:
			mark = "  locked"
		elif cleared:
			mark = "  cleared"
		fight.text = "%s   pets %d%s" % [Game.tier_name(tier), asked, mark]
		fight.custom_minimum_size = Vector2(400, 40)
		fight.add_theme_font_size_override("font_size", 14)
		fight.disabled = not open
		fight.pressed.connect(Game.start_battle.bind(tier))
		arena_list.add_child(fight)
	var tip := Label.new()
	tip.text = "Active notes start white. Click when they turn green, yellow, or red. Later dummies use faster, smaller notes. Passive dummies do not hit back. Six pets of the asked level finish one in about five minutes. Three still win, slower. Win a dummy to open the next one in that mode."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(380, 120)
	tip.add_theme_font_size_override("font_size", 15)
	arena_list.add_child(tip)
	_fill_crew(arena_list, "arena")

func _refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_refresh_now")

func _refresh_now() -> void:
	_refresh_queued = false
	if Game.save.is_empty() or res_treats == null:
		return
	res_treats.text = "Treats %d" % int(Game.save["treats"])
	res_gold.text = "Gold %d" % int(Game.save.get("gold", 0))
	res_wood.text = "Wood %d" % int(Game.save.get("wood", 0))
	res_stone.text = "Stone %d" % int(Game.save.get("stone", 0))
	res_gems.text = "Gems %d" % int(Game.save.get("gems", 0))
	res_known.text = "Known %d/1000" % int(Game.save.get("discovered", 0))
	_sync_build_buttons()
	_sync_menu()
	var playing: bool = not Game.at_menu
	var sheet := _sheet_open()
	if not playing:
		deeds_panel.visible = false
		buildings_panel.visible = false
	var inside: bool = Game._is_building(Game.scene_id)
	var here: int = _building_index(Game.scene_id)
	var in_place: bool = playing and here >= 0 and not sheet
	hall_level.visible = in_place
	hall_up.visible = in_place and int(Game.save["buildings"][here]) < Game._building_cap(here)
	if in_place:
		hall_level.text = "Lv %d" % int(Game.save["buildings"][here])
		if hall_up.visible:
			hall_up.text = "Up %d" % Game.building_cost_of(here)
	deeds_panel.visible = playing and Game.scene_id == "hall" and not sheet
	party_panel.visible = playing and Game.scene_id == "hall" and not sheet and not Game.workers_open
	worker_panel.visible = playing and Game.scene_id == "hall" and Game.workers_open and not sheet
	var outing := playing and not sheet and (Game.scene_id == "mine" or Game.scene_id == "forest")
	back_button.visible = playing and not sheet and (inside or outing)
	back_button.text = "Back to farm"
	if outing:
		back_button.position = Vector2(960, 560)
		back_button.size = Vector2(200, 52)
	else:
		back_button.position = Vector2(1000, 560)
		back_button.size = Vector2(240, 52)
	var road := ""
	if Game.scene_id == "mine":
		road = "arena"
	elif Game.scene_id == "forest":
		road = "portal"
	road_button.visible = outing and road != "" and Game.place_open(road)
	if road_button.visible:
		road_button.text = "Arena" if road == "arena" else "Portal"
		road_button.position = Vector2(760, 560)
	side_button.visible = outing and Game.place_open("stair")
	rail_button.visible = playing and Game.scene_id == "arena" and int(Game.save.get("arena_rail", 0)) < 40 and not sheet
	if rail_button.visible:
		var level: int = int(Game.save.get("arena_rail", 0))
		rail_button.text = "Raise rail  %d" % Game.rail_cost(level)
	garden_button.visible = false
	spa_panel.visible = playing and Game.scene_id == "spa" and not sheet
	place_panel.visible = playing and inside and Game.scene_id != "spa" and Game.scene_id != "hall" and Game.scene_id != "tomorrow" and not sheet
	field_panel.visible = playing and Game.scene_id == "tomorrow" and not sheet
	train_panel.visible = playing and Game.scene_id == "train" and not sheet
	arena_panel.visible = playing and Game.scene_id == "arena" and not Game.battle_running() and not sheet
	retreat_button.visible = playing and Game.scene_id == "arena" and Game.battle_running() and not sheet
	challenge_panel.visible = playing and (Game.scene_id == "mine" or Game.scene_id == "forest") and not sheet
	seed_panel.visible = playing and Game.scene_id == "garden" and not sheet
	field_crew_panel.visible = playing and Game.scene_id == "field" and not sheet
	portal_panel.visible = playing and Game.scene_id == "portal" and not sheet
	if deeds_panel.visible:
		_fill_deeds()
	if buildings_panel.visible:
		_fill_buildings()
	if spa_panel.visible:
		_fill_spa()
	if place_panel.visible:
		_fill_place()
	if field_panel.visible:
		_fill_field()
	if worker_panel.visible:
		_fill_workers()
	if party_panel.visible:
		_fill_party()
	if train_panel.visible:
		_fill_train()
	if arena_panel.visible:
		_fill_arena()
	if challenge_panel.visible:
		_fill_runs()
	if seed_panel.visible:
		_fill_seeds()
	if field_crew_panel.visible:
		_clear(field_crew_list)
		_fill_crew(field_crew_list, "field")
	if portal_panel.visible:
		_clear(portal_list)
		_fill_crew(portal_list, "portal")
	queue_redraw()

func _build_party() -> void:
	party_panel = Panel.new()
	party_panel.position = Vector2(720, 68)
	party_panel.size = Vector2(540, 540)
	party_panel.visible = false
	party_panel.z_index = 6
	party_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	party_panel.add_theme_stylebox_override("panel", _box_style(Color(0.09, 0.08, 0.06, 0.94)))
	layer.add_child(party_panel)
	var title := Label.new()
	title.text = "Party"
	title.position = Vector2(16, 8)
	title.size = Vector2(500, 28)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("f4efe2"))
	party_panel.add_child(title)
	party_active = _party_column(Vector2(12, 40), "Active")
	party_bench = _party_column(Vector2(276, 40), "Bench")

func _party_column(pos: Vector2, title: String) -> VBoxContainer:
	var head := Label.new()
	head.text = title
	head.position = pos
	head.size = Vector2(240, 22)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", Color("e6c27a"))
	party_panel.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.position = pos + Vector2(0, 24)
	scroll.size = Vector2(250, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	party_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(230, 0)
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	return list

func _fill_party() -> void:
	_clear(party_active)
	_clear(party_bench)
	var active: Array = Game.roster_ids()
	var note := Label.new()
	note.text = "With you  %d/6" % active.size()
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color("f4efe2"))
	party_active.add_child(note)
	var home := Game._home_wait_id()
	if home >= 0 and home < Game.creatures.size():
		var waiting := Label.new()
		waiting.text = "%s is home. Swap puts them in and benches that pet." % str(Game.creatures[home]["name"])
		var extra: int = Game.home_queue_count()
		if extra > 0:
			waiting.text += " %d more are waiting." % extra
		waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		waiting.custom_minimum_size = Vector2(220, 48)
		waiting.add_theme_font_size_override("font_size", 13)
		waiting.add_theme_color_override("font_color", Color("f6e27a"))
		party_active.add_child(waiting)
	if active.is_empty():
		var empty := Label.new()
		empty.text = "Click a caught pet on the bench."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(220, 40)
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", Color("c8b89a"))
		party_active.add_child(empty)
	for id in active:
		party_active.add_child(_party_row(int(id), true))
	var bench_note := Label.new()
	bench_note.text = "Not in the party"
	bench_note.add_theme_font_size_override("font_size", 14)
	bench_note.add_theme_color_override("font_color", Color("f4efe2"))
	party_bench.add_child(bench_note)
	var shown := 0
	for id in Game.caught_ids():
		var pet_id := int(id)
		if Game.in_roster(pet_id):
			continue
		party_bench.add_child(_party_row(pet_id, false))
		shown += 1
		if shown >= 80:
			break
	if shown == 0:
		var none := Label.new()
		none.text = "Catch a pet in the field."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(220, 36)
		none.add_theme_font_size_override("font_size", 13)
		none.add_theme_color_override("font_color", Color("c8b89a"))
		party_bench.add_child(none)

func _party_row(pet_id: int, active: bool) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	var creature: Dictionary = Game.creatures[pet_id]
	line.add_child(_name_node(str(creature["name"]).substr(0, 14), int(creature["rarity"]), 13))
	var button := Button.new()
	var busy := Game.job_of(pet_id)
	if active:
		button.text = "Busy" if busy != "" else "Bench"
		button.disabled = busy != ""
	else:
		button.text = "Busy" if busy != "" else "Party"
		button.disabled = busy != ""
	button.custom_minimum_size = Vector2(70, 28)
	button.add_theme_font_size_override("font_size", 13)
	if not button.disabled:
		button.pressed.connect(Game.toggle_roster.bind(pet_id))
	line.add_child(button)
	if active and Game._home_wait_id() >= 0 and busy == "":
		var swap := Button.new()
		swap.text = "Swap"
		swap.custom_minimum_size = Vector2(64, 28)
		swap.add_theme_font_size_override("font_size", 13)
		swap.pressed.connect(Game.swap_home.bind(pet_id))
		line.add_child(swap)
	return line

func _build_deeds() -> void:
	deeds_panel = Panel.new()
	deeds_panel.position = Vector2(20, 68)
	deeds_panel.size = Vector2(500, 540)
	deeds_panel.visible = false
	deeds_panel.z_index = 6
	deeds_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("f3e6c8")
	paper.border_color = Color("8a7048")
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(6)
	deeds_panel.add_theme_stylebox_override("panel", paper)
	layer.add_child(deeds_panel)
	var title := Label.new()
	title.text = "World Atlas"
	title.position = Vector2(16, 10)
	title.size = Vector2(220, 36)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("3a2a1a"))
	deeds_panel.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(12, 52)
	tabs.size = Vector2(476, 36)
	tabs.add_theme_constant_override("separation", 4)
	deeds_panel.add_child(tabs)
	var names: Array[String] = ["general", "explore", "care", "combat", "hidden"]
	var labels: Array[String] = ["General", "Explore", "Care", "Combat", "Hidden"]
	deed_tab_buttons.clear()
	for i in range(names.size()):
		var button := Button.new()
		button.text = labels[i]
		button.custom_minimum_size = Vector2(90, 32)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(_set_deed_tab.bind(names[i]))
		tabs.add_child(button)
		deed_tab_buttons.append(button)
	deed_scroll = ScrollContainer.new()
	deed_scroll.position = Vector2(12, 96)
	deed_scroll.size = Vector2(476, 428)
	deed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deed_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	deeds_panel.add_child(deed_scroll)
	deed_list = VBoxContainer.new()
	deed_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deed_list.custom_minimum_size = Vector2(430, 0)
	deed_list.add_theme_constant_override("separation", 6)
	deed_scroll.add_child(deed_list)

func _set_deed_tab(tab: String) -> void:
	deed_tab = tab
	_fill_deeds()

func _mark_tabs() -> void:
	var names: Array[String] = ["general", "explore", "care", "combat", "hidden"]
	var labels: Array[String] = ["General", "Explore", "Care", "Combat", "Hidden"]
	for i in range(mini(deed_tab_buttons.size(), names.size())):
		var button: Button = deed_tab_buttons[i]
		var on: bool = deed_tab == names[i]
		button.text = ("> " if on else "") + labels[i]

func _deed_scroll_input(event: InputEvent) -> void:
	if deed_scroll == null or deeds_panel == null or not deeds_panel.visible:
		_deed_dragging = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and deed_scroll.get_global_rect().has_point(event.position):
			_deed_dragging = true
		elif not event.pressed:
			_deed_dragging = false
	elif event is InputEventMouseMotion and _deed_dragging:
		deed_scroll.scroll_vertical -= int(event.relative.y)

func _fill_runs() -> void:
	_clear(challenge_list)
	run_timer = null
	var place := Game.scene_id
	if place != "mine" and place != "forest":
		return
	if typeof(Game.save.get("runs")) != TYPE_DICTIONARY:
		return
	var goods := "stone" if place == "mine" else "wood"
	var run: Dictionary = Game.run_of(place)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(400, 52)
	note.add_theme_font_size_override("font_size", 15)
	note.text = "Up to 6 pets. Three at the asked level bring the %s. Each extra pet raises the bonus chance." % goods
	challenge_list.add_child(note)
	if int(run.get("level", 0)) > 0:
		if bool(run.get("ready", false)):
			var collect := Button.new()
			collect.text = "Collect"
			collect.custom_minimum_size = Vector2(400, 48)
			collect.pressed.connect(Game.collect_run.bind(place))
			challenge_list.add_child(collect)
		else:
			run_timer = Label.new()
			run_timer.add_theme_font_size_override("font_size", 20)
			run_timer.custom_minimum_size = Vector2(400, 36)
			challenge_list.add_child(run_timer)
			_track_run_timer()
		var who := Label.new()
		var names: PackedStringArray = PackedStringArray()
		for id in run["pets"]:
			var pet_id := int(id)
			if pet_id >= 0 and pet_id < Game.creatures.size():
				names.append("%s %d" % [str(Game.creatures[pet_id]["name"]).substr(0, 12), Game.pet_level(pet_id)])
		who.text = "Out: " + ", ".join(names)
		who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		who.custom_minimum_size = Vector2(400, 48)
		challenge_list.add_child(who)
		_fill_crew(challenge_list, place)
		return
	for level in range(1, 6):
		var line := HBoxContainer.new()
		var label := Label.new()
		var secs: int = Game.challenge_time(level)
		var pay := "1-2" if level == 1 else str(Game.challenge_pay(level))
		label.text = "Lv %d  pets %d+  %d:%02d  %s %s" % [level, Game.challenge_need(level), secs / 60, secs % 60, pay, goods]
		label.custom_minimum_size = Vector2(280, 32)
		label.add_theme_font_size_override("font_size", 14)
		line.add_child(label)
		var pick := Button.new()
		pick.text = "Picked" if run_pick == level else "Pick"
		pick.custom_minimum_size = Vector2(90, 32)
		pick.pressed.connect(_pick_run.bind(level))
		line.add_child(pick)
		challenge_list.add_child(line)
	var ids: Array = Game.roster_ids()
	var chosen: Array = run["pets"]
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "Put pets in the party at the Town Hall before sending them."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		challenge_list.add_child(empty)
	for id in ids:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= Game.creatures.size():
			continue
		var pet_line := HBoxContainer.new()
		pet_line.add_child(_name_node(str(Game.creatures[pet_id]["name"]).substr(0, 16), int(Game.creatures[pet_id]["rarity"]), 15))
		var pet_lv := Label.new()
		pet_lv.text = "Lv %d" % Game.pet_level(pet_id)
		pet_lv.custom_minimum_size = Vector2(56, 32)
		pet_lv.add_theme_font_size_override("font_size", 14)
		pet_line.add_child(pet_lv)
		var send := Button.new()
		var busy := Game.job_of(pet_id)
		send.text = "Out" if chosen.has(pet_id) else ("Busy" if busy != "" else "Send")
		send.disabled = busy != "" and not chosen.has(pet_id)
		send.custom_minimum_size = Vector2(90, 32)
		send.pressed.connect(Game.toggle_run_pet.bind(place, pet_id))
		pet_line.add_child(send)
		challenge_list.add_child(pet_line)
	var start := Button.new()
	start.text = "Start level %d" % run_pick
	start.custom_minimum_size = Vector2(400, 44)
	start.pressed.connect(func() -> void: Game.start_run(place, run_pick))
	challenge_list.add_child(start)
	_fill_crew(challenge_list, place)

func _pick_run(level: int) -> void:
	run_pick = level
	_fill_runs()

func _fill_seeds() -> void:
	_clear(seed_list)
	var level: int = Game.garden_level()
	var head := Label.new()
	head.text = "Garden %d/100    plots %d\nThe first plant is quick. After that, raising the garden shortens every crop." % [level, Game.plot_count()]
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(420, 56)
	head.add_theme_font_size_override("font_size", 15)
	seed_list.add_child(head)
	if level < 100:
		var raise := Button.new()
		raise.text = "Raise garden  %d treats" % Game.garden_cost(level)
		raise.custom_minimum_size = Vector2(420, 40)
		raise.pressed.connect(Game.upgrade_garden)
		seed_list.add_child(raise)
	var shown_next := false
	for row in Game._seed_rows():
		var kind := str(row["id"])
		var need: int = int(row["level"])
		if level < need:
			if not shown_next:
				var locked := Label.new()
				locked.text = "Next seed: %s at garden %d." % [str(row["name"]), need]
				locked.add_theme_font_size_override("font_size", 15)
				seed_list.add_child(locked)
				shown_next = true
			continue
		var secs: int = Game.grow_time(kind)
		_seed_buy(kind, str(row["name"]), int(row["gold"]), "%d:%02d" % [secs / 60, secs % 60], "%d treats" % int(row["pay"]), str(row["snack"]))
	var owned := Label.new()
	owned.text = "In the bag"
	owned.add_theme_font_size_override("font_size", 18)
	seed_list.add_child(owned)
	if typeof(Game.save.get("seeds")) != TYPE_DICTIONARY:
		_fill_crew(seed_list, "garden")
		return
	for row in Game._seed_rows():
		if level < int(row["level"]):
			continue
		var kind := str(row["id"])
		var count: int = int(Game.save["seeds"].get(kind, 0))
		var button := Button.new()
		var held: bool = str(Game.save.get("active_seed", "")) == kind
		button.text = "%s  x%d%s" % [str(row["name"]), count, "   in hand" if held else ""]
		button.custom_minimum_size = Vector2(420, 40)
		button.disabled = count <= 0
		button.pressed.connect(Game.arm_seed.bind(kind))
		seed_list.add_child(button)
	var waiting: String = str(Game.save.get("snack", {}).get("name", ""))
	if waiting != "":
		var armed := Label.new()
		armed.text = "%s is ready for the next fight or trip." % waiting
		armed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		armed.custom_minimum_size = Vector2(420, 36)
		seed_list.add_child(armed)
	_fill_crew(seed_list, "garden")

func _seed_buy(kind: String, title: String, cost: int, time_label: String, pay: String, snack: String = "") -> void:
	var button := Button.new()
	button.text = "%s    %d gold    %s    %s" % [title, cost, time_label, pay]
	if snack != "":
		button.text += "\nsometimes a %s" % snack
	button.custom_minimum_size = Vector2(420, 52)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(Game.buy_seed.bind(kind))
	seed_list.add_child(button)

func _fill_crew(parent: Node, place: String) -> void:
	var header := Label.new()
	header.text = "Crew  %d/6    %s %d" % [Game.staff_slots(place), Game.place_title(place), Game.place_level(place)]
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.custom_minimum_size = Vector2(260, 36)
	header.add_theme_font_size_override("font_size", 15)
	parent.add_child(header)
	var note := Label.new()
	note.text = "The supervisor learns the full amount. The other desks learn half. Choose a pet, then an open desk."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(260, 48)
	note.add_theme_font_size_override("font_size", 13)
	parent.add_child(note)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 4)
	parent.add_child(slots)
	for i in range(6):
		var seat := Button.new()
		seat.custom_minimum_size = Vector2(64, 48)
		seat.add_theme_font_size_override("font_size", 11)
		if i >= Game.staff_slots(place):
			seat.text = Game.staff_open_at(place, i)
			seat.disabled = true
		else:
			var pet_id: int = Game.staff_pet(place, i)
			if pet_id >= 0 and pet_id < Game.creatures.size():
				seat.text = str(Game.creatures[pet_id]["name"]).substr(0, 8)
			elif i == 0:
				seat.text = "Super"
			else:
				seat.text = "Open"
			seat.pressed.connect(_seat_pressed.bind(place, i))
		slots.add_child(seat)
	var found := 0
	var awakened: Array = Game.save["awakened"]
	for i in range(awakened.size()):
		if int(awakened[i]) <= 0 or i >= Game.creatures.size():
			continue
		if Game._worker_slot(i) >= 0:
			continue
		var line := HBoxContainer.new()
		line.add_child(_name_node(str(Game.creatures[i]["name"]).substr(0, 12), int(Game.creatures[i]["rarity"]), 14))
		var pick := Button.new()
		pick.text = "Chosen" if Game.hall_pick == i else "Choose"
		pick.custom_minimum_size = Vector2(80, 28)
		pick.pressed.connect(Game.pick_worker.bind(i))
		line.add_child(pick)
		parent.add_child(line)
		found += 1
		if found >= 6:
			break

func _seat_pressed(place: String, slot: int) -> void:
	if Game.staff_pet(place, slot) >= 0:
		Game.assign_staff(place, slot, -1)
	elif Game.hall_pick >= 0:
		Game.assign_staff(place, slot, Game.hall_pick)
	else:
		Game.tell("Choose a pet first.")

func _make_slot(parent: Control, kind: String, key: String, at: Vector2, wide: float, caption: String, empty: bool) -> void:
	var slot := Panel.new()
	slot.position = at
	slot.size = Vector2(wide, 64)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.add_theme_stylebox_override("panel", _slot_style(empty))
	slot.gui_input.connect(_slot_input.bind(kind, key))
	parent.add_child(slot)
	var label := Label.new()
	label.position = Vector2(4, 6)
	label.size = Vector2(wide - 8, 52)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = caption
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("8a7048") if empty else Color("2a2118"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(label)
	slot_hits.append({"kind": kind, "key": key, "node": slot})

func _slot_style(empty: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("efe6d2") if empty else Color("f7f1e4")
	style.border_color = Color("8a7048")
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	return style

func _slot_input(event: InputEvent, kind: String, key: String) -> void:
	if not (event is InputEventMouseButton):
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var item_name := _item_at(kind, key)
	if item_name == "":
		return
	if kind == "bag" and not Game.seed_row(item_name).is_empty() and str(Game.seed_row(item_name).get("snack", "")) == item_name:
		Game.use_snack(int(key))
		get_viewport().set_input_as_handled()
		return
	drag_kind = kind
	drag_key = key
	get_viewport().set_input_as_handled()

func _item_at(kind: String, key: String) -> String:
	if kind == "gear":
		if typeof(Game.save.get("gear")) != TYPE_DICTIONARY:
			return ""
		return str(Game.save["gear"].get(key, ""))
	if key == "drop":
		return ""
	var bag: Array = Game.save.get("bag", []) if typeof(Game.save.get("bag")) == TYPE_ARRAY else []
	var index := int(key)
	if index < 0 or index >= bag.size():
		return ""
	return str(bag[index])

func _finish_drag(at: Vector2) -> void:
	var src_kind := drag_kind
	var src_key := drag_key
	drag_kind = ""
	drag_key = ""
	if src_kind == "":
		return
	var dst_kind := ""
	var dst_key := ""
	for hit in slot_hits:
		var row: Dictionary = hit
		var node: Object = row.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var slot := node as Control
		if slot != null and slot.get_global_rect().has_point(at):
			dst_kind = str(row["kind"])
			dst_key = str(row["key"])
			break
	if dst_kind == "":
		if src_kind == "gear":
			Game.move_item(src_kind, src_key, "bag", "end")
		return
	Game.move_item(src_kind, src_key, dst_kind, dst_key)

func _sheet_open() -> bool:
	return bag_open or (Game.at_menu and menu_page == "character")

func _sheet_sig() -> String:
	return JSON.stringify(Game.save.get("gear", {})) + "|" + JSON.stringify(Game.save.get("bag", []))

func _track_drag() -> void:
	if drag_label == null:
		return
	drag_label.visible = drag_kind != ""
	if drag_kind == "":
		return
	drag_label.text = _item_at(drag_kind, drag_key)
	drag_label.position = pointer + Vector2(14, -8)

func _track_train_bars() -> void:
	for item in train_bars:
		var row: Dictionary = item
		var fill := row.get("fill") as ColorRect
		if fill == null or not is_instance_valid(fill):
			continue
		fill.size.x = 94.0 * Game.xp_ratio(int(row["id"]))

func _track_run_timer() -> void:
	if run_timer == null or not is_instance_valid(run_timer):
		return
	var place := Game.scene_id
	if place != "mine" and place != "forest":
		return
	if typeof(Game.save.get("runs")) != TYPE_DICTIONARY:
		return
	var left: int = Game.run_left(place)
	var run: Dictionary = Game.run_of(place)
	run_timer.text = "Out on level %d    %d:%02d" % [int(run.get("level", 1)), int(left / 60), left % 60]

func _leave_road() -> void:
	if Game.scene_id == "mine":
		Game.go("arena")
	elif Game.scene_id == "forest":
		Game.go("portal")

func _rarity_color(rarity: int, index: int) -> Color:
	if rarity == 0:
		return Color("9a9a9a")
	if rarity == 1:
		return Color("f7f7f4")
	if rarity == 2:
		return Color("3cba4c")
	if rarity == 3:
		return Color("3d7ed6")
	if rarity == 4:
		return Color("a24ad4")
	if rarity == 5:
		return Color("e67a22")
	if rarity == 6:
		return Color("ff4f9a")
	if rarity == 7:
		return Color("141414")
	if rarity == 8:
		return Color("d9dde4")
	if rarity == 9:
		return Color("f0c14a")
	if rarity == 10:
		var rainbow: Array[Color] = [
			Color("e23b3b"), Color("e67a22"), Color("f0d056"), Color("3cba4c"),
			Color("3d7ed6"), Color("6a4ad4"), Color("e25aa8"),
		]
		return rainbow[index % rainbow.size()]
	return Color("f4efe2")

func _paint_name(label: Control, rarity: int) -> void:
	label.add_theme_color_override("font_color", _rarity_color(rarity, 0))
	if rarity == 7:
		label.add_theme_color_override("font_outline_color", Color("f4efe2"))
		label.add_theme_constant_override("outline_size", 3)

func _plain_label(text: String, size: int, color: Color, outline: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if outline:
		label.add_theme_color_override("font_outline_color", Color("f4efe2"))
		label.add_theme_constant_override("outline_size", 3)
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	label.custom_minimum_size = Vector2(width + 2.0, float(size) + 6.0)
	return label

func _split_char(ch: String, size: int, top_color: Color, bottom_color: Color) -> Control:
	var width := ThemeDB.fallback_font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var height := float(size) + 4.0
	var cell := Control.new()
	cell.custom_minimum_size = Vector2(maxf(width, 1.0), height)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := Control.new()
	top.clip_contents = true
	top.position = Vector2.ZERO
	top.size = Vector2(width + 2.0, height * 0.5)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_label := _plain_label(ch, size, top_color, false)
	top_label.position = Vector2.ZERO
	top.add_child(top_label)
	var bottom := Control.new()
	bottom.clip_contents = true
	bottom.position = Vector2(0, height * 0.5)
	bottom.size = Vector2(width + 2.0, height * 0.5)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bottom_label := _plain_label(ch, size, bottom_color, false)
	bottom_label.position = Vector2(0, -height * 0.5)
	bottom.add_child(bottom_label)
	cell.add_child(top)
	cell.add_child(bottom)
	return cell

func _name_node(text: String, rarity: int, size: int) -> Control:
	if rarity == 6 or rarity == 8 or rarity == 10:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 0)
		var top := Color("ff4f9a") if rarity == 6 else Color("d9dde4")
		var bottom := Color("141414") if rarity == 6 else Color("e2b43a")
		for i in text.length():
			var ch := text.substr(i, 1)
			if rarity == 10:
				row.add_child(_plain_label(ch, size, _rarity_color(10, i), false))
			else:
				row.add_child(_split_char(ch, size, top, bottom))
		return row
	return _plain_label(text, size, _rarity_color(rarity, 0), rarity == 7)

func _draw_rarity_text(pos: Vector2, text: String, rarity: int, size: int) -> void:
	var font := ThemeDB.fallback_font
	if rarity == 7:
		draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("f4efe2"))
	if rarity != 6 and rarity != 8 and rarity != 10:
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _rarity_color(rarity, 0))
		return
	var x := pos.x
	for i in text.length():
		var ch := text.substr(i, 1)
		if rarity == 10:
			draw_string(font, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _rarity_color(10, i))
		else:
			var bottom := Color("141414") if rarity == 6 else Color("e2b43a")
			var top := Color("ff4f9a") if rarity == 6 else Color("d9dde4")
			draw_string(font, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, bottom)
			draw_string(font, Vector2(x, pos.y - float(size) * 0.42), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, top)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


