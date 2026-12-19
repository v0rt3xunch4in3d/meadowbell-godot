extends Node
## Rules for the meadow. Screens ask this node to do the work.

signal changed

const SAVE_PATH := "user://petopia-universe.json"
const SAVE_TEMP := "user://petopia-universe.json.tmp"
const SAVE_BAK := "user://petopia-universe.json.bak"
const OLD_SAVE := "user://meadowbell-godot.json"
const SETTINGS_PATH := "user://petopia-universe.cfg"
const WORLD_W := 1280.0
const WORLD_H := 720.0

var data: Dictionary = {}
var creatures: Array = []
var alive: Array = []
var save: Dictionary = {}
var at_menu := true
var scene_id := "field"
var spawn_acc := 0.0
var toast := ""
var toast_left := 0.0
var rng := RandomNumberGenerator.new()
var _save_wait := 0.0
var rustle: Array = []
var leaves: Array = []
var rustle_player: AudioStreamPlayer
var ambience: AudioStreamPlayer
var ambience_key := ""
var train_ids: Array = []
var train_frac := 0.0
var pending_mode := ""
var outing_acc := 0.0
var workers_open := false
var hall_pick := -1
var settings := ConfigFile.new()
var star_burst := Vector2(-10000, -10000)
var star_burst_at := -10.0
var star_burst_pet := -1
var chat_notes: Array = []
var nudge_place := ""
var nudge_text := ""
var nudge_left := 0.0

func _ready() -> void:
	rng.randomize()
	var file := FileAccess.open("res://data/game_data.json", FileAccess.READ)
	if file == null:
		push_error("Missing res://data/game_data.json")
		return
	data = JSON.parse_string(file.get_as_text())
	creatures = data["creatures"]
	rustle_player = AudioStreamPlayer.new()
	add_child(rustle_player)
	var stream: AudioStream = load("res://art/sfx/rustle.wav") as AudioStream
	if stream != null:
		rustle_player.stream = stream
	ambience = AudioStreamPlayer.new()
	ambience.volume_db = -18.0
	add_child(ambience)
	_load_or_new()
	_release_rested()
	_load_settings()
	changed.emit()

func _process(delta: float) -> void:
	if data.is_empty():
		return
	toast_left = maxf(0.0, toast_left - delta)
	nudge_left = maxf(0.0, nudge_left - delta)
	_decay_notes(delta)
	_release_rested()
	_save_wait += delta
	if _save_wait > 8.0:
		_save_wait = 0.0
		write_save()
	_tick_field(delta)
	if at_menu:
		return
	if scene_id == "field":
		_tick_rustle(delta)
		_tick_leaves(delta)
		_move_animals(delta)
		spawn_acc += delta
		while spawn_acc >= 1.0:
			spawn_acc -= 1.0
			_spawn_tick()
		_tick_gifts()
		_tick_chase()
	_tick_train(delta)
	_tick_outing(delta)
	_tick_runs(delta)
	_tick_battle(delta)
	_sync_ambience()

func click_world(pos: Vector2) -> void:
	if at_menu or int(save["tutorial_step"]) == 0:
		return
	for gate in exits_for(scene_id):
		var row: Dictionary = gate
		var area: Rect2 = row["rect"]
		if area.has_point(pos):
			go(str(row["id"]))
			return
	if scene_id == "field":
		if _tap_chase(pos):
			return
		var hit: int = _animal_at(pos)
		if hit >= 0:
			_tap_animal(hit)
			return
		if _claim_gift_at(pos):
			return
	elif scene_id == "farm":
		var building: int = _building_at(pos)
		if building >= 0:
			_touch_building(building, pos)
	elif scene_id == "portal":
		if pos.distance_to(Vector2(280, 320)) < 120.0:
			feed_portal()
		elif pos.distance_to(Vector2(640, 320)) < 140.0:
			var chamber: int = _building_index("chamber")
			if chamber >= 0 and int(save["buildings"][chamber]) <= 0:
				buy_building(chamber)
			else:
				go("chamber")
		elif pos.distance_to(Vector2(1000, 320)) < 120.0:
			tell("This pad is waiting for a later mechanic.")
	elif scene_id == "garden":
		var plots: Array = save["crops"]
		for i in range(plots.size()):
			if plot_rect(i).has_point(pos):
				tend_plot(i)
				return
	elif scene_id == "train":
		if Rect2(150, 250, 280, 260).has_point(pos):
			tell("Choose a pet from the list. They will hit the dummy.")
	elif scene_id == "hall":
		if paper_rect().has_point(pos):
			workers_open = not workers_open
			changed.emit()
	elif scene_id == "tomorrow":
		if chest_rect().has_point(pos):
			collect_chest()

func go(next: String) -> void:
	var lock := region_lock(next)
	if lock != "":
		tell(lock)
		return
	if scene_id == "hall" and next != "hall":
		workers_open = false
		hall_pick = -1
	if scene_id == "field" and next != "field":
		rustle.clear()
		leaves.clear()
	scene_id = next
	save["scene"] = next
	save["saved_notes"] = []
	if next == "hall":
		_flush_atlas()
	if next == "mine" or next == "forest":
		tell("With you: %s" % travel_line())
	_offer_guide(next)
	changed.emit()
	write_save()

func region_lock(id: String) -> String:
	if place_open(id):
		return ""
	if int(save.get("tutorial_step", 0)) < 4:
		return "Finish the opening on the field first."
	var lock := location_lock(id)
	if lock == "":
		return "That path is not open."
	return lock

func claim(deed_id: String) -> void:
	var earned: Array = save["achievements"]
	var claimed: Array = save["deed_claimed"]
	if not earned.has(deed_id) or claimed.has(deed_id):
		return
	var deed := _deed(deed_id)
	if deed.is_empty():
		return
	claimed.append(deed_id)
	save["stardust"] = int(save["stardust"]) + int(deed["dust"])
	var treats := int(deed["dust"])
	if treats < 2:
		treats = 2
	if deed_id == "first":
		treats = 8
	save["treats"] = int(save["treats"]) + treats
	if int(save["tutorial_step"]) == 2 and deed_id == "first":
		save["tutorial_step"] = 3
	_pay_crew("hall", 2)
	tell("World Atlas, %s: +%d treats, +%d stardust." % [deed["name"], treats, int(deed["dust"])])
	changed.emit()
	write_save()

func buy_building(index: int) -> void:
	var buildings: Array = data["buildings"]
	if index < 0 or index >= buildings.size():
		return
	var levels: Array = save["buildings"]
	var level := int(levels[index])
	if level >= _building_cap(index):
		tell("Already as high as it goes.")
		return
	var block := building_lock(index)
	if block != "":
		tell(block)
		return
	block = _raise_block(index, level)
	if block != "":
		tell(block)
		return
	var cost := _building_cost(index, level)
	if int(save["treats"]) < cost:
		tell("That costs %d treats." % cost)
		return
	save["treats"] = int(save["treats"]) - cost
	levels[index] = level + 1
	_grant_workers(index, 2)
	var building: Dictionary = buildings[index]
	var built: String = "%s is built." % building["name"]
	var raised: String = "%s is raised." % building["name"]
	tell(built if level == 0 else raised)
	if not save["achievements"].has("built"):
		_grant("built")
	_note_tutorial()
	changed.emit()
	write_save()

func tend(pet_id: int) -> void:
	if scene_id != "spa":
		tell("Open the Health Spa on the farm.")
		return
	if pet_id < 0 or pet_id >= 1000 or pet_id >= creatures.size():
		return
	if data.is_empty() or not data.has("care_needs"):
		return
	var needs: Array = data["care_needs"]
	var times: Array = save["times"]
	var awakened: Array = save["awakened"]
	if pet_id >= times.size() or pet_id >= awakened.size():
		return
	if int(times[pet_id]) <= 0 or int(awakened[pet_id]) > 0:
		return
	var rest: Array = save["rest_until"]
	if pet_id >= rest.size():
		return
	if float(rest[pet_id]) > Time.get_unix_time_from_system():
		tell("Already in a bed.")
		return
	var busy := job_of(pet_id)
	if busy != "":
		tell("They are %s." % busy)
		return
	var rarity: int = int(creatures[pet_id]["rarity"])
	if rarity < 0 or rarity >= needs.size():
		return
	var buildings: Array = save["buildings"]
	if buildings.size() < 5:
		return
	var spa: int = int(buildings[4])
	if spa < 1:
		tell("Build the Health Spa first.")
		return
	var bed: int = _free_bed()
	if bed < 0:
		tell("Every bed is full.")
		return
	var cost: int = _care_cost(rarity, spa)
	if int(save["treats"]) < cost:
		tell("That tending needs %d treats." % cost)
		return
	var care: Array = save["care"]
	if pet_id >= care.size() or not save.has("beds") or bed >= save["beds"].size():
		tell("The spa beds are not ready.")
		return
	save["treats"] = int(save["treats"]) - cost
	_take_from_party(pet_id)
	care[pet_id] = int(data["care_needs"][rarity])
	var seconds: int = _care_seconds(rarity, spa)
	rest[pet_id] = Time.get_unix_time_from_system() + seconds
	save["beds"][bed] = pet_id
	save["cares_done"] = int(save.get("cares_done", 0)) + 1
	if int(save["cares_done"]) > 1 and rng.randf() < 0.08:
		var early: int = maxi(4, int(seconds / 2))
		_kick_map()[str(pet_id)] = Time.get_unix_time_from_system() + float(early)
	_fill_party_gaps()
	if int(save["tutorial_step"]) == 4:
		save["tutorial_step"] = 6
		_offer_guide(scene_id)
	tell("%s is tucked in for %d:%02d." % [str(creatures[pet_id]["name"]), seconds / 60, seconds % 60])
	changed.emit()
	write_save()

func open_menu() -> void:
	write_save()
	at_menu = true
	workers_open = false
	changed.emit()

func close_menu() -> void:
	at_menu = false
	changed.emit()

func dismiss_intro() -> void:
	if int(save["tutorial_step"]) == 0:
		save["tutorial_step"] = 1
		_ensure_one_animal()
		changed.emit()
		write_save()

func skip_tutorial() -> void:
	if int(save.get("tutorial_step", 0)) != 0:
		return
	save["tutorial_step"] = 6
	_ensure_one_animal()
	_offer_guide(scene_id)
	changed.emit()
	write_save()

func dismiss_guide() -> void:
	var id := str(save.get("guide_now", ""))
	if id == "":
		return
	var seen: Array = save["seen_regions"]
	if not seen.has(id):
		seen.append(id)
	save["guide_now"] = ""
	changed.emit()
	write_save()

func _offer_guide(id: String) -> void:
	if int(save.get("tutorial_step", 0)) < 6:
		save["guide_now"] = ""
		return
	var seen: Array = save.get("seen_regions", [])
	if seen.has(id):
		save["guide_now"] = ""
		return
	save["guide_now"] = id

func guide_line() -> String:
	match str(save.get("guide_now", "")):
		"field":
			return "Field. Pets step out of the bushes. Click one to catch it."
		"farm":
			return "Farm. The spa is the first house. Other houses open after you use the places you have."
		"hall":
			return "Town Hall. The World Atlas is on the left. The party is on the right."
		"smith":
			return "Blacksmith. Buy a mallet. A pet at the desk learns from the sale."
		"shop":
			return "Shop. Buy a scoop. A shop pet learns from the sale."
		"altar":
			return "Altar. A quiet place for now. Its work comes later."
		"spa":
			return "Health Spa. Put a pet in a bed. The first rest is short. Later rests take longer."
		"tomorrow":
			return "Field of Tomorrow. The chest holds what gathered while you were away."
		"garden":
			return "Garden. Buy a seed, choose it, then click a plot. One harvest opens the yard."
		"train":
			return "Training yard. Pick a length. It keeps going if you leave, and pays when the timer ends."
		"arena":
			return "Arena. Pick active or passive. When the bout ends, the chat points at what is waiting."
		"portal":
			return "Portal. Feed the left ring. The meadow turns brisk for a short while."
		"mine":
			return "Mine. Send pets on a timed dig. Three of the asked level bring stone."
		"forest":
			return "Forest. Send pets on a timed gather. Three of the asked level bring wood."
		"stair":
			return "Stairway. It stays quiet until a pet can evolve."
		"chamber":
			return "Evolution chamber. This opens in a later part of the game."
		_:
			return ""

func first_caught() -> int:
	var times: Array = save.get("times", [])
	for i in range(times.size()):
		if int(times[i]) > 0:
			return i
	return -1

func equip_from_bag(item_index: int) -> void:
	var bag: Array = save["bag"]
	if item_index < 0 or item_index >= bag.size():
		return
	var item := str(bag[item_index])
	var slot := ""
	if item == "Wooden mallet":
		slot = "main_hand"
	if slot == "":
		tell("That item stays in the bag.")
		return
	var gear: Dictionary = save["gear"]
	var worn := str(gear.get(slot, ""))
	if worn != "":
		bag.append(worn)
	gear[slot] = item
	bag.remove_at(item_index)
	tell("Equipped in the main hand.")
	changed.emit()
	write_save()

func unequip_slot(slot: String) -> void:
	var gear: Dictionary = save["gear"]
	var worn := str(gear.get(slot, ""))
	if worn == "":
		return
	save["bag"].append(worn)
	gear[slot] = ""
	tell("Put back in the bag.")
	changed.emit()
	write_save()

func start_over() -> void:
	save = _fresh_save()
	alive.clear()
	scene_id = "field"
	_ensure_one_animal()
	# Keep the intro up. The player still presses Okay.
	save["tutorial_step"] = 0
	for animal in alive:
		animal["alive"] = false
	changed.emit()
	write_save()

func hint() -> String:
	var step := int(save["tutorial_step"])
	if step <= 0:
		return "A short opening is waiting."
	if step == 1:
		return "Click an animal in the grass."
	if step == 2:
		return "The farm is north. The World Atlas in the Town Hall is open. Claim First bell."
	if step == 3:
		return "On the farm, click the Health Spa to build it."
	if step == 4:
		return "On the farm, click the Health Spa. Then click a kitten to put them in a bed."
	if step == 5:
		return "Care is done. The short guides will meet you in each new place."
	return "Catch, care, and use the place you are in. The next one opens after that."

func waiting_ids() -> Array:
	var ids: Array = []
	var times: Array = save["times"]
	var awakened: Array = save["awakened"]
	for i in range(times.size()):
		if int(times[i]) > 0 and int(awakened[i]) == 0:
			ids.append(i)
			if ids.size() >= 6:
				break
	return ids

func deed_rows() -> Array:
	var rows: Array = []
	for deed in data["deeds"]:
		var earned: bool = save["achievements"].has(deed["id"])
		if bool(deed["hidden"]) and not earned:
			continue
		rows.append(deed)
	return rows

func building_cost_of(index: int) -> int:
	return _building_cost(index, int(save["buildings"][index]))

func tell(text: String) -> void:
	chat_notes.append({"t": text, "left": 6.0})
	while chat_notes.size() > 3:
		chat_notes.pop_front()
	toast = text
	toast_left = 6.0
	changed.emit()

func _decay_notes(delta: float) -> void:
	if chat_notes.is_empty():
		return
	var keep: Array = []
	for item in chat_notes:
		var note: Dictionary = item
		note["left"] = float(note["left"]) - delta
		if float(note["left"]) > 0.0:
			keep.append(note)
	chat_notes = keep
	if keep.is_empty():
		toast = ""
		toast_left = 0.0
	else:
		var last: Dictionary = keep[keep.size() - 1]
		toast = str(last["t"])
		toast_left = float(last["left"])

func _remember(text: String) -> void:
	if typeof(save.get("saved_notes")) != TYPE_ARRAY:
		save["saved_notes"] = []
	var lines: Array = save["saved_notes"]
	lines.append(text)
	while lines.size() > 3:
		lines.pop_front()
	save["saved_notes"] = lines

func chat_body() -> String:
	var lines: PackedStringArray = PackedStringArray()
	if typeof(save.get("saved_notes")) == TYPE_ARRAY:
		for item in save["saved_notes"]:
			lines.append(str(item))
	for item in chat_notes:
		lines.append(str(item["t"]))
	var soon := soonest()
	if not soon.is_empty():
		lines.append(str(soon["text"]))
	return "\n".join(lines)

func soonest_place() -> String:
	var soon := soonest()
	if soon.is_empty():
		return ""
	return str(soon["place"])

func soonest() -> Dictionary:
	if save.is_empty():
		return {}
	var now := Time.get_unix_time_from_system()
	var best_left := 1000000.0
	var best: Dictionary = {}
	var rest: Array = save["rest_until"] if typeof(save.get("rest_until")) == TYPE_ARRAY else []
	for i in range(mini(rest.size(), creatures.size())):
		var left := float(rest[i]) - now
		if left <= 0.0:
			continue
		if left < best_left:
			best_left = left
			best = {"place": "spa", "text": "Bed  %s  %s" % [str(creatures[i]["name"]), _span_label(int(ceil(left)))], "left": left}
	var crops: Array = save["crops"] if typeof(save.get("crops")) == TYPE_ARRAY else []
	for plot in crops:
		if typeof(plot) != TYPE_DICTIONARY:
			continue
		if str(plot.get("seed", "")) == "":
			continue
		var shown := float(plot.get("show", plot.get("ready", 0)))
		var grow_left := shown - now
		if grow_left <= 0.0:
			return {"place": "garden", "text": "A crop is ready.", "left": 0.0}
		if grow_left < best_left:
			best_left = grow_left
			best = {"place": "garden", "text": "Crop  %s" % _span_label(int(ceil(grow_left))), "left": grow_left}
	var drills: Array = save["drills"] if typeof(save.get("drills")) == TYPE_ARRAY else []
	for item in drills:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var drill: Dictionary = item
		var drill_left := float(drill.get("ready", 0)) - now
		var pet_id := int(drill.get("id", -1))
		var pet_name := "A pet"
		if pet_id >= 0 and pet_id < creatures.size():
			pet_name = str(creatures[pet_id]["name"])
		if drill_left <= 0.0:
			return {"place": "train", "text": "%s finished training." % pet_name, "left": 0.0}
		if drill_left < best_left:
			best_left = drill_left
			best = {"place": "train", "text": "Drill  %s  %s" % [pet_name, _span_label(int(ceil(drill_left)))], "left": drill_left}
	var battle: Variant = save.get("battle", {})
	if typeof(battle) == TYPE_DICTIONARY and str((battle as Dictionary).get("mode", "")) == "passive":
		if best.is_empty():
			best = {"place": "arena", "text": "A passive fight is running.", "left": 9999.0}
	if best.is_empty() and nudge_left > 0.0 and nudge_place != "":
		best = {"place": nudge_place, "text": nudge_text, "left": nudge_left}
	if best.is_empty():
		var home := _home_wait_id()
		if home >= 0 and home < creatures.size():
			best = {"place": "hall", "text": "%s is home. The party is full." % str(creatures[home]["name"]), "left": 9999.0}
	return best

func _span_label(seconds: int) -> String:
	var secs: int = maxi(0, seconds)
	return "%d:%02d" % [secs / 60, secs % 60]

func write_save() -> void:
	if save.is_empty():
		return
	var file := FileAccess.open(SAVE_TEMP, FileAccess.WRITE)
	if file == null:
		push_error("Could not write the save.")
		return
	file.store_string(JSON.stringify(save))
	file.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		push_error("Could not open the save folder.")
		return
	if dir.file_exists("petopia-universe.json"):
		dir.remove("petopia-universe.json.bak")
		dir.rename("petopia-universe.json", "petopia-universe.json.bak")
	var err := dir.rename("petopia-universe.json.tmp", "petopia-universe.json")
	if err != OK:
		push_error("Could not finish the save.")

func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())

func _load_or_new() -> void:
	var parsed: Variant = _read_save(SAVE_PATH)
	var migrated := false
	if typeof(parsed) != TYPE_DICTIONARY:
		parsed = _read_save(SAVE_BAK)
	if typeof(parsed) != TYPE_DICTIONARY:
		parsed = _read_save(OLD_SAVE)
		migrated = typeof(parsed) == TYPE_DICTIONARY
	if typeof(parsed) == TYPE_DICTIONARY:
		save = parsed
		_heal_save()
		_catch_up_field()
		if migrated:
			write_save()
		return
	save = _fresh_save()
	write_save()

func _load_settings() -> void:
	settings = ConfigFile.new()
	settings.load(SETTINGS_PATH)
	_setting_default("audio", "master", 1.0)
	_setting_default("audio", "music", 0.8)
	_setting_default("audio", "sfx", 0.8)
	_setting_default("display", "fullscreen", true)
	_setting_default("character", "name", "Keeper")
	_setting_default("character", "sprite", "keeper")
	settings.save(SETTINGS_PATH)
	_apply_settings()

func _setting_default(section: String, key: String, value: Variant) -> void:
	if not settings.has_section_key(section, key):
		settings.set_value(section, key, value)

func set_setting(section: String, key: String, value: Variant) -> void:
	settings.set_value(section, key, value)
	settings.save(SETTINGS_PATH)
	_apply_settings()

func _apply_settings() -> void:
	var master := float(settings.get_value("audio", "master", 1.0))
	var music := float(settings.get_value("audio", "music", 0.8))
	var sfx := float(settings.get_value("audio", "sfx", 0.8))
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, master <= 0.001)
		if master > 0.001:
			AudioServer.set_bus_volume_db(bus, linear_to_db(master))
	if ambience != null:
		ambience.volume_db = -18.0 + linear_to_db(maxf(music, 0.001))
	if rustle_player != null:
		rustle_player.volume_db = linear_to_db(maxf(sfx, 0.001))
	var fullscreen := bool(settings.get_value("display", "fullscreen", true))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

func _blank_gear() -> Dictionary:
	return {
		"main_hand": "",
		"off_hand": "",
		"necklace": "",
		"ring_1": "",
		"ring_2": "",
		"clothes": "",
	}

func _fresh_save() -> Dictionary:
	return {
		"treats": 1,
		"gold": 1,
		"wood": 0,
		"stone": 0,
		"stardust": 0,
		"gems": 0,
		"times": _zeros(1000),
		"care": _zeros(1000),
		"awakened": _zeros(1000),
		"rest_until": _zeros(1000),
		"buildings": [1, 0, 0, 0, 0, 0, 0],
		"achievements": [],
		"deed_claimed": [],
		"tutorial_step": 0,
		"discovered": 0,
		"total_catches": 0,
		"scene": "field",
		"beds": [-1, -1, -1, -1, -1, -1],
		"train_seconds": 0.0,
		"grow_cut": 0,
		"crops": _blank_plots(),
		"battle": _empty_battle(),
		"hall_workers": _empty_workers(),
		"field_up": _blank_field_up(),
		"field_bank": _blank_bank(),
		"field_seen": Time.get_unix_time_from_system(),
		"field_paid": Time.get_unix_time_from_system(),
		"tier_cap": 3,
		"gear": _blank_gear(),
		"bag": [],
		"crews": {},
		"seen_regions": [],
		"guide_now": "",
		"seeds": {"tomato": 0, "corn": 0},
		"active_seed": "",
		"garden_level": 0,
		"plants_done": 0,
		"snack": {},
		"staff": {},
		"runs": {"mine": _blank_run(), "forest": _blank_run()},
		"mine_best": 0,
		"forest_best": 0,
		"active_clears": 0,
		"passive_clears": 0,
		"roster": [],
	}

func _heal_save() -> void:
	if not save.has("times") or save["times"].size() != 1000:
		save["times"] = _zeros(1000)
	for key in ["care", "awakened", "rest_until"]:
		if not save.has(key) or save[key].size() != 1000:
			save[key] = _zeros(1000)
	if not save.has("buildings"):
		save["buildings"] = _zeros(7)
	while save["buildings"].size() < 7:
		save["buildings"].append(0)
	if int(save["buildings"][0]) < 1:
		save["buildings"][0] = 1
	if not save.has("hall_workers") or typeof(save["hall_workers"]) != TYPE_ARRAY or save["hall_workers"].size() != 10:
		save["hall_workers"] = _empty_workers()
	_heal_field()
	for key in ["achievements", "deed_claimed"]:
		if not save.has(key):
			save[key] = []
	if not save.has("tutorial_step"):
		save["tutorial_step"] = 6 if int(save.get("total_catches", 0)) > 0 else 0
	if not save.has("treats"):
		save["treats"] = 1
	if not save.has("stardust"):
		save["stardust"] = 0
	if not save.has("gems"):
		save["gems"] = 0
	if not save.has("discovered"):
		save["discovered"] = 0
	if not save.has("total_catches"):
		save["total_catches"] = 0
	if not save.has("beds") or save["beds"].size() < 6:
		save["beds"] = [-1, -1, -1, -1, -1, -1]
	if not save.has("arena_rail"):
		save["arena_rail"] = 0
	if not save.has("garden_plots"):
		save["garden_plots"] = 1
	if typeof(save.get("pet_stats")) != TYPE_DICTIONARY:
		save["pet_stats"] = {}
	if not save.has("gold"):
		save["gold"] = 1
	if not save.has("wood"):
		save["wood"] = 0
	if not save.has("stone"):
		save["stone"] = 0
	if not save.has("train_seconds"):
		save["train_seconds"] = 0.0
	if not save.has("grow_cut"):
		save["grow_cut"] = 0
	if not save.has("crops") or typeof(save["crops"]) != TYPE_ARRAY or save["crops"].size() != 4:
		save["crops"] = _blank_plots()
	if typeof(save.get("battle")) != TYPE_DICTIONARY:
		save["battle"] = _empty_battle()
	else:
		var battle: Dictionary = save["battle"]
		if not battle.has("mode"):
			battle["mode"] = ""
		if not battle.has("picked") or typeof(battle["picked"]) != TYPE_ARRAY:
			battle["picked"] = []
		if not battle.has("party") or typeof(battle["party"]) != TYPE_ARRAY:
			battle["party"] = []
		if not battle.has("pet_hp") or typeof(battle["pet_hp"]) != TYPE_ARRAY:
			battle["pet_hp"] = []
		if not battle.has("pet_max") or typeof(battle["pet_max"]) != TYPE_ARRAY:
			battle["pet_max"] = []
		if not battle.has("acc"):
			battle["acc"] = 0.0
	var allowed := ["field", "farm", "hall", "smith", "shop", "altar", "spa", "tomorrow", "chamber", "mine", "stair", "forest", "arena", "portal", "train", "garden"]
	scene_id = str(save.get("scene", "field"))
	if not allowed.has(scene_id):
		scene_id = "field"
	save["scene"] = scene_id

func _zeros(n: int) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(0)
	return out

func _spawn_tick() -> void:
	_maybe_chase()
	var cap: int = 1 if int(save.get("tutorial_step", 0)) < 6 else mini(4, 2 + int(_awakened_count() / 2))
	var count := 0
	for animal in alive:
		if animal["alive"]:
			count += 1
	if count >= cap:
		_maybe_gift()
		return
	if rng.randf() > (0.22 if portal_left() > 0 else 0.10):
		_maybe_gift()
		return
	var bushes: int = bush_count()
	if bushes <= 0:
		_maybe_gift()
		return
	var start: int = rng.randi_range(0, bushes - 1)
	var spawned := false
	for n in range(bushes):
		var i: int = (start + n) % bushes
		if _tuft_busy(i):
			continue
		var id: int = _pick_basic()
		if id < 0:
			break
		_queue_rustle(id, i)
		spawned = true
		break
	if not spawned:
		_maybe_gift()

func _ensure_one_animal() -> void:
	for animal in alive:
		if animal["alive"]:
			return
	var id := _pick_basic()
	if id < 0:
		id = 0
	_queue_rustle(id, 0)

func _activate(id: int, pos: Vector2) -> void:
	var creature: Dictionary = creatures[id]
	var rarity := int(creature["rarity"])
	var speed: float = float(data["speed"][rarity]) * 0.7
	var angle := rng.randf() * TAU
	var slot := {}
	for animal in alive:
		if not animal["alive"]:
			slot = animal
			break
	if slot.is_empty():
		slot = {}
		alive.append(slot)
	slot["alive"] = true
	slot["id"] = id
	slot["x"] = clampf(pos.x, 80.0, WORLD_W - 80.0)
	slot["y"] = clampf(pos.y, 180.0, 620.0)
	slot["vx"] = cos(angle) * speed
	slot["vy"] = sin(angle) * speed
	slot["clicks"] = 0
	slot["need"] = int(data["clicks"][rarity]) if rarity > 1 else 1
	slot["ttl"] = float(data["ttl"][rarity])
	slot["color"] = int(creature["color"])

func _move_animals(delta: float) -> void:
	var keep := false
	for animal in alive:
		if not animal["alive"]:
			continue
		animal["x"] = float(animal["x"]) + float(animal["vx"]) * delta
		animal["y"] = float(animal["y"]) + float(animal["vy"]) * delta
		animal["ttl"] = float(animal["ttl"]) - delta
		if float(animal["x"]) < 70.0 or float(animal["x"]) > WORLD_W - 70.0:
			animal["vx"] = -float(animal["vx"])
		if float(animal["y"]) < 160.0 or float(animal["y"]) > 640.0:
			animal["vy"] = -float(animal["vy"])
		animal["x"] = clampf(float(animal["x"]), 70.0, WORLD_W - 70.0)
		animal["y"] = clampf(float(animal["y"]), 160.0, 640.0)
		if float(animal["ttl"]) <= 0.0:
			animal["alive"] = false
			keep = true
	if keep:
		changed.emit()

func _tap_animal(index: int) -> void:
	var animal: Dictionary = alive[index]
	animal["clicks"] = int(animal["clicks"]) + 1
	if int(animal["clicks"]) < int(animal["need"]):
		tell("%d more." % (int(animal["need"]) - int(animal["clicks"])))
		changed.emit()
		return
	var id := int(animal["id"])
	var where := Vector2(float(animal["x"]), float(animal["y"]))
	var rarity := int(creatures[id]["rarity"])
	animal["alive"] = false
	var duplicate := _apply_catch(id)
	if duplicate:
		_maybe_friend(where)
	if rarity == 10:
		star_burst = where
		star_burst_at = float(Time.get_ticks_msec()) * 0.001
		star_burst_pet = id
	if int(save["tutorial_step"]) == 1:
		save["tutorial_step"] = 2
	changed.emit()
	write_save()

func _apply_catch(id: int) -> bool:
	var times: Array = save["times"]
	var duplicate := int(times[id]) > 0
	times[id] = int(times[id]) + 1
	save["total_catches"] = int(save["total_catches"]) + 1
	var creature: Dictionary = creatures[id]
	var rarity := int(creature["rarity"])
	if int(times[id]) == 1:
		save["discovered"] = int(save["discovered"]) + 1
		if rarity == 0:
			save["treats"] = int(save["treats"]) + 1
			tell("New: %s. +1 treat." % creature["name"])
		else:
			tell("New: %s" % creature["name"])
	else:
		var paid := int(data["treats"][rarity]) + hall_bonus()
		save["treats"] = int(save["treats"]) + paid
		tell("+%d treats" % paid)
		if rng.randf() < 0.02:
			save["gold"] = int(save.get("gold", 0)) + 1
			tell("They brought a pocketful.")
	if int(save["total_catches"]) >= 1:
		_grant("first")
	if int(save["discovered"]) >= 10:
		_grant("u10")
	if int(save["discovered"]) >= 25:
		_grant("u25")
	if int(save["discovered"]) >= 100:
		_grant("u100")
	if rarity >= 3:
		_grant("rare")
	if rarity >= 4:
		_grant("epic")
	if rarity >= 5:
		_grant("legend")
	if int(save["total_catches"]) >= 100:
		_grant("catches100")
	_try_join_party(id)
	_pay_crew("field", 2)
	return duplicate

func _grant(deed_id: String) -> void:
	if save["achievements"].has(deed_id):
		return
	save["achievements"].append(deed_id)
	var deed := _deed(deed_id)
	if deed.is_empty():
		return
	var line := "World Atlas: %s. Claim it for a reward." % deed["name"]
	if scene_id == "hall":
		tell(line)
	else:
		var notes := _atlas_notes()
		notes.append(line)
		while notes.size() > 8:
			notes.pop_front()

func _finish_awaken(id: int) -> void:
	var awakened: Array = save["awakened"]
	if int(awakened[id]) > 0:
		return
	awakened[id] = 1
	save["rest_until"][id] = 0
	_clear_bed(id)
	_grant("awaken")
	if _awakened_count() >= 5:
		_grant("awaken5")
	tell("%s feels much better now" % str(creatures[id]["name"]))
	_pay_crew("spa", 3)
	_come_home(id)

func _release_rested() -> void:
	if save.is_empty():
		return
	var now := Time.get_unix_time_from_system()
	var rest: Array = save["rest_until"]
	var changed_any := false
	for id in _due_kicks(now):
		if id < 0 or id >= rest.size():
			continue
		rest[id] = 0
		_clear_bed(id)
		if id < creatures.size():
			tell("%s kicked the blanket off." % str(creatures[id]["name"]))
		if int(save["awakened"][id]) <= 0:
			var rarity := int(creatures[id]["rarity"])
			if int(save["care"][id]) >= int(data["care_needs"][rarity]):
				_finish_awaken(id)
			else:
				_come_home(id)
		else:
			_come_home(id)
		changed_any = true
	for i in range(rest.size()):
		if float(rest[i]) <= 0.0 or float(rest[i]) > now:
			continue
		rest[i] = 0
		_kick_map().erase(str(i))
		if int(save["awakened"][i]) > 0:
			_come_home(i)
			changed_any = true
			continue
		var rarity := int(creatures[i]["rarity"])
		if int(save["care"][i]) < int(data["care_needs"][rarity]):
			_come_home(i)
			changed_any = true
			continue
		_finish_awaken(i)
		changed_any = true
	if changed_any:
		changed.emit()
		write_save()

func _pick_basic() -> int:
	if int(save.get("tutorial_step", 0)) >= 6 and _awakened_count() >= 1 and rarity_cap() < 3 and rng.randf() < 0.008:
		return _rarity_start(3)
	var weights: Array[float] = [0.84, 0.11, 0.04, 0.01, 0.008, 0.008, 0.006, 0.004, 0.003, 0.002, 0.001]
	var luck: int = int(power_perks()["luck"])
	weights[0] = maxf(0.55, weights[0] - float(luck) * 0.01)
	weights[2] = weights[2] + float(luck) * 0.004
	weights[3] = weights[3] + float(luck) * 0.006
	var sum := 0.0
	var usable: Array[float] = []
	usable.resize(11)
	usable.fill(0.0)
	for r in range(11):
		if r >= weights.size() or open_count(r) <= 0 or weights[r] <= 0.0:
			continue
		usable[r] = weights[r]
		sum += weights[r]
	if sum <= 0.0:
		return 0
	var roll := rng.randf() * sum
	var rarity := 0
	for r in range(11):
		roll -= usable[r]
		rarity = r
		if roll <= 0.0:
			break
	var slots: int = open_count(rarity)
	if slots <= 0:
		return 0
	return _rarity_start(rarity) + rng.randi_range(0, slots - 1)

func open_count(rarity: int) -> int:
	if rarity < 0 or rarity > 10:
		return 0
	if rarity > rarity_cap():
		return 0
	var counts: Array = data["rarity_count"]
	if int(save.get("tutorial_step", 0)) < 6:
		return 12 if rarity == 0 else 0
	var dust: int = int(save.get("stardust", 0))
	var amount := 0
	if rarity == 0:
		amount = 18 + dust * 2
	elif rarity == 1:
		amount = 1 + int(dust / 4)
	elif rarity == 2:
		amount = 1 + int(dust / 10)
	elif rarity == 3:
		amount = 1
	else:
		amount = 1 + int(dust / 20)
	return mini(int(counts[rarity]), amount)

func pool_total() -> int:
	var total := 0
	for r in range(11):
		total += open_count(r)
	return mini(1000, total)

func rarity_cap() -> int:
	if int(save.get("tutorial_step", 0)) < 6:
		return 0
	var cap := 0
	if _awakened_count() >= 1:
		cap = 1
	if save["achievements"].has("garden"):
		cap = 2
	if int(save.get("active_clears", 0)) > 0 or int(save.get("passive_clears", 0)) > 0:
		cap = 3
	if _awakened_count() >= 20:
		cap = 4
	if _awakened_count() >= 30:
		cap = 5
	if _awakened_count() >= 45:
		cap = 6
	if _awakened_count() >= 60:
		cap = 7
	if _awakened_count() >= 80:
		cap = 8
	if int(save.get("evolved", 0)) > 0:
		cap = maxi(cap, 9)
	if cap > int(save.get("tier_cap", 3)):
		save["tier_cap"] = cap
	return mini(10, cap)

func _living_slots(rarity: int, _awakened: int) -> int:
	return open_count(rarity)

func _rarity_start(rarity: int) -> int:
	var counts: Array = data["rarity_count"]
	var cursor := 0
	for r in range(rarity):
		cursor += int(counts[r])
	return cursor

func _awakened_count() -> int:
	var n := 0
	for flag in save["awakened"]:
		if int(flag) > 0:
			n += 1
	return n

func _care_cost(rarity: int, spa: int) -> int:
	if spa >= 80 and rarity < 3:
		return 0
	var base := int(data["care_cost"][rarity])
	var discount: int = mini(8, int(spa / 8))
	return maxi(1, base - discount)

func _care_seconds(rarity: int, spa: int) -> int:
	if int(save.get("cares_done", 0)) <= 0:
		return 10
	var base := 28 + rarity * 22
	var cut: float = minf(0.55, float(spa) * 0.0055)
	return maxi(12, int(round(float(base) * (1.0 - cut))))

func _building_cap(_index: int) -> int:
	return 100

func _building_cost(index: int, level: int) -> int:
	var building: Dictionary = data["buildings"][index]
	var base := 6.0
	if str(building["id"]) == "chamber":
		base = 14.0
	return maxi(4, int(round(base * pow(1.12, float(level)))))

func _raise_block(index: int, level: int) -> String:
	if level >= _building_cap(index):
		return "Already as high as it goes."
	if index != 0 and int(save["buildings"][0]) < level + 1:
		return "Build the Town Hall first." if level == 0 else "Needs Town Hall %d." % (level + 1)
	return ""

func paper_rect() -> Rect2:
	return Rect2(545, 300, 190, 120)

func hall_slot_count() -> int:
	return staff_slots("hall")

func hall_worker(slot: int) -> int:
	return staff_pet("hall", slot)

func pick_worker(pet_id: int) -> void:
	if pet_id < 0 or pet_id >= save["awakened"].size() or int(save["awakened"][pet_id]) <= 0:
		return
	if _worker_slot(pet_id) >= 0:
		tell("That pet is already at a desk.")
		return
	hall_pick = pet_id
	changed.emit()

func use_slot(slot: int) -> void:
	if staff_pet("hall", slot) >= 0:
		assign_staff("hall", slot, -1)
	else:
		assign_staff("hall", slot, hall_pick)

func hall_bonus() -> int:
	var extra := 0
	var open: int = staff_slots("hall")
	var row: Array = _staff_row("hall")
	for i in range(open):
		var pet_id: int = int(row[i])
		if pet_id < 0 or pet_id >= creatures.size():
			continue
		var share: int = 1 + int(creatures[pet_id]["rarity"])
		if i > 0:
			share = maxi(1, int(round(float(share) * 0.5)))
		extra += share
	return extra

func _worker_slot(pet_id: int) -> int:
	var posted := _staff_find(pet_id)
	if posted.is_empty():
		return -1
	if int(posted.get("slot", 0)) == 0:
		return 0
	return 100 + int(posted.get("slot", 0))

func desk_pet(index: int) -> int:
	var place := _place_for_building(index)
	if place == "":
		return -1
	return staff_pet(place, 0)

func assign_desk(index: int, pet_id: int) -> void:
	var place := _place_for_building(index)
	if place == "":
		return
	assign_staff(place, 0, pet_id)

func _desk_row(index: int) -> Array:
	var place := _place_for_building(index)
	if place == "":
		return [-1]
	return _staff_row(place)

func travel_line() -> String:
	var ids: Array = _travel_pets()
	if ids.is_empty():
		return "nobody free. Awaken a pet, or pick a party in the arena."
	var names: PackedStringArray = PackedStringArray()
	for id in ids:
		names.append(str(creatures[int(id)]["name"]))
	return ", ".join(names)

func portal_left() -> int:
	return maxi(0, int(ceil(float(save.get("portal_until", 0)) - Time.get_unix_time_from_system())))

func feed_portal() -> void:
	if portal_left() > 0:
		tell("The meadow is already brisk for %d seconds." % portal_left())
		return
	if int(save["treats"]) < 5:
		tell("Feeding the portal costs 5 treats.")
		return
	save["treats"] = int(save["treats"]) - 5
	save["portal_until"] = Time.get_unix_time_from_system() + 120.0
	_pay_crew("portal", 2)
	tell("The meadow turns brisk for 2 minutes.")
	changed.emit()
	write_save()

func buy_mallet() -> void:
	if save["buildings"].size() < 2 or int(save["buildings"][1]) < 1:
		tell("Build the Blacksmith first.")
		return
	if int(save["treats"]) < 8:
		tell("A wooden mallet costs 8 treats.")
		return
	save["treats"] = int(save["treats"]) - 8
	var bag: Array = save["bag"]
	bag.append("Wooden mallet")
	var gear: Dictionary = save["gear"]
	if str(gear.get("main_hand", "")) == "":
		gear["main_hand"] = "Wooden mallet"
		tell("Wooden mallet equipped in the main hand.")
	else:
		tell("Wooden mallet packed. The main hand is already full.")
	_grant_workers(1, 2)
	changed.emit()
	write_save()

func _empty_workers() -> Array:
	var out: Array = []
	out.resize(10)
	out.fill(-1)
	return out

func _note_tutorial() -> void:
	if int(save["tutorial_step"]) == 3 and int(save["buildings"][0]) > 0 and int(save["buildings"][4]) > 0:
		save["tutorial_step"] = 4

func _deed(deed_id: String) -> Dictionary:
	for deed in data["deeds"]:
		if deed["id"] == deed_id:
			return deed
	return {}

func _animal_at(pos: Vector2) -> int:
	for i in range(alive.size() - 1, -1, -1):
		var animal: Dictionary = alive[i]
		if not animal["alive"]:
			continue
		if pos.distance_to(Vector2(float(animal["x"]), float(animal["y"]))) <= 50.0:
			return i
	return -1

func bush_tier() -> int:
	var rank: int = field_rank("bushes")
	return mini(5, 1 + int(rank / 20))

func bush_count() -> int:
	return mini(12, 6 + int(field_rank("bushes") / 16))

func field_rank(key: String) -> int:
	var up: Variant = save.get("field_up", {})
	if typeof(up) != TYPE_DICTIONARY:
		return 0
	return int((up as Dictionary).get(key, 0))

func field_cost(key: String, rank: int) -> int:
	var base := 4
	if key == "gems" or key == "offline_rate" or key == "offline_hours":
		base = 8
	return maxi(4, int(round(float(base) * pow(1.1, float(rank)))))

func buy_field(key: String) -> void:
	if not _field_keys().has(key):
		return
	if save["buildings"].size() < 6 or int(save["buildings"][5]) < 1:
		tell("Build the Field of Tomorrow first.")
		return
	var rank := field_rank(key)
	if rank >= 100:
		tell("That purchase is already as high as it goes.")
		return
	if int(save["buildings"][5]) < rank + 1:
		tell("Raise the Field of Tomorrow to level %d before that purchase." % (rank + 1))
		return
	var cost := field_cost(key, rank)
	if int(save["treats"]) < cost:
		tell("That costs %d treats." % cost)
		return
	save["treats"] = int(save["treats"]) - cost
	var up: Dictionary = save["field_up"]
	up[key] = rank + 1
	_grant_workers(5, 1)
	tell("%s is raised." % _field_name(key))
	changed.emit()
	write_save()

func chest_rect() -> Rect2:
	return Rect2(900, 210, 200, 160)

func chest_wait() -> int:
	var left: float = 300.0 - (Time.get_unix_time_from_system() - float(save.get("field_paid", 0)))
	return maxi(0, int(ceil(left)))

func collect_chest() -> void:
	if save["buildings"].size() < 6 or int(save["buildings"][5]) < 1:
		tell("Build the Field of Tomorrow first.")
		return
	var wait := chest_wait()
	if wait > 0:
		tell("The chest stays shut for %d:%02d." % [int(wait / 60), wait % 60])
		return
	var bank: Dictionary = save["field_bank"]
	var bits: PackedStringArray = PackedStringArray()
	var paid := 0
	for key in ["treats", "gold", "wood", "stone", "gems"]:
		var whole: int = int(floor(float(bank.get(key, 0))))
		if whole <= 0:
			continue
		save[key] = int(save.get(key, 0)) + whole
		bank[key] = float(bank.get(key, 0)) - float(whole)
		bits.append("%d %s" % [whole, key])
		paid += whole
	if paid <= 0:
		tell("The chest is still filling.")
		return
	save["field_paid"] = Time.get_unix_time_from_system()
	_pay_crew("tomorrow", 2)
	tell("Chest: %s" % ", ".join(bits))
	changed.emit()
	write_save()

func _tick_field(delta: float) -> void:
	if save.is_empty() or save["buildings"].size() < 6 or int(save["buildings"][5]) < 1:
		return
	_add_bank(delta)
	save["field_seen"] = Time.get_unix_time_from_system()

func _catch_up_field() -> void:
	var now: float = Time.get_unix_time_from_system()
	var seen: float = float(save.get("field_seen", now))
	var elapsed: float = now - seen
	if elapsed > 1.0 and save["buildings"].size() > 5 and int(save["buildings"][5]) >= 1:
		var capped: float = minf(elapsed, _offline_cap())
		_add_bank(capped * _offline_ratio())
	save["field_seen"] = now

func _add_bank(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var bank: Dictionary = save["field_bank"]
	for key in ["treats", "gold", "wood", "stone", "gems"]:
		bank[key] = float(bank.get(key, 0)) + _field_per_second(key) * seconds

func _field_per_second(key: String) -> float:
	var rank: int = mini(100, field_rank(key))
	var per_minute := 0.0
	if key == "treats":
		per_minute = 0.35 + float(rank) * 0.12
	elif key == "gold":
		per_minute = 0.04 + float(rank) * 0.015
	elif key == "wood":
		per_minute = 0.04 + float(rank) * 0.012 + float(save.get("forest_best", 0)) * 0.25
	elif key == "stone":
		per_minute = 0.04 + float(rank) * 0.012 + float(save.get("mine_best", 0)) * 0.25
	elif key == "gems":
		per_minute = 0.004 + float(rank) * 0.003
	return per_minute / 60.0

func _offline_cap() -> float:
	var rank: int = mini(100, field_rank("offline_hours"))
	var hours: float = 2.0 + (168.0 - 2.0) * (float(rank) / 100.0)
	return hours * 3600.0

func _offline_ratio() -> float:
	var rank: int = mini(100, field_rank("offline_rate"))
	return 0.10 + 0.80 * (float(rank) / 100.0)

func _field_keys() -> Array[String]:
	return ["bushes", "treats", "gold", "wood", "stone", "gems", "offline_hours", "offline_rate"]

func _field_name(key: String) -> String:
	if key == "bushes":
		return "Richer grass"
	if key == "offline_hours":
		return "Longer absence"
	if key == "offline_rate":
		return "Kept rate"
	return key.capitalize()

func _blank_field_up() -> Dictionary:
	return {
		"bushes": 0,
		"treats": 0,
		"gold": 0,
		"wood": 0,
		"stone": 0,
		"gems": 0,
		"offline_hours": 0,
		"offline_rate": 0,
	}

func _blank_bank() -> Dictionary:
	return {"treats": 0.0, "gold": 0.0, "wood": 0.0, "stone": 0.0, "gems": 0.0}

func _heal_field() -> void:
	var blank: Dictionary = _blank_field_up()
	if typeof(save.get("field_up")) != TYPE_DICTIONARY:
		save["field_up"] = blank.duplicate()
	var up: Dictionary = save["field_up"]
	for key in blank.keys():
		if not up.has(key):
			up[key] = 0
	var purse: Dictionary = _blank_bank()
	if typeof(save.get("field_bank")) != TYPE_DICTIONARY:
		save["field_bank"] = purse.duplicate()
	var bank: Dictionary = save["field_bank"]
	for key in purse.keys():
		if not bank.has(key):
			bank[key] = 0.0
	var now: float = Time.get_unix_time_from_system()
	if not save.has("field_seen"):
		save["field_seen"] = now
	if not save.has("field_paid"):
		save["field_paid"] = now
	if not save.has("tier_cap"):
		save["tier_cap"] = 3
	if not save.has("portal_until"):
		save["portal_until"] = 0
	if typeof(save.get("gear")) != TYPE_DICTIONARY:
		save["gear"] = _blank_gear()
	else:
		var gear: Dictionary = save["gear"]
		var empty_gear: Dictionary = _blank_gear()
		for key in empty_gear.keys():
			if not gear.has(key):
				gear[key] = ""
	if typeof(save.get("bag")) != TYPE_ARRAY:
		save["bag"] = []
	if typeof(save.get("crews")) != TYPE_DICTIONARY:
		save["crews"] = {}
	if typeof(save.get("seen_regions")) != TYPE_ARRAY:
		save["seen_regions"] = []
	if not save.has("guide_now"):
		save["guide_now"] = ""
	if int(save.get("tutorial_step", 0)) == 5:
		save["tutorial_step"] = 6
	if typeof(save.get("seeds")) != TYPE_DICTIONARY:
		save["seeds"] = {"tomato": 0, "corn": 0}
	if not save.has("active_seed"):
		save["active_seed"] = ""
	if typeof(save.get("runs")) != TYPE_DICTIONARY:
		save["runs"] = {"mine": _blank_run(), "forest": _blank_run()}
	else:
		var runs: Dictionary = save["runs"]
		if typeof(runs.get("mine")) != TYPE_DICTIONARY:
			runs["mine"] = _blank_run()
		if typeof(runs.get("forest")) != TYPE_DICTIONARY:
			runs["forest"] = _blank_run()
	if not save.has("mine_best"):
		save["mine_best"] = 0
	if not save.has("forest_best"):
		save["forest_best"] = 0
	if not save.has("active_clears"):
		save["active_clears"] = 0
	if not save.has("passive_clears"):
		save["passive_clears"] = 0
	if typeof(save.get("drills")) != TYPE_ARRAY:
		save["drills"] = []
	if not save.has("drills_done"):
		save["drills_done"] = 1 if float(save.get("train_seconds", 0.0)) >= 45.0 else 0
	if not save.has("train_yard"):
		save["train_yard"] = 0
	if not save.has("cares_done"):
		save["cares_done"] = 1 if int(save.get("total_catches", 0)) > 1 else 0
	if typeof(save.get("saved_notes")) != TYPE_ARRAY:
		save["saved_notes"] = []
	if not save.has("mine_trips"):
		save["mine_trips"] = 1 if int(save.get("mine_best", 0)) > 0 else 0
	if typeof(save.get("kicks")) != TYPE_DICTIONARY:
		save["kicks"] = {}
	if typeof(save.get("gifts")) != TYPE_ARRAY:
		save["gifts"] = []
	if not save.has("home_wait"):
		save["home_wait"] = -1
	if typeof(save.get("home_queue")) != TYPE_ARRAY:
		save["home_queue"] = []
	if typeof(save.get("atlas_notes")) != TYPE_ARRAY:
		save["atlas_notes"] = []
	if typeof(save.get("chase")) != TYPE_DICTIONARY:
		save["chase"] = {}
	if not save.has("garden_level"):
		save["garden_level"] = 8 if int(save.get("garden_plots", 1)) >= 2 else 0
	if not save.has("plants_done"):
		save["plants_done"] = 1 if save["achievements"].has("garden") else 0
	if typeof(save.get("snack")) != TYPE_DICTIONARY:
		save["snack"] = {}
	_ensure_seed_bag()
	_ensure_crop_slots()
	_migrate_staff()
	_heal_roster()
	_fill_party_gaps()
	_sync_train_ids()

func _heal_roster() -> void:
	if typeof(save.get("roster")) != TYPE_ARRAY:
		save["roster"] = []
	var clean: Array = []
	var times: Array = save["times"]
	for id in save["roster"]:
		var pet := int(id)
		if pet < 0 or pet >= times.size() or int(times[pet]) <= 0:
			continue
		if clean.has(pet):
			continue
		clean.append(pet)
		if clean.size() >= 6:
			break
	save["roster"] = clean

func _fill_party_gaps() -> void:
	if save.is_empty():
		return
	for id in caught_ids():
		if typeof(save.get("roster")) == TYPE_ARRAY and save["roster"].size() >= 6:
			return
		_try_join_party(int(id))

func in_roster(pet_id: int) -> bool:
	return typeof(save.get("roster")) == TYPE_ARRAY and save["roster"].has(pet_id)

func roster_ids() -> Array:
	var ids: Array = []
	if typeof(save.get("roster")) != TYPE_ARRAY:
		return ids
	var times: Array = save["times"]
	for id in save["roster"]:
		var pet := int(id)
		if pet >= 0 and pet < times.size() and int(times[pet]) > 0:
			ids.append(pet)
	return ids

func caught_ids() -> Array:
	var ids: Array = []
	if save.is_empty() or not save.has("times"):
		return ids
	var times: Array = save["times"]
	for i in range(mini(times.size(), creatures.size())):
		if int(times[i]) > 0:
			ids.append(i)
	return ids

func job_of(pet_id: int) -> String:
	if pet_id < 0:
		return ""
	_sync_train_ids()
	if _worker_slot(pet_id) >= 0:
		var posted := _staff_find(pet_id)
		var title := place_title(str(posted.get("place", "hall")))
		if int(posted.get("slot", 0)) == 0:
			return "supervising the %s" % title
		return "working at the %s" % title
	if save.has("rest_until") and pet_id < save["rest_until"].size() and float(save["rest_until"][pet_id]) > Time.get_unix_time_from_system():
		return "resting"
	if train_ids.has(pet_id):
		return "training"
	var battle: Dictionary = save["battle"] if typeof(save.get("battle")) == TYPE_DICTIONARY else {}
	if str(battle.get("mode", "")) != "":
		var party: Array = battle["party"] if typeof(battle.get("party")) == TYPE_ARRAY else []
		var picked: Array = battle["picked"] if typeof(battle.get("picked")) == TYPE_ARRAY else []
		if party.has(pet_id) or picked.has(pet_id):
			return "fighting"
	if typeof(save.get("runs")) == TYPE_DICTIONARY:
		for place in ["mine", "forest"]:
			var run: Dictionary = save["runs"][place]
			if typeof(run) == TYPE_DICTIONARY and int(run.get("level", 0)) > 0:
				var pets: Array = run["pets"] if typeof(run.get("pets")) == TYPE_ARRAY else []
				if pets.has(pet_id):
					return "out in the mine" if place == "mine" else "out in the forest"
	return ""

func toggle_roster(pet_id: int) -> void:
	if save.is_empty() or pet_id < 0 or pet_id >= save["times"].size() or int(save["times"][pet_id]) <= 0:
		return
	_heal_roster()
	var roster: Array = save["roster"]
	var pet_name := str(creatures[pet_id]["name"])
	if roster.has(pet_id):
		var busy := job_of(pet_id)
		if busy != "":
			tell("%s is %s. Bring them back before they leave the party." % [pet_name, busy])
			return
		roster.erase(pet_id)
		_drop_pending(pet_id)
		tell("%s steps out of the party." % pet_name)
	else:
		var busy_now := job_of(pet_id)
		if busy_now != "":
			tell("%s is %s." % [pet_name, busy_now])
			return
		if roster.size() >= 6:
			tell("The party holds 6.")
			return
		roster.append(pet_id)
		tell("%s joins the party." % pet_name)
	changed.emit()
	write_save()

func _take_from_party(pet_id: int) -> void:
	if typeof(save.get("roster")) != TYPE_ARRAY:
		return
	if save["roster"].has(pet_id):
		save["roster"].erase(pet_id)
	_drop_pending(pet_id)

func _try_join_party(pet_id: int) -> bool:
	if save.is_empty() or pet_id < 0 or pet_id >= save["times"].size() or int(save["times"][pet_id]) <= 0:
		return false
	_heal_roster()
	if in_roster(pet_id):
		return true
	if job_of(pet_id) != "":
		return false
	var roster: Array = save["roster"]
	if roster.size() >= 6:
		return false
	roster.append(pet_id)
	save["roster"] = roster
	return true

func _come_home(pet_id: int) -> void:
	if pet_id < 0 or pet_id >= creatures.size() or pet_id >= save["times"].size():
		return
	if int(save["times"][pet_id]) <= 0:
		return
	if job_of(pet_id) != "":
		return
	if _try_join_party(pet_id):
		return
	_queue_home(pet_id)
	_remember("%s is home. The party is full." % str(creatures[pet_id]["name"]))

func _home_queue() -> Array:
	if typeof(save.get("home_queue")) != TYPE_ARRAY:
		save["home_queue"] = []
	return save["home_queue"]

func _queue_home(pet_id: int) -> void:
	if _home_wait_id() == pet_id or _home_queue().has(pet_id):
		return
	if _home_wait_id() < 0:
		save["home_wait"] = pet_id
	else:
		_home_queue().append(pet_id)

func home_queue_count() -> int:
	return _home_queue().size()

func _drop_pending(pet_id: int) -> void:
	if train_ids.has(pet_id):
		train_ids.erase(pet_id)
	if typeof(save.get("battle")) == TYPE_DICTIONARY:
		var battle: Dictionary = save["battle"]
		if str(battle.get("mode", "")) == "" and typeof(battle.get("picked")) == TYPE_ARRAY and battle["picked"].has(pet_id):
			battle["picked"].erase(pet_id)
	if typeof(save.get("runs")) == TYPE_DICTIONARY:
		for place in ["mine", "forest"]:
			var run: Dictionary = save["runs"][place]
			if typeof(run) != TYPE_DICTIONARY or int(run.get("level", 0)) > 0:
				continue
			var pets: Array = run["pets"] if typeof(run.get("pets")) == TYPE_ARRAY else []
			if pets.has(pet_id):
				pets.erase(pet_id)

func _tuft_pos(index: int) -> Vector2:
	var spots: Array[Vector2] = [
		Vector2(240, 290), Vector2(640, 280), Vector2(1040, 290),
		Vector2(240, 450), Vector2(640, 440), Vector2(1040, 450),
		Vector2(440, 360), Vector2(840, 360),
		Vector2(440, 500), Vector2(840, 500),
		Vector2(120, 370), Vector2(1160, 370),
	]
	return spots[index % spots.size()]

func building_rect(index: int) -> Rect2:
	var rects: Array[Rect2] = [
		Rect2(530, 300, 180, 130),
		Rect2(250, 145, 150, 86),
		Rect2(770, 165, 150, 86),
		Rect2(200, 310, 150, 86),
		Rect2(890, 345, 160, 90),
		Rect2(280, 470, 150, 86),
	]
	if index < 0 or index >= rects.size():
		return Rect2()
	return rects[index]

func _touch_building(index: int, pos: Vector2) -> void:
	if index < 0 or index >= save["buildings"].size():
		return
	var level: int = int(save["buildings"][index])
	if level <= 0:
		buy_building(index)
		return
	go(str(data["buildings"][index]["id"]))

func upgrade_badge(index: int) -> Rect2:
	var rect: Rect2 = building_rect(index)
	return Rect2(rect.position + Vector2(rect.size.x - 86.0, 0.0), Vector2(86.0, 30.0))

func _building_index(id: String) -> int:
	var buildings: Array = data["buildings"]
	for i in range(buildings.size()):
		if str(buildings[i]["id"]) == id:
			return i
	return -1

func place_open(id: String) -> bool:
	if id == "field" or id == "farm" or id == "hall":
		return true
	if int(save.get("tutorial_step", 0)) < 4:
		return false
	if id == "spa":
		return true
	return location_lock(id) == ""

func location_lock(id: String) -> String:
	var awake := _awakened_count()
	var catches := int(save.get("total_catches", 0))
	var harvested: bool = save["achievements"].has("garden")
	var drills := int(save.get("drills_done", 0))
	var won: bool = int(save.get("active_clears", 0)) > 0 or int(save.get("passive_clears", 0)) > 0
	var mined: bool = save["achievements"].has("mine") or int(save.get("mine_best", 0)) > 0 or int(save.get("mine_trips", 0)) > 0
	if id == "garden" or id == "shop" or id == "tomorrow":
		if awake < 3 or catches < 6:
			return "Awaken 3 pets and catch 6. You have %d awake and %d caught." % [awake, catches]
		return ""
	if id == "train" or id == "smith":
		if not harvested or awake < 5:
			return "Harvest the garden once, with 5 pets awake, to open the yard."
		return ""
	if id == "arena":
		if drills < 1 or awake < 6:
			return "Finish one training, with 6 pets awake, to open the arena."
		return ""
	if id == "portal" or id == "chamber" or id == "altar":
		if not won or awake < 8:
			return "Win one arena bout, with 8 pets awake, to open the portal."
		return ""
	if id == "mine":
		if drills < 2 or awake < 10:
			return "Finish two trainings, with 10 pets awake, to open the mine."
		return ""
	if id == "forest":
		if not mined or awake < 12:
			return "Bring a mine trip home, with 12 pets awake, to open the forest."
		return ""
	if id == "stair":
		if int(save.get("evolved", 0)) <= 0:
			return "The stair opens after a pet evolves."
		return ""
	if id == "spa" or id == "hall" or id == "farm" or id == "field":
		return ""
	return "That path is not open."

func building_lock(index: int) -> String:
	if index < 0 or index >= data["buildings"].size():
		return "That house is not ready."
	var id := str(data["buildings"][index]["id"])
	if id == "hall":
		return ""
	if id == "spa":
		if int(save.get("tutorial_step", 0)) < 3:
			return "Catch a pet and claim the World Atlas first."
		return ""
	if int(save.get("tutorial_step", 0)) < 6:
		return "Finish the opening care first."
	return location_lock(id)

func _best_level() -> int:
	var best := 1
	if typeof(save.get("pet_stats")) != TYPE_DICTIONARY:
		return best
	var stats: Dictionary = save["pet_stats"]
	for key in stats.keys():
		var block: Variant = stats[key]
		if typeof(block) == TYPE_DICTIONARY and (block as Dictionary).has("lv"):
			best = maxi(best, int((block as Dictionary)["lv"]))
	return best

func exits_for(id: String) -> Array:
	var open: Array = []
	for item in _exit_list(id):
		var row: Dictionary = item
		if place_open(str(row["id"])):
			open.append(row)
	return open

func _exit_list(id: String) -> Array:
	if id == "farm":
		return [
			{"id": "mine", "rect": Rect2(16, 68, 150, 48), "label": "Mine"},
			{"id": "stair", "rect": Rect2(590, 72, 160, 52), "label": "Stairway"},
			{"id": "forest", "rect": Rect2(1060, 64, 190, 64), "label": "Forest"},
			{"id": "arena", "rect": Rect2(8, 248, 120, 58), "label": "Arena"},
			{"id": "portal", "rect": Rect2(1120, 248, 148, 56), "label": "Portal"},
			{"id": "train", "rect": Rect2(12, 520, 140, 48), "label": "Training"},
			{"id": "field", "rect": Rect2(545, 568, 180, 52), "label": "Field"},
			{"id": "garden", "rect": Rect2(1020, 512, 170, 52), "label": "Garden"},
		]
	if id == "field":
		return [
			{"id": "farm", "rect": Rect2(470, 72, 340, 46), "label": "Farm"},
			{"id": "train", "rect": Rect2(8, 300, 120, 52), "label": "Training"},
			{"id": "garden", "rect": Rect2(1150, 300, 120, 52), "label": "Garden"},
		]
	if id == "train":
		return [
			{"id": "arena", "rect": Rect2(500, 68, 200, 46), "label": "Arena"},
			{"id": "field", "rect": Rect2(1140, 220, 128, 52), "label": "Field"},
		]
	if id == "arena":
		return [
			{"id": "mine", "rect": Rect2(500, 68, 180, 46), "label": "Mine"},
			{"id": "farm", "rect": Rect2(1140, 280, 128, 52), "label": "Farm"},
			{"id": "train", "rect": Rect2(500, 575, 200, 48), "label": "Training"},
		]
	if id == "mine":
		return [
			{"id": "stair", "rect": Rect2(1080, 360, 170, 52), "label": "Stairway"},
			{"id": "arena", "rect": Rect2(480, 568, 280, 52), "label": "Arena"},
		]
	if id == "stair":
		return [
			{"id": "mine", "rect": Rect2(8, 300, 120, 52), "label": "Mine"},
			{"id": "forest", "rect": Rect2(1150, 280, 120, 52), "label": "Forest"},
			{"id": "farm", "rect": Rect2(420, 545, 190, 52), "label": "Farm"},
		]
	if id == "forest":
		return [
			{"id": "stair", "rect": Rect2(12, 280, 140, 52), "label": "Stairway"},
			{"id": "portal", "rect": Rect2(520, 568, 240, 52), "label": "Portal"},
		]
	if id == "portal":
		return [
			{"id": "forest", "rect": Rect2(540, 68, 180, 44), "label": "Forest"},
			{"id": "farm", "rect": Rect2(8, 480, 120, 48), "label": "Farm"},
			{"id": "garden", "rect": Rect2(540, 575, 180, 48), "label": "Garden"},
		]
	if id == "garden":
		return [
			{"id": "farm", "rect": Rect2(8, 150, 118, 430), "label": "Farm"},
			{"id": "portal", "rect": Rect2(620, 64, 180, 48), "label": "Portal"},
			{"id": "field", "rect": Rect2(200, 590, 200, 48), "label": "Field"},
		]
	if id == "chamber":
		return [{"id": "portal", "rect": Rect2(540, 575, 200, 48), "label": "Portal"}]
	if _is_building(id):
		return [{"id": "farm", "rect": Rect2(540, 575, 200, 48), "label": "Farm"}]
	return []

func rail_material(level: int) -> String:
	if level <= 0:
		return "bare"
	if level <= 20:
		return "wood"
	if level <= 40:
		return "stone"
	if level <= 60:
		return "copper"
	if level <= 80:
		return "steel"
	return "gilt"

func rail_art_key(level: int) -> String:
	if level <= 0:
		return "base"
	if level <= 8:
		return "wood_low"
	if level <= 14:
		return "wood_mid"
	if level <= 20:
		return "wood_high"
	if level <= 40:
		return "stone"
	if level <= 60:
		return "copper"
	return "steel"

func rail_cost(level: int) -> int:
	return maxi(6, int(round(6.0 * pow(1.065, float(level)))))

func rail_durability(level: int) -> int:
	return level * 3

func trainable_ids() -> Array:
	var ids: Array = []
	if save.is_empty() or not save.has("times"):
		return ids
	var times: Array = save["times"]
	var rest: Array = save["rest_until"]
	var now: float = Time.get_unix_time_from_system()
	for i in range(mini(times.size(), creatures.size())):
		if int(times[i]) > 0 and i < rest.size() and float(rest[i]) <= now:
			ids.append(i)
			if ids.size() >= 24:
				break
	return ids

func pet_attack(id: int) -> int:
	return int(_ensure_stats(id)["atk"])

func train_slots() -> int:
	return mini(6, 1 + int(save.get("train_yard", 0)) / 20)

func yard_level() -> int:
	return clampi(int(save.get("train_yard", 0)), 0, 100)

func yard_material(level: int) -> String:
	if level < 8:
		return "dirt"
	if level < 20:
		return "wood"
	if level < 40:
		return "stone"
	if level < 65:
		return "copper"
	if level < 85:
		return "steel"
	return "gilt"

func yard_cost(level: int) -> int:
	return maxi(5, int(round(5.0 * pow(1.06, float(level)))))

func upgrade_yard() -> void:
	var level := yard_level()
	if level >= 100:
		tell("The yard is as fine as it gets.")
		return
	var cost := yard_cost(level)
	if int(save["treats"]) < cost:
		tell("Raising the yard needs %d treats." % cost)
		return
	save["treats"] = int(save["treats"]) - cost
	save["train_yard"] = level + 1
	tell("Training yard %d. Slots %d." % [level + 1, train_slots()])
	changed.emit()
	write_save()

func _train_span(kind: String) -> int:
	if kind == "long":
		return 2400
	if kind == "mid":
		return 480
	return 60

func _train_eff(kind: String) -> float:
	if kind == "long":
		return 1.0
	if kind == "mid":
		return 1.04
	return 1.12

func _train_treats(kind: String) -> int:
	if kind == "long":
		return 48
	if kind == "mid":
		return 14
	return 2

func xp_ratio(id: int) -> float:
	var block: Dictionary = _ensure_stats(id)
	var need: int = xp_need(int(block.get("lv", 1)))
	if need <= 0:
		return 0.0
	var into: float = float(block.get("xp", 0)) + float(block.get("xp_frac", 0.0))
	return clampf(into / float(need), 0.0, 1.0)

func deed_group(id: String) -> String:
	if id in ["fade", "burst", "stir", "chosen"]:
		return "hidden"
	if id in ["portal", "garden", "forest", "mine", "stair1", "stair5", "stair10", "stair25", "relic"]:
		return "explore"
	if id in ["awaken", "awaken5", "evolve", "evolve3"]:
		return "care"
	if id in ["bout", "bout3", "cap"]:
		return "combat"
	return "general"

func select_trainer(pet_id: int) -> void:
	start_drill(pet_id, "short")

func start_drill(pet_id: int, kind: String = "short") -> void:
	if scene_id != "train":
		tell("Take them to the training yard.")
		return
	if kind != "short" and kind != "mid" and kind != "long":
		kind = "short"
	if pet_id < 0 or pet_id >= creatures.size() or pet_id >= save["times"].size():
		return
	if int(save["times"][pet_id]) <= 0:
		return
	_sync_train_ids()
	if train_ids.has(pet_id):
		tell("%s is already training." % str(creatures[pet_id]["name"]))
		return
	if not in_roster(pet_id):
		tell("Put them in the party first.")
		return
	var busy := job_of(pet_id)
	if busy != "":
		tell("%s is %s." % [str(creatures[pet_id]["name"]), busy])
		return
	var drills: Array = _drill_list()
	if drills.size() >= train_slots():
		tell("The yard holds %d. Raise the yard for more." % train_slots())
		return
	var span := _train_span(kind)
	var rate := _train_rate(pet_id) * _train_eff(kind) * (1.0 + float(yard_level()) * 0.005)
	var xp := maxi(1, int(round(rate * float(span))))
	_take_from_party(pet_id)
	drills.append({
		"id": pet_id,
		"len": kind,
		"span": span,
		"ready": Time.get_unix_time_from_system() + float(span),
		"xp": xp,
		"treats": _train_treats(kind),
	})
	save["drills"] = drills
	_sync_train_ids()
	_fill_party_gaps()
	tell("%s starts a %s drill. %s." % [str(creatures[pet_id]["name"]), kind, _span_label(span)])
	changed.emit()
	write_save()

func _drill_list() -> Array:
	if typeof(save.get("drills")) != TYPE_ARRAY:
		save["drills"] = []
	return save["drills"]

func _sync_train_ids() -> void:
	train_ids.clear()
	for item in _drill_list():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var pet_id := int(item.get("id", -1))
		if pet_id >= 0 and not train_ids.has(pet_id):
			train_ids.append(pet_id)

func _tick_train(_delta: float) -> void:
	if save.is_empty():
		return
	var now := Time.get_unix_time_from_system()
	var keep: Array = []
	var done: Array = []
	for item in _drill_list():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		if float(item.get("ready", 0)) <= now:
			done.append(item)
		else:
			keep.append(item)
	if done.is_empty():
		_sync_train_ids()
		return
	save["drills"] = keep
	for item in done:
		_pay_drill(item)
	_sync_train_ids()
	changed.emit()
	write_save()

func _pay_drill(drill: Dictionary) -> void:
	var pet_id := int(drill.get("id", -1))
	if pet_id < 0 or pet_id >= creatures.size():
		return
	var xp := int(drill.get("xp", 1))
	var treats := int(drill.get("treats", 1))
	var great := rng.randf() < 0.1
	if great:
		xp *= 2
	save["treats"] = int(save["treats"]) + treats
	save["train_seconds"] = float(save.get("train_seconds", 0.0)) + float(drill.get("span", 0))
	save["drills_done"] = int(save.get("drills_done", 0)) + 1
	_grant_xp(pet_id, xp)
	var pet_name := str(creatures[pet_id]["name"])
	if great:
		_remember("%s had a great workout" % pet_name)
	else:
		_remember("%s finished training. +%d XP, +%d treats." % [pet_name, xp, treats])
	_come_home(pet_id)
	_pay_crew("train", 3)

func _train_rate(id: int) -> float:
	var rarity := 0
	if id >= 0 and id < creatures.size():
		rarity = int(creatures[id]["rarity"])
	return 0.22 + float(rarity) * 0.1

func _tick_outing(delta: float) -> void:
	if scene_id != "stair":
		outing_acc = 0.0
		return
	outing_acc += delta
	var prepared: bool = float(save.get("train_seconds", 0.0)) >= 20.0
	var wait: float = maxf(3.0, (8.0 if prepared else 12.0) - float(power_perks()["stair"]))
	if outing_acc < wait:
		return
	outing_acc = 0.0
	if prepared and rng.randf() < 0.5:
		save["stardust"] = int(save.get("stardust", 0)) + 1
		tell("A mote of stardust. The stair is only whispering.")
	else:
		tell("The stair is quiet. It pays almost nothing until a pet has trained.")
	var bite := _pull_snack()
	var bonus := int(bite.get("grit", 0))
	if str(bite.get("name", "")) != "":
		if bonus > 0:
			save["stardust"] = int(save.get("stardust", 0)) + 1
		tell("%s was shared on the stair." % str(bite["name"]))
	_grant_group(_travel_pets(), 3 + bonus)
	_pay_crew("altar", 2)

func _staff_places() -> Array:
	return ["field", "garden", "hall", "smith", "shop", "altar", "spa", "tomorrow", "train", "arena", "portal", "mine", "forest"]

func place_title(place: String) -> String:
	match place:
		"field":
			return "field"
		"garden":
			return "garden"
		"hall":
			return "town hall"
		"smith":
			return "smith"
		"shop":
			return "shop"
		"altar":
			return "stairway"
		"spa":
			return "spa"
		"tomorrow":
			return "field of tomorrow"
		"train":
			return "training yard"
		"arena":
			return "arena"
		"portal":
			return "portal"
		"mine":
			return "mine"
		"forest":
			return "forest"
		_:
			return place

func _place_for_building(index: int) -> String:
	var names: Array = ["hall", "smith", "shop", "altar", "spa", "tomorrow", "portal"]
	if index < 0 or index >= names.size():
		return ""
	return str(names[index])

func _staff_map() -> Dictionary:
	if typeof(save.get("staff")) != TYPE_DICTIONARY:
		save["staff"] = {}
	var staff: Dictionary = save["staff"]
	for place in _staff_places():
		var row: Variant = staff.get(place, [])
		if typeof(row) == TYPE_ARRAY and (row as Array).size() >= 6:
			continue
		var fresh: Array = []
		fresh.resize(6)
		fresh.fill(-1)
		if typeof(row) == TYPE_ARRAY:
			for i in range(mini(6, (row as Array).size())):
				fresh[i] = int((row as Array)[i])
		staff[place] = fresh
	return staff

func _migrate_staff() -> void:
	var staff := _staff_map()
	if bool(save.get("staff_ready", false)):
		return
	if typeof(save.get("hall_workers")) == TYPE_ARRAY:
		var hall: Array = staff["hall"]
		var old: Array = save["hall_workers"]
		for i in range(mini(6, old.size())):
			var pet := int(old[i])
			if pet >= 0 and _staff_find(pet).is_empty():
				hall[i] = pet
	var buildings := {"0": "hall", "1": "smith", "2": "shop", "3": "altar", "4": "spa", "5": "tomorrow", "6": "portal"}
	if typeof(save.get("crews")) == TYPE_DICTIONARY:
		var crews: Dictionary = save["crews"]
		for key in buildings.keys():
			var row: Variant = crews.get(key, [])
			if typeof(row) != TYPE_ARRAY or (row as Array).is_empty():
				continue
			var pet := int((row as Array)[0])
			if pet < 0 or not _staff_find(pet).is_empty():
				continue
			var dest: Array = staff[str(buildings[key])]
			dest[0] = pet
	save["staff_ready"] = true

func _staff_row(place: String) -> Array:
	return _staff_map()[place]

func _staff_find(pet_id: int) -> Dictionary:
	if pet_id < 0:
		return {}
	var staff := _staff_map()
	for place in _staff_places():
		var row: Array = staff[place]
		for i in range(row.size()):
			if int(row[i]) == pet_id:
				return {"place": place, "slot": i}
	return {}

func place_level(place: String) -> int:
	match place:
		"field":
			return field_rank("bushes")
		"garden":
			return garden_level()
		"hall":
			return _building_level(0)
		"smith":
			return _building_level(1)
		"shop":
			return _building_level(2)
		"altar":
			return _building_level(3)
		"spa":
			return _building_level(4)
		"tomorrow":
			return _building_level(5)
		"train":
			return yard_level()
		"arena":
			return clampi(int(save.get("arena_rail", 0)), 0, 100)
		"portal":
			return _building_level(6)
		"mine":
			return mini(100, int(save.get("mine_best", 0)) * 20)
		"forest":
			return mini(100, int(save.get("forest_best", 0)) * 20)
		_:
			return 0

func staff_slots(place: String) -> int:
	return mini(6, 1 + int(place_level(place) / 20))

func staff_open_at(place: String, slot: int) -> String:
	if slot <= 0:
		return "open"
	if place == "mine":
		return "mine clear %d" % slot
	if place == "forest":
		return "forest clear %d" % slot
	return "level %d" % (slot * 20)

func staff_pet(place: String, slot: int) -> int:
	var row: Array = _staff_row(place)
	if slot < 0 or slot >= row.size():
		return -1
	return int(row[slot])

func assign_staff(place: String, slot: int, pet_id: int) -> void:
	if not _staff_places().has(place):
		return
	var open: int = staff_slots(place)
	if slot < 0 or slot >= open:
		tell("That desk opens at %s." % staff_open_at(place, slot))
		return
	var row: Array = _staff_row(place)
	if pet_id < 0:
		var leaving := int(row[slot])
		row[slot] = -1
		if leaving >= 0 and leaving < creatures.size():
			tell("%s leaves the desk." % str(creatures[leaving]["name"]))
			_try_join_party(leaving)
		changed.emit()
		write_save()
		return
	if pet_id >= save["awakened"].size() or int(save["awakened"][pet_id]) <= 0:
		tell("Awaken them first.")
		return
	var posted := _staff_find(pet_id)
	if not posted.is_empty():
		tell("That pet is already working.")
		return
	var busy := job_of(pet_id)
	if busy != "":
		tell("%s is %s." % [str(creatures[pet_id]["name"]), busy])
		return
	_take_from_party(pet_id)
	row[slot] = pet_id
	if hall_pick == pet_id:
		hall_pick = -1
	_fill_party_gaps()
	var role := "supervisor desk" if slot == 0 else "desk"
	tell("%s takes the %s." % [str(creatures[pet_id]["name"]), role])
	changed.emit()
	write_save()

func _pay_crew(place: String, amount: int) -> void:
	if amount <= 0 or not _staff_places().has(place):
		return
	var row: Array = _staff_row(place)
	var open: int = staff_slots(place)
	for i in range(open):
		var pet := int(row[i])
		if pet < 0:
			continue
		var share := amount
		if i > 0:
			share = maxi(1, int(floor(float(amount) * 0.5)))
		_grant_xp(pet, share)

func _seed_rows() -> Array:
	return [
		{"id": "tomato", "name": "Tomato", "level": 0, "gold": 1, "secs": 75, "pay": 10, "snack": "Crisp Bite", "hp": 2, "atk": 0, "def": 0, "spd": 0, "grit": 0},
		{"id": "wheat", "name": "Wheat", "level": 5, "gold": 2, "secs": 180, "pay": 20, "snack": "Warm Crumb", "hp": 0, "atk": 1, "def": 0, "spd": 0, "grit": 0},
		{"id": "corn", "name": "Corn", "level": 12, "gold": 4, "secs": 360, "pay": 36, "snack": "Cob Chip", "hp": 2, "atk": 1, "def": 0, "spd": 0, "grit": 1},
		{"id": "carrot", "name": "Carrot", "level": 22, "gold": 8, "secs": 720, "pay": 64, "snack": "Keen Nibble", "hp": 0, "atk": 1, "def": 0, "spd": 1, "grit": 1},
		{"id": "berry", "name": "Berry", "level": 34, "gold": 16, "secs": 1500, "pay": 120, "snack": "Bright Berry", "hp": 4, "atk": 2, "def": 0, "spd": 0, "grit": 1},
		{"id": "pumpkin", "name": "Pumpkin", "level": 48, "gold": 30, "secs": 2700, "pay": 200, "snack": "Hearty Slice", "hp": 6, "atk": 3, "def": 1, "spd": 0, "grit": 2},
		{"id": "moonbloom", "name": "Moonbloom", "level": 64, "gold": 55, "secs": 5400, "pay": 360, "snack": "Moon Drop", "hp": 8, "atk": 4, "def": 1, "spd": 1, "grit": 2},
		{"id": "starfruit", "name": "Starfruit", "level": 82, "gold": 90, "secs": 10800, "pay": 640, "snack": "Star Nibble", "hp": 12, "atk": 6, "def": 2, "spd": 1, "grit": 2},
	]

func seed_row(kind: String) -> Dictionary:
	for row in _seed_rows():
		if str(row["id"]) == kind or str(row["snack"]) == kind:
			return row
	return {}

func garden_level() -> int:
	return clampi(int(save.get("garden_level", 0)), 0, 100)

func garden_cost(level: int) -> int:
	return maxi(6, int(round(6.0 * pow(1.06, float(level)))))

func plot_count() -> int:
	return _plots_at(garden_level())

func _plots_at(level: int) -> int:
	if level >= 90:
		return 8
	if level >= 70:
		return 6
	if level >= 50:
		return 5
	if level >= 35:
		return 4
	if level >= 20:
		return 3
	if level >= 8:
		return 2
	return 1

func _ensure_seed_bag() -> void:
	if typeof(save.get("seeds")) != TYPE_DICTIONARY:
		save["seeds"] = {}
	var bag: Dictionary = save["seeds"]
	for row in _seed_rows():
		var kind := str(row["id"])
		if not bag.has(kind):
			bag[kind] = 0

func _ensure_crop_slots() -> void:
	if typeof(save.get("crops")) != TYPE_ARRAY:
		save["crops"] = []
	var crops: Array = save["crops"]
	while crops.size() < 8:
		crops.append({"seed": "", "ready": 0})

func grow_time(kind: String) -> int:
	if int(save.get("plants_done", 0)) <= 0:
		return 10
	var row := seed_row(kind)
	var base := int(row.get("secs", 75)) if not row.is_empty() else 75
	var garden_cut := minf(0.6, float(garden_level()) * 0.006)
	var tomorrow := 0
	if save["buildings"].size() > 5:
		tomorrow = int(save["buildings"][5])
	var extra := minf(0.15, float(tomorrow) * 0.0015)
	var flat: int = int(save.get("grow_cut", 0))
	var secs := int(round(float(base) * (1.0 - garden_cut) * (1.0 - extra))) - flat
	return maxi(12, secs)

func grow_seconds() -> int:
	return grow_time("tomato")

func _snack_line(row: Dictionary) -> String:
	var bits: PackedStringArray = PackedStringArray()
	if int(row.get("hp", 0)) > 0:
		bits.append("+%d hp" % int(row["hp"]))
	if int(row.get("atk", 0)) > 0:
		bits.append("+%d atk" % int(row["atk"]))
	if int(row.get("def", 0)) > 0:
		bits.append("+%d def" % int(row["def"]))
	if int(row.get("spd", 0)) > 0:
		bits.append("+%d spd" % int(row["spd"]))
	if int(row.get("grit", 0)) > 0:
		bits.append("+%d trip level" % int(row["grit"]))
	if bits.is_empty():
		return "a small bite"
	return ", ".join(bits)

func use_snack(index: int) -> void:
	var bag: Array = save["bag"]
	if index < 0 or index >= bag.size():
		return
	var row := seed_row(str(bag[index]))
	if row.is_empty() or str(row.get("snack", "")) != str(bag[index]):
		tell("That item stays in the bag.")
		return
	if str(save.get("snack", {}).get("name", "")) != "":
		tell("A bite is already waiting for the next fight or trip.")
		return
	var name := str(bag[index])
	bag.remove_at(index)
	save["snack"] = {
		"name": name,
		"hp": int(row.get("hp", 0)),
		"atk": int(row.get("atk", 0)),
		"def": int(row.get("def", 0)),
		"spd": int(row.get("spd", 0)),
		"grit": int(row.get("grit", 0)),
	}
	tell("%s is ready. %s." % [name, _snack_line(row)])
	changed.emit()
	write_save()

func _pull_snack() -> Dictionary:
	var snack: Variant = save.get("snack", {})
	if typeof(snack) != TYPE_DICTIONARY or str((snack as Dictionary).get("name", "")) == "":
		return {}
	save["snack"] = {}
	return (snack as Dictionary).duplicate()

func _bite_bonus(pet_id: int) -> Dictionary:
	if not battle_running():
		return {}
	var battle: Dictionary = save["battle"]
	var party: Array = battle["party"] if typeof(battle.get("party")) == TYPE_ARRAY else []
	if not party.has(pet_id):
		return {}
	var bite: Variant = battle.get("bite", {})
	if typeof(bite) != TYPE_DICTIONARY:
		return {}
	return bite

func trip_level(pet_id: int, place: String) -> int:
	var level := pet_level(pet_id)
	var run: Dictionary = run_of(place)
	var bite: Variant = run.get("bite", {})
	if typeof(bite) == TYPE_DICTIONARY:
		level += int((bite as Dictionary).get("grit", 0))
	return level

func add_grow_cut(amount: int) -> void:
	save["grow_cut"] = int(save.get("grow_cut", 0)) + amount

func plot_rect(index: int) -> Rect2:
	var col: int = index % 3
	var row: int = int(index / 3.0)
	return Rect2(24.0 + float(col) * 210.0, 96.0 + float(row) * 175.0, 196.0, 160.0)

func tend_plot(index: int) -> void:
	if index < 0 or index >= plot_count() or index >= save["crops"].size():
		tell("That plot is not open yet.")
		return
	var plot: Dictionary = save["crops"][index]
	if typeof(plot) != TYPE_DICTIONARY:
		return
	var now: float = Time.get_unix_time_from_system()
	var seed := str(plot.get("seed", ""))
	if seed == "":
		var armed := str(save.get("active_seed", ""))
		var row := seed_row(armed)
		var bag: Dictionary = save["seeds"]
		if row.is_empty() or garden_level() < int(row["level"]) or int(bag.get(armed, 0)) <= 0:
			tell("Buy a seed, then choose it from the list.")
			return
		bag[armed] = int(bag[armed]) - 1
		if int(bag[armed]) <= 0 and str(save.get("active_seed", "")) == armed:
			save["active_seed"] = ""
		plot["seed"] = armed
		var grow: int = grow_time(armed)
		var fast := int(save.get("plants_done", 0)) > 0 and int(save.get("tutorial_step", 0)) >= 6 and rng.randf() < 0.1
		plot["fast"] = fast
		plot["show"] = now + float(grow)
		plot["ready"] = now + float(grow if not fast else maxi(8, int(float(grow) * 0.4)))
		save["plants_done"] = int(save.get("plants_done", 0)) + 1
		tell("%s planted." % str(row["name"]))
	elif float(plot.get("ready", 0)) <= now:
		var grown := str(plot.get("seed", "tomato"))
		var row := seed_row(grown)
		var pay: int = int(row.get("pay", 10)) if not row.is_empty() else 10
		var tier := 0
		for i in range(_seed_rows().size()):
			if str(_seed_rows()[i]["id"]) == grown:
				tier = i
				break
		var sprouted: bool = bool(plot.get("fast", false))
		plot["seed"] = ""
		plot["ready"] = 0
		plot["show"] = 0
		plot["fast"] = false
		save["treats"] = int(save["treats"]) + pay
		_grant_group(_free_awakened(2), 3 + tier)
		_pay_crew("garden", 2 + tier)
		if sprouted:
			tell("It sprouted fast. +%d treats." % pay)
		else:
			tell("Picked. +%d treats." % pay)
		if not row.is_empty() and rng.randf() < 0.08 + float(tier) * 0.01:
			save["bag"].append(str(row["snack"]))
			tell("The %s left a %s." % [str(row["name"]).to_lower(), str(row["snack"])])
		if not save["achievements"].has("garden"):
			_grant("garden")
	else:
		tell("Still growing.")
		return
	changed.emit()
	write_save()

func buy_seed(kind: String) -> void:
	var row := seed_row(kind)
	if row.is_empty() or str(row.get("snack", "")) == kind:
		return
	if garden_level() < int(row["level"]):
		tell("%s opens at garden %d." % [str(row["name"]), int(row["level"])])
		return
	var cost: int = int(row["gold"])
	if int(save.get("gold", 0)) < cost:
		tell("That seed costs %d gold." % cost)
		return
	save["gold"] = int(save["gold"]) - cost
	var bag: Dictionary = save["seeds"]
	bag[kind] = int(bag.get(kind, 0)) + 1
	tell("Bought one %s seed." % str(row["name"]))
	changed.emit()
	write_save()

func arm_seed(kind: String) -> void:
	if int(save["seeds"].get(kind, 0)) <= 0:
		tell("You have none of those.")
		return
	save["active_seed"] = kind
	var row := seed_row(kind)
	tell("%s seed is in hand." % str(row.get("name", kind)))
	changed.emit()

func plot_label(index: int) -> String:
	if index < 0 or index >= save["crops"].size():
		return ""
	if typeof(save["crops"][index]) != TYPE_DICTIONARY:
		return "Empty plot"
	var plot: Dictionary = save["crops"][index]
	if str(plot.get("seed", "")) == "":
		var armed := str(save.get("active_seed", ""))
		if armed == "":
			return "Empty plot"
		var row := seed_row(armed)
		return "Plant\n%s" % str(row.get("name", armed))
	var row := seed_row(str(plot.get("seed", "")))
	var name := str(row.get("name", plot.get("seed", "")))
	var shown := float(plot.get("show", plot.get("ready", 0)))
	var left: int = int(ceil(shown - Time.get_unix_time_from_system()))
	if left > 0:
		return "%s\n%d:%02d" % [name, left / 60, left % 60]
	return "%s\nReady" % name

func upgrade_garden() -> void:
	var level := garden_level()
	if level >= 100:
		tell("The garden is as fine as it gets.")
		return
	var cost := garden_cost(level)
	if int(save["treats"]) < cost:
		tell("Raising the garden needs %d treats." % cost)
		return
	save["treats"] = int(save["treats"]) - cost
	save["garden_level"] = level + 1
	var nxt: int = level + 1
	var note := "Garden %d. Plots %d." % [nxt, _plots_at(nxt)]
	for row in _seed_rows():
		if int(row["level"]) == nxt:
			note += " %s seeds are in." % str(row["name"])
			break
	if _plots_at(nxt) > _plots_at(level):
		note += " A new plot is open."
	tell(note)
	changed.emit()
	write_save()

func _blank_run() -> Dictionary:
	return {"level": 0, "until": 0.0, "pets": [], "ready": false}

func challenge_need(level: int) -> int:
	return [1, 3, 6, 10, 15][clampi(level, 1, 5) - 1]

func challenge_time(level: int) -> int:
	return [60, 90, 120, 180, 240][clampi(level, 1, 5) - 1]

func challenge_pay(level: int) -> int:
	return [2, 4, 6, 9, 14][clampi(level, 1, 5) - 1]

func run_of(place: String) -> Dictionary:
	return save["runs"][place]

func toggle_run_pet(place: String, pet_id: int) -> void:
	var run: Dictionary = run_of(place)
	if int(run.get("level", 0)) > 0:
		tell("That party is already out.")
		return
	var pets: Array = run["pets"]
	if pets.has(pet_id):
		pets.erase(pet_id)
	elif not in_roster(pet_id):
		tell("Put them in the party at the Town Hall first.")
		return
	elif job_of(pet_id) != "":
		tell("%s is %s." % [str(creatures[pet_id]["name"]), job_of(pet_id)])
		return
	elif pets.size() >= 6:
		tell("Six pets is the limit.")
		return
	else:
		pets.append(pet_id)
	changed.emit()

func start_run(place: String, level: int) -> void:
	var run: Dictionary = run_of(place)
	if int(run.get("level", 0)) > 0:
		tell("A party is already out.")
		return
	var pets: Array = run["pets"]
	if pets.is_empty():
		tell("Choose pets first.")
		return
	for id in pets:
		var pet_id := int(id)
		if pet_id < 0 or pet_id >= creatures.size() or not in_roster(pet_id):
			tell("Only party pets can go.")
			return
		if train_ids.has(pet_id):
			tell("%s is training." % str(creatures[pet_id]["name"]))
			return
		var other := "forest" if place == "mine" else "mine"
		var other_run: Dictionary = run_of(other)
		var other_pets: Array = other_run["pets"] if typeof(other_run.get("pets")) == TYPE_ARRAY else []
		if int(other_run.get("level", 0)) > 0 and other_pets.has(pet_id):
			tell("%s is already out." % str(creatures[pet_id]["name"]))
			return
		var battle: Dictionary = save["battle"] if typeof(save.get("battle")) == TYPE_DICTIONARY else {}
		var fighting: Array = battle["party"] if typeof(battle.get("party")) == TYPE_ARRAY else []
		if str(battle.get("mode", "")) != "" and fighting.has(pet_id):
			tell("%s is fighting." % str(creatures[pet_id]["name"]))
			return
	run["level"] = level
	run["until"] = Time.get_unix_time_from_system() + float(challenge_time(level))
	run["ready"] = false
	var bite := _pull_snack()
	run["bite"] = bite
	for id in pets:
		_take_from_party(int(id))
	_fill_party_gaps()
	if place == "mine":
		save["mine_trips"] = int(save.get("mine_trips", 0)) + 1
	var line := "They head out. %d:%02d." % [challenge_time(level) / 60, challenge_time(level) % 60]
	if str(bite.get("name", "")) != "":
		line += " %s is shared." % str(bite["name"])
	tell(line)
	changed.emit()
	write_save()

func _tick_runs(_delta: float) -> void:
	if typeof(save.get("runs")) != TYPE_DICTIONARY:
		return
	var now: float = Time.get_unix_time_from_system()
	for place in ["mine", "forest"]:
		var run: Dictionary = save["runs"][place]
		if int(run.get("level", 0)) <= 0 or bool(run.get("ready", false)):
			continue
		if float(run.get("until", 0)) <= now:
			run["ready"] = true
			tell("The %s party is back. Collect them." % place)
			changed.emit()

func collect_run(place: String) -> void:
	var run: Dictionary = run_of(place)
	if not bool(run.get("ready", false)):
		tell("They are still out.")
		return
	var level: int = int(run.get("level", 1))
	var need: int = challenge_need(level)
	var ready_pets := 0
	var pets: Array = run["pets"]
	for id in pets:
		if trip_level(int(id), place) >= need:
			ready_pets += 1
	var base := 0
	if ready_pets >= 3:
		if level <= 1:
			base = 1 if rng.randf() < 0.5 else 2
		else:
			base = challenge_pay(level)
	var bonus := 0
	if base > 0 and pets.size() > 3 and rng.randf() < 0.2 * float(pets.size() - 3):
		bonus = 1 + int(level / 2)
	var total: int = base + bonus
	if place == "mine":
		save["stone"] = int(save.get("stone", 0)) + total
		if level >= 3 and rng.randf() < 0.25:
			save["gold"] = int(save.get("gold", 0)) + 1
		save["mine_best"] = maxi(int(save.get("mine_best", 0)), level if total > 0 else int(save.get("mine_best", 0)))
		tell("Stone +%d." % total if total > 0 else "They came back empty. Three pets of the asked level are needed.")
		if total > 0 and not save["achievements"].has("mine"):
			_grant("mine")
	else:
		save["wood"] = int(save.get("wood", 0)) + total
		save["forest_best"] = maxi(int(save.get("forest_best", 0)), level if total > 0 else int(save.get("forest_best", 0)))
		tell("Wood +%d." % total if total > 0 else "They came back empty. Three pets of the asked level are needed.")
		if total > 0 and not save["achievements"].has("forest"):
			_grant("forest")
	_grant_group(pets, 2 + level)
	_pay_crew(place, 3)
	var coming: Array = pets.duplicate()
	run["level"] = 0
	run["until"] = 0.0
	run["ready"] = false
	run["pets"] = []
	run["bite"] = {}
	for id in coming:
		_come_home(int(id))
	changed.emit()
	write_save()

func run_left(place: String) -> int:
	var run: Dictionary = run_of(place)
	if int(run.get("level", 0)) <= 0 or bool(run.get("ready", false)):
		return 0
	return maxi(0, int(ceil(float(run.get("until", 0)) - Time.get_unix_time_from_system())))

func rhythm_hit() -> void:
	if not battle_running():
		return
	var battle: Dictionary = save["battle"]
	battle["form"] = minf(2.0, float(battle.get("form", 1.0)) + 0.12)
	changed.emit()

func move_item(src_kind: String, src_key: String, dst_kind: String, dst_key: String) -> void:
	if src_kind == dst_kind and src_key == dst_key:
		return
	var bag: Array = save["bag"]
	var gear: Dictionary = save["gear"]
	var item := ""
	if src_kind == "bag":
		var index: int = int(src_key)
		if index < 0 or index >= bag.size():
			return
		item = str(bag[index])
		bag.remove_at(index)
	else:
		item = str(gear.get(src_key, ""))
		if item == "":
			return
		gear[src_key] = ""
	if item == "":
		return
	if dst_kind == "gear":
		var worn := str(gear.get(dst_key, ""))
		gear[dst_key] = item
		if worn != "":
			if src_kind == "gear":
				gear[src_key] = worn
			else:
				bag.append(worn)
	else:
		bag.append(item)
	changed.emit()
	write_save()

func rhythm_miss() -> void:
	if not battle_running():
		return
	var battle: Dictionary = save["battle"]
	battle["form"] = maxf(0.45, float(battle.get("form", 1.0)) - 0.1)
	var hp: Array = battle["pet_hp"]
	for i in range(hp.size()):
		if int(hp[i]) > 0:
			hp[i] = int(hp[i]) - 1
	changed.emit()

func choose_mode(mode: String) -> void:
	if str(save["battle"].get("mode", "")) != "":
		tell("Finish the battle that is already going.")
		return
	pending_mode = mode
	tell("Active battle." if mode == "active" else "Passive battle. You can leave the arena while it runs.")

func toggle_pick(pet_id: int) -> void:
	if str(save["battle"].get("mode", "")) != "":
		tell("The party is already out.")
		return
	var picked: Array = save["battle"]["picked"]
	if picked.has(pet_id):
		picked.erase(pet_id)
	elif not in_roster(pet_id):
		tell("Put them in the party at the Town Hall first.")
		return
	elif job_of(pet_id) != "":
		tell("%s is %s." % [str(creatures[pet_id]["name"]), job_of(pet_id)])
		return
	elif picked.size() >= 6:
		tell("Six pets is the limit.")
		return
	else:
		picked.append(pet_id)
	changed.emit()

func start_battle(tier: int) -> void:
	var battle: Dictionary = save["battle"]
	if str(battle.get("mode", "")) != "":
		tell("One battle at a time.")
		return
	if pending_mode != "active" and pending_mode != "passive":
		tell("Choose active or passive first.")
		return
	if tier < 1 or tier > 10:
		return
	if not tier_unlocked(pending_mode, tier):
		tell("Beat the previous dummy in this mode first.")
		return
	if pending_mode == "passive" and _party_ready(tier) < 3:
		tell("Passive needs 3 pets of level %d. It cannot hurt them." % tier_level(tier))
		return
	var picked: Array = battle["picked"]
	if picked.is_empty():
		tell("Choose at least one pet.")
		return
	for id in picked:
		var check_id := int(id)
		if not in_roster(check_id):
			tell("Only party pets can fight.")
			return
		var busy := job_of(check_id)
		if busy != "":
			tell("%s is %s." % [str(creatures[check_id]["name"]), busy])
			return
	var enemy: Dictionary = _enemy(tier, pending_mode)
	var bite := _pull_snack()
	var hp: Array = []
	var mx: Array = []
	var party: Array = []
	for id in picked:
		var pet_id: int = int(id)
		if pet_id < 0 or pet_id >= creatures.size():
			continue
		var stats: Dictionary = _battle_stats(pet_id)
		party.append(pet_id)
		var max_hp: int = int(stats["hp"]) + int(bite.get("hp", 0))
		hp.append(max_hp)
		mx.append(max_hp)
		if party.size() >= 6:
			break
	if party.is_empty():
		if str(bite.get("name", "")) != "":
			save["snack"] = bite
		tell("Those pets cannot fight.")
		return
	battle["mode"] = pending_mode
	battle["tier"] = tier
	battle["party"] = party
	battle["pet_hp"] = hp
	battle["pet_max"] = mx
	battle["enemy_hp"] = int(enemy["hp"])
	battle["enemy_max"] = int(enemy["hp"])
	battle["bite"] = bite
	var opening: int = int(power_perks()["opening"])
	if opening > 0:
		battle["enemy_hp"] = maxi(1, int(battle["enemy_hp"]) - opening)
	battle["acc"] = 0.0
	battle["form"] = 1.0
	var line := "%s steps in." % str(enemy["name"])
	if opening > 0:
		line += " Opening hit %d." % opening
	if str(bite.get("name", "")) != "":
		line += " %s is shared." % str(bite["name"])
	if rng.randf() < 0.08:
		var before: int = int(battle["enemy_hp"])
		var loose: int = maxi(1, int(before * 15 / 100.0))
		var after: int = maxi(1, before - loose)
		if after < before:
			battle["enemy_hp"] = after
			line += " The dummy was already loose."
	tell(line)
	changed.emit()
	write_save()

func retreat() -> void:
	var battle: Dictionary = save["battle"]
	if str(battle.get("mode", "")) == "":
		return
	battle["mode"] = ""
	battle["party"] = []
	tell("The party steps back. No reward.")
	write_save()

func battle_running() -> bool:
	return str(save["battle"].get("mode", "")) != ""

func pet_level(id: int) -> int:
	var block: Dictionary = _ensure_stats(id)
	if not block.has("lv"):
		block["lv"] = 1
	return maxi(1, int(block["lv"]))

func _tick_battle(delta: float) -> void:
	if not battle_running():
		return
	var battle: Dictionary = save["battle"]
	if str(battle["mode"]) == "active" and scene_id != "arena":
		return
	battle["acc"] = float(battle.get("acc", 0.0)) + delta
	var step := 0.8 if str(battle["mode"]) == "active" else 1.5
	if float(battle["acc"]) < step:
		return
	battle["acc"] = 0.0
	_battle_round()

func _battle_round() -> void:
	var battle: Dictionary = save["battle"]
	var party: Array = battle["party"]
	var hp: Array = battle["pet_hp"]
	if party.is_empty() or hp.size() != party.size():
		battle["mode"] = ""
		return
	var enemy: Dictionary = _enemy(int(battle.get("tier", 1)), str(battle.get("mode", "active")))
	var passive: bool = str(battle.get("mode", "")) == "passive"
	for i in range(party.size()):
		if int(hp[i]) <= 0:
			continue
		var stats: Dictionary = _battle_stats(int(party[i]))
		var form: float = 1.0 if passive else float(battle.get("form", 1.0))
		var dmg: int = maxi(1, int(round((float(stats["atk"]) - float(enemy["def"]) / 2.0) * form)))
		battle["enemy_hp"] = int(battle["enemy_hp"]) - dmg
	if int(battle["enemy_hp"]) <= 0:
		_finish_battle(true)
		return
	if passive:
		return
	var target := -1
	for i in range(party.size()):
		if int(hp[i]) > 0:
			target = i
			break
	if target < 0:
		_finish_battle(false)
		return
	var guard: Dictionary = _battle_stats(int(party[target]))
	var form: float = float(battle.get("form", 1.0))
	var hit: int = maxi(1, int(round((float(enemy["atk"]) - float(guard["def"]) / 2.0) / form)))
	hp[target] = int(hp[target]) - hit
	var any := false
	for i in range(hp.size()):
		if int(hp[i]) > 0:
			any = true
			break
	if not any:
		_finish_battle(false)

func _finish_battle(won: bool) -> void:
	var battle: Dictionary = save["battle"]
	var tier: int = int(battle.get("tier", 1))
	var party: Array = battle["party"]
	var hp: Array = battle["pet_hp"]
	var mode_now := str(battle.get("mode", ""))
	battle["mode"] = ""
	battle["party"] = []
	battle["enemy_hp"] = 0
	if won:
		var pay: int = 4 + (tier - 1) * 3
		save["treats"] = int(save["treats"]) + pay
		if tier >= 2:
			save["gold"] = int(save.get("gold", 0)) + 1
		for i in range(party.size()):
			if i < hp.size() and int(hp[i]) > 0:
				_grant_xp(int(party[i]), 1 + int(tier / 3))
		var key := "active_clears" if str(mode_now) == "active" else "passive_clears"
		save[key] = maxi(int(save.get(key, 0)), tier)
		tell("Won. +%d treats." % pay)
		_pay_crew("arena", 4)
		_point_after_bout()
	else:
		tell("The party is beaten back.")
		_point_after_bout()
	write_save()

func _point_after_bout() -> void:
	var now := Time.get_unix_time_from_system()
	var rest: Array = save["rest_until"] if typeof(save.get("rest_until")) == TYPE_ARRAY else []
	for i in range(mini(rest.size(), creatures.size())):
		if float(rest[i]) > now:
			nudge_place = "spa"
			nudge_text = "A pet is resting. The spa is the next stop."
			nudge_left = 8.0
			_remember(nudge_text)
			return
	nudge_place = "field"
	nudge_text = "The grass kept its pets. The field is ready."
	nudge_left = 8.0
	_remember(nudge_text)

func level_cap_for(id: int) -> int:
	var rarity := 0
	if id >= 0 and id < creatures.size():
		rarity = int(creatures[id]["rarity"])
	if rarity >= 9:
		return 100
	return mini(100, 10 + rarity * 10)

func xp_need(level: int) -> int:
	return 4 + level * level

func _grant_xp(id: int, amount: int) -> void:
	if id < 0 or id >= creatures.size() or amount <= 0:
		return
	var block: Dictionary = _ensure_stats(id)
	if not block.has("lv"):
		block["lv"] = 1
	if not block.has("xp"):
		block["xp"] = 0
	var cap: int = level_cap_for(id)
	if int(block["lv"]) >= cap:
		block["xp"] = 0
		return
	block["xp"] = int(block["xp"]) + amount
	var raised := false
	while int(block["xp"]) >= xp_need(int(block["lv"])) and int(block["lv"]) < cap:
		block["xp"] = int(block["xp"]) - xp_need(int(block["lv"]))
		block["lv"] = int(block["lv"]) + 1
		raised = true
	if int(block["lv"]) >= cap:
		block["xp"] = 0
	if raised:
		tell("%s reached level %d." % [str(creatures[id]["name"]), int(block["lv"])])

func _grant_group(ids: Array, amount: int) -> void:
	for id in ids:
		_grant_xp(int(id), amount)

func _grant_workers(index: int, amount: int) -> void:
	var place := _place_for_building(index)
	if place == "":
		return
	_pay_crew(place, amount)

func _free_awakened(limit: int) -> Array:
	var out: Array = []
	var awakened: Array = save["awakened"]
	for i in range(awakened.size()):
		if int(awakened[i]) <= 0:
			continue
		if in_roster(i) or _worker_slot(i) >= 0 or job_of(i) != "":
			continue
		out.append(i)
		if out.size() >= limit:
			break
	return out

func _travel_pets() -> Array:
	var battle: Dictionary = save["battle"] if typeof(save.get("battle")) == TYPE_DICTIONARY else {}
	var picked: Variant = battle.get("picked", [])
	var out: Array = []
	if typeof(picked) == TYPE_ARRAY:
		for id in picked:
			var pet: int = int(id)
			if pet >= 0 and pet < creatures.size():
				out.append(pet)
			if out.size() >= 6:
				return out
	if out.is_empty():
		return _free_awakened(3)
	return out

func buy_scoop() -> void:
	if int(save["buildings"][2]) < 1:
		tell("Build the Shop first.")
		return
	if int(save["treats"]) < 3:
		tell("A treat scoop costs 3 treats.")
		return
	save["treats"] = int(save["treats"]) - 3
	var bag: Array = save["bag"]
	bag.append("Treat scoop")
	_grant_workers(2, 2)
	tell("Treat scoop packed. Shop cats learn a little when they are on duty.")
	changed.emit()
	write_save()

func active_pet_rows() -> Array:
	var rows: Array = []
	if battle_running():
		var battle: Dictionary = save["battle"]
		var party: Array = battle["party"] if typeof(battle.get("party")) == TYPE_ARRAY else []
		var hp: Array = battle["pet_hp"] if typeof(battle.get("pet_hp")) == TYPE_ARRAY else []
		var mx: Array = battle["pet_max"] if typeof(battle.get("pet_max")) == TYPE_ARRAY else []
		for i in range(party.size()):
			var pet: int = int(party[i])
			if pet < 0 or pet >= creatures.size():
				continue
			var stats: Dictionary = _battle_stats(pet)
			var current: int = int(hp[i]) if i < hp.size() else int(stats["hp"])
			var maximum: int = int(mx[i]) if i < mx.size() else int(stats["hp"])
			rows.append(_pet_row(pet, stats, current, maximum, true))
		return rows
	var seen: Array = []
	for id in train_ids:
		var pet: int = int(id)
		if pet >= 0 and not seen.has(pet):
			seen.append(pet)
	for place in _staff_places():
		for slot in range(staff_slots(place)):
			var worker: int = staff_pet(place, slot)
			if worker >= 0 and not seen.has(worker):
				seen.append(worker)
	for i in range(mini(4, seen.size())):
		var pet_id: int = int(seen[i])
		var stats: Dictionary = _battle_stats(pet_id)
		rows.append(_pet_row(pet_id, stats, int(stats["hp"]), int(stats["hp"]), false))
	return rows

func _pet_row(pet: int, stats: Dictionary, current: int, maximum: int, combat: bool) -> Dictionary:
	return {
		"name": str(creatures[pet]["name"]),
		"id": pet,
		"rarity": int(creatures[pet]["rarity"]),
		"lv": pet_level(pet),
		"cap": level_cap_for(pet),
		"hp": current,
		"max": maximum,
		"atk": int(stats["atk"]),
		"def": int(stats["def"]),
		"spd": int(stats["spd"]),
		"combat": combat,
	}

func _battle_stats(id: int) -> Dictionary:
	var rarity := 0
	if id >= 0 and id < creatures.size():
		rarity = int(creatures[id]["rarity"])
	var lv: int = pet_level(id)
	var perk: Dictionary = power_perks()
	var bite := _bite_bonus(id)
	return {
		"hp": 12 + rarity * 6 + (lv - 1) * 8 + int(perk["hp"]) + int(bite.get("hp", 0)),
		"atk": 3 + rarity * 2 + (lv - 1) * 3 + int(perk["atk"]) + int(bite.get("atk", 0)),
		"def": 1 + rarity + (lv - 1) + int(save.get("arena_rail", 0)) / 8 + int(perk["def"]) + int(bite.get("def", 0)),
		"spd": 4 + rarity + lv + int(perk["spd"]) + int(bite.get("spd", 0)),
		"lv": lv,
	}

func power_perks() -> Dictionary:
	var hall := _building_level(0)
	var smith := _building_level(1)
	var shop := _building_level(2)
	var altar := _building_level(3)
	var tomorrow := _building_level(5)
	var chamber := _building_level(6)
	var claimed := 0
	if typeof(save.get("deed_claimed")) == TYPE_ARRAY:
		claimed = save["deed_claimed"].size()
	return {
		"hp": int(chamber / 10) + int(claimed / 4),
		"atk": int(smith / 10) + int(claimed / 6),
		"def": int(shop / 10) + int(claimed / 6),
		"spd": int(hall / 20) + int(claimed / 8),
		"stair": int(altar / 10),
		"opening": int(smith / 10),
		"luck": int(tomorrow / 25),
	}

func perk_line() -> String:
	var perk: Dictionary = power_perks()
	return "Pool %d/1000. +%d hp +%d atk +%d def +%d spd. Stair -%ds. Opening %d. Luck %d." % [
		pool_total(), int(perk["hp"]), int(perk["atk"]), int(perk["def"]), int(perk["spd"]),
		int(perk["stair"]), int(perk["opening"]), int(perk["luck"]),
	]

func _building_level(index: int) -> int:
	if save.is_empty() or not save.has("buildings") or index < 0 or index >= save["buildings"].size():
		return 0
	return int(save["buildings"][index])

func tier_level(tier: int) -> int:
	var levels: Array[int] = [1, 2, 4, 6, 9, 12, 16, 22, 30, 40]
	return levels[clampi(tier, 1, 10) - 1]

func tier_name(tier: int) -> String:
	var names: Array[String] = [
		"Heavily damaged dummy",
		"Damaged dummy",
		"Slightly damaged dummy",
		"Regular training dummy",
		"Strengthened dummy",
		"Magically powered dummy",
		"Double powered dummy",
		"Godly dummy",
		"Overgodly dummy",
		"The Chosen dummy",
	]
	return names[clampi(tier, 1, 10) - 1]

func clears_of(mode: String) -> int:
	var key := "active_clears" if mode == "active" else "passive_clears"
	return int(save.get(key, 0))

func tier_unlocked(mode: String, tier: int) -> bool:
	if mode != "active" and mode != "passive":
		return false
	if tier < 1 or tier > 10:
		return false
	return tier <= clears_of(mode) + 1

func _party_ready(tier: int) -> int:
	var need: int = tier_level(tier)
	var count := 0
	var picked: Array = save["battle"]["picked"] if typeof(save.get("battle")) == TYPE_DICTIONARY else []
	for id in picked:
		if pet_level(int(id)) >= need:
			count += 1
	return count

func _enemy(tier: int, mode: String = "") -> Dictionary:
	var lv: int = tier_level(tier)
	var name := tier_name(tier)
	if mode == "":
		var battle: Dictionary = save.get("battle", {})
		mode = str(battle.get("mode", "active"))
	var atk_pet: int = 3 * lv
	if mode == "passive":
		var rounds: int = int(300.0 / 1.5)
		return {"name": name, "hp": 6 * atk_pet * rounds, "atk": 0, "def": 0, "lv": lv}
	var rounds_a: int = int(round(10.0 / 0.8))
	var hp: int = int(round(3.0 * float(atk_pet) * 1.45 * float(rounds_a)))
	var eatk: int = int(round(2.63 * float(lv)))
	return {"name": name, "hp": maxi(40, hp), "atk": maxi(2, eatk), "def": 0, "lv": lv}

func _blank_plots() -> Array:
	var out: Array = []
	for _i in range(8):
		out.append({"seed": "", "ready": 0})
	return out

func _empty_battle() -> Dictionary:
	return {
		"mode": "",
		"tier": 0,
		"party": [],
		"picked": [],
		"pet_hp": [],
		"pet_max": [],
		"enemy_hp": 0,
		"enemy_max": 0,
		"acc": 0.0,
		"form": 1.0,
	}

func _ensure_stats(id: int) -> Dictionary:
	if typeof(save.get("pet_stats")) != TYPE_DICTIONARY:
		save["pet_stats"] = {}
	var stats: Dictionary = save["pet_stats"]
	var key := str(id)
	if not stats.has(key) or typeof(stats[key]) != TYPE_DICTIONARY:
		var rarity := 0
		if id >= 0 and id < creatures.size():
			rarity = int(creatures[id]["rarity"])
		stats[key] = {"hp": 2 + rarity, "atk": 1 + rarity, "def": 1 + rarity, "spd": 1 + rarity, "lv": 1, "xp": 0}
	var block: Dictionary = stats[key]
	if not block.has("atk"):
		block["atk"] = 1
	if not block.has("lv"):
		block["lv"] = 1
	return block

func _sync_ambience() -> void:
	if ambience == null:
		return
	var key := "room" if _is_building(scene_id) else scene_id
	if key == ambience_key:
		return
	ambience_key = key
	var path := "res://art/sfx/%s.wav" % key
	if not FileAccess.file_exists(path):
		ambience.stop()
		return
	var wav: AudioStream = load(path) as AudioStream
	if wav == null:
		ambience.stop()
		return
	var copy: AudioStream = wav.duplicate() as AudioStream
	if copy is AudioStreamWAV:
		(copy as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	ambience.stream = copy
	ambience.play()

func upgrade_arena() -> void:
	var level: int = int(save.get("arena_rail", 0))
	if level >= 100:
		tell("The rail is as strong as it gets.")
		return
	var cost: int = rail_cost(level)
	if int(save["treats"]) < cost:
		tell("Raising the rail needs %d treats." % cost)
		return
	save["treats"] = int(save["treats"]) - cost
	save["arena_rail"] = level + 1
	var next: int = level + 1
	tell("%s rail %d. Durability %d." % [rail_material(next), next, rail_durability(next)])
	changed.emit()
	write_save()

func _kick_map() -> Dictionary:
	if typeof(save.get("kicks")) != TYPE_DICTIONARY:
		save["kicks"] = {}
	return save["kicks"]

func _due_kicks(now: float) -> Array:
	var kicks := _kick_map()
	var due: Array = []
	for key in kicks.keys():
		if float(kicks[key]) <= now:
			due.append(int(key))
	for id in due:
		kicks.erase(str(id))
	return due

func _home_wait_id() -> int:
	if save.is_empty() or not save.has("times"):
		return -1
	var guard := 0
	while guard < 8:
		guard += 1
		var pet := int(save.get("home_wait", -1))
		var times: Array = save["times"]
		var ready := pet >= 0 and pet < creatures.size() and pet < times.size() and int(times[pet]) > 0
		if ready and not in_roster(pet) and job_of(pet) == "":
			return pet
		save["home_wait"] = -1
		var queued := _home_queue()
		if queued.is_empty():
			return -1
		save["home_wait"] = int(queued.pop_front())
	return -1

func swap_home(out_id: int) -> void:
	var home := _home_wait_id()
	if home < 0:
		tell("Nobody is waiting.")
		return
	if not in_roster(out_id):
		return
	var busy := job_of(out_id)
	if busy != "":
		tell("%s is %s." % [str(creatures[out_id]["name"]), busy])
		return
	if job_of(home) != "":
		tell("%s is %s." % [str(creatures[home]["name"]), job_of(home)])
		return
	save["roster"].erase(out_id)
	save["roster"].append(home)
	save["home_wait"] = -1
	var nxt := _home_wait_id()
	var line := "%s steps in. %s steps out." % [str(creatures[home]["name"]), str(creatures[out_id]["name"])]
	if nxt >= 0 and nxt < creatures.size():
		line += " %s is still waiting." % str(creatures[nxt]["name"])
	tell(line)
	changed.emit()
	write_save()

func _maybe_friend(where: Vector2) -> void:
	if int(save.get("tutorial_step", 0)) < 6 or rng.randf() > 0.035:
		return
	var count := 0
	for animal in alive:
		if animal["alive"]:
			count += 1
	var cap: int = 1 if int(save.get("tutorial_step", 0)) < 6 else mini(4, 2 + int(_awakened_count() / 2))
	if count >= cap + 1:
		return
	var id := _pick_basic()
	if id < 0:
		return
	var spot := where + Vector2(rng.randf_range(-48.0, 48.0), rng.randf_range(-36.0, 36.0))
	_activate(id, spot)
	tell("Someone else was in the grass.")

func _maybe_gift() -> void:
	if int(save.get("tutorial_step", 0)) < 6 or rng.randf() > 0.004:
		return
	if _gift_waiting() or _chase_on():
		return
	var bushes: int = bush_count()
	if bushes <= 0:
		return
	var start: int = rng.randi_range(0, bushes - 1)
	for n in range(bushes):
		var i: int = (start + n) % bushes
		if _tuft_busy(i):
			continue
		rustle.append({"id": -1, "tuft": i, "t": 1.6, "leaf": 0.0, "gift": true})
		_burst_leaves(i, 14)
		return

func _gift_waiting() -> bool:
	if not _gift_list().is_empty():
		return true
	for item in rustle:
		if bool(item.get("gift", false)):
			return true
	return false

func _gift_list() -> Array:
	if typeof(save.get("gifts")) != TYPE_ARRAY:
		save["gifts"] = []
	return save["gifts"]

func _drop_gift(tuft: int) -> void:
	_gift_list().append({"tuft": tuft, "until": Time.get_unix_time_from_system() + 25.0})

func _tick_gifts() -> void:
	var now := Time.get_unix_time_from_system()
	var keep: Array = []
	for item in _gift_list():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		if float(item.get("until", 0)) > now:
			keep.append(item)
	save["gifts"] = keep

func gift_points() -> Array:
	var out: Array = []
	for item in _gift_list():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		out.append(_tuft_pos(int(item.get("tuft", 0))))
	return out

func _claim_gift_at(pos: Vector2) -> bool:
	var gifts := _gift_list()
	for i in range(gifts.size()):
		var item: Dictionary = gifts[i]
		if pos.distance_to(_tuft_pos(int(item.get("tuft", 0)))) > 58.0:
			continue
		gifts.remove_at(i)
		save["gifts"] = gifts
		if rng.randf() < 0.5:
			var pay := rng.randi_range(3, 6)
			save["treats"] = int(save["treats"]) + pay
			tell("The bush was hiding %d treats." % pay)
		else:
			var bag: Dictionary = save["seeds"]
			bag["tomato"] = int(bag.get("tomato", 0)) + 1
			tell("The bush was hiding a tomato seed.")
		changed.emit()
		write_save()
		return true
	return false

func _atlas_notes() -> Array:
	if typeof(save.get("atlas_notes")) != TYPE_ARRAY:
		save["atlas_notes"] = []
	return save["atlas_notes"]

func _flush_atlas() -> void:
	var notes := _atlas_notes()
	if notes.is_empty():
		return
	for line in notes:
		tell(str(line))
	save["atlas_notes"] = []

func _atlas_score() -> int:
	if typeof(save.get("achievements")) != TYPE_ARRAY:
		return 0
	return save["achievements"].size()

func _chase() -> Dictionary:
	if typeof(save.get("chase")) != TYPE_DICTIONARY:
		save["chase"] = {}
	return save["chase"]

func _chase_on() -> bool:
	return _chase().has("tuft")

func chase_tuft() -> int:
	if not _chase_on():
		return -1
	return int(_chase().get("tuft", -1))

func chase_from() -> int:
	if not _chase_on():
		return -1
	return int(_chase().get("from", chase_tuft()))

func chase_hop_age() -> float:
	if not _chase_on() or int(_chase().get("hits", 0)) <= 0:
		return -1.0
	return Time.get_unix_time_from_system() - float(_chase().get("hop", 0))

func _maybe_chase() -> void:
	if int(save.get("tutorial_step", 0)) < 6 or _chase_on() or _gift_waiting():
		return
	if rng.randf() > 0.002:
		return
	var bushes: int = bush_count()
	if bushes <= 1:
		return
	var start: int = rng.randi_range(0, bushes - 1)
	for n in range(bushes):
		var i: int = (start + n) % bushes
		if _tuft_busy(i):
			continue
		var top: int = 6 + maxi(0, bushes - 6)
		save["chase"] = {
			"tuft": i,
			"from": i,
			"until": Time.get_unix_time_from_system() + 25.0,
			"need": rng.randi_range(2, top),
			"hits": 0,
			"hop": 0.0,
		}
		_burst_leaves(i, 22)
		tell("A bush is acting strange.")
		changed.emit()
		return

func _tick_chase() -> void:
	if not _chase_on():
		return
	if float(_chase().get("until", 0)) > Time.get_unix_time_from_system():
		return
	save["chase"] = {}
	tell("The strange bush went still.")
	changed.emit()

func _tap_chase(pos: Vector2) -> bool:
	if not _chase_on():
		return false
	var chase := _chase()
	if pos.distance_to(_tuft_pos(int(chase.get("tuft", 0)))) > 70.0:
		return false
	var hits: int = int(chase.get("hits", 0)) + 1
	if hits >= int(chase.get("need", 2)):
		var where := _tuft_pos(int(chase.get("tuft", 0)))
		save["chase"] = {}
		_pay_chase(where)
		return true
	var nxt := _other_tuft(int(chase.get("tuft", 0)))
	chase["hits"] = hits
	chase["from"] = int(chase.get("tuft", 0))
	chase["tuft"] = nxt
	chase["hop"] = Time.get_unix_time_from_system()
	chase["until"] = float(chase["hop"]) + 25.0
	_burst_leaves(int(chase["from"]), 12)
	_burst_leaves(nxt, 18)
	changed.emit()
	return true

func _other_tuft(current: int) -> int:
	var bushes: int = bush_count()
	var open: Array = []
	var any: Array = []
	for i in range(bushes):
		if i == current:
			continue
		any.append(i)
		if not _tuft_busy(i):
			open.append(i)
	var pick: Array = open if not open.is_empty() else any
	if pick.is_empty():
		return current
	return int(pick[rng.randi_range(0, pick.size() - 1)])

func _pay_chase(where: Vector2) -> void:
	var atlas: int = _atlas_score()
	var treats: int = 4 + atlas * 3
	save["treats"] = int(save["treats"]) + treats
	var bits: PackedStringArray = PackedStringArray(["+%d treats" % treats])
	if atlas >= 6:
		var seeds: int = 1 + int(atlas / 12)
		var bag: Dictionary = save["seeds"]
		bag["tomato"] = int(bag.get("tomato", 0)) + seeds
		var seed_line := "%d tomato seed" % seeds
		if seeds != 1:
			seed_line = "%d tomato seeds" % seeds
		bits.append(seed_line)
	if atlas >= 10:
		var gold: int = 1 + int(atlas / 16)
		save["gold"] = int(save.get("gold", 0)) + gold
		bits.append("%d gold" % gold)
	if atlas >= 16:
		var pile: int = 2 + int(atlas / 10)
		save["stone"] = int(save.get("stone", 0)) + pile
		save["wood"] = int(save.get("wood", 0)) + pile
		bits.append("%d stone" % pile)
		bits.append("%d wood" % pile)
	tell("The bush gave up. %s." % ", ".join(bits))
	var chance := 0.03 + float(atlas) * 0.005
	if rng.randf() < chance:
		var rarity: int = mini(7, 3 + int(atlas / 8))
		var count: int = int(data["rarity_count"][rarity])
		if count > 0:
			var id: int = _rarity_start(rarity) + rng.randi_range(0, count - 1)
			_activate(id, where)
			tell("A %s was hiding in there." % str(data["rarity_name"][rarity]))
	changed.emit()
	write_save()

func _queue_rustle(id: int, tuft: int) -> void:
	var spot: Dictionary = {"id": id, "tuft": tuft, "t": _rustle_time(id), "leaf": 0.0}
	rustle.append(spot)
	_burst_leaves(tuft, 18)
	if rustle_player != null and rustle_player.stream != null:
		rustle_player.play()

func _rustle_time(id: int) -> float:
	var rarity := 0
	if id >= 0 and id < creatures.size():
		rarity = int(creatures[id]["rarity"])
	return 2.0 + float(rarity) * 0.5

func _tuft_busy(index: int) -> bool:
	for item in rustle:
		var row: Dictionary = item
		if int(row["tuft"]) == index:
			return true
	for item in _gift_list():
		if typeof(item) == TYPE_DICTIONARY and int(item.get("tuft", -1)) == index:
			return true
	if _chase_on() and int(_chase().get("tuft", -2)) == index:
		return true
	return false

func _tick_rustle(delta: float) -> void:
	if rustle.is_empty():
		return
	var keep: Array = []
	for item in rustle:
		var row: Dictionary = item
		row["t"] = float(row["t"]) - delta
		row["leaf"] = float(row.get("leaf", 0.0)) + delta
		if float(row["leaf"]) >= 0.12 and float(row["t"]) > 0.0:
			row["leaf"] = float(row["leaf"]) - 0.12
			_burst_leaves(int(row["tuft"]), 6)
		if float(row["t"]) <= 0.0:
			if bool(row.get("gift", false)):
				_drop_gift(int(row["tuft"]))
			else:
				_activate(int(row["id"]), _tuft_pos(int(row["tuft"])))
		else:
			keep.append(row)
	rustle = keep

func _burst_leaves(tuft: int, count: int = 18) -> void:
	var origin: Vector2 = _tuft_pos(tuft)
	var colors: Array[Color] = _leaf_palette()
	for i in range(count):
		var leaf: Dictionary = {
			"x": origin.x + rng.randf_range(-42.0, 42.0),
			"y": origin.y + rng.randf_range(-36.0, 20.0),
			"vx": rng.randf_range(-48.0, 48.0),
			"vy": rng.randf_range(-70.0, -8.0),
			"life": rng.randf_range(0.7, 1.2),
			"max": 1.2,
			"rot": rng.randf() * TAU,
			"spin": rng.randf_range(-8.0, 8.0),
			"color": colors[i % colors.size()],
		}
		leaves.append(leaf)
	if leaves.size() > 220:
		leaves = leaves.slice(leaves.size() - 220)

func _leaf_palette() -> Array[Color]:
	var tier := bush_tier()
	if tier == 2:
		return [Color("7eb6e8"), Color("d7ecff"), Color("3d78b8"), Color("f4f7fb")]
	if tier == 3:
		return [Color("e07a72"), Color("ffd0b0"), Color("a33b40"), Color("fff1e0")]
	if tier == 4:
		return [Color("d5dbe3"), Color("f7f8fa"), Color("8e98a6"), Color("ffffff")]
	if tier == 5:
		return [Color("e2b34a"), Color("ffe7a0"), Color("a67a22"), Color("fff4cf")]
	return [Color("8fbf62"), Color("dfe8b0"), Color("e2c56a"), Color("6d9a52")]

func _tick_leaves(delta: float) -> void:
	if leaves.is_empty():
		return
	var keep: Array = []
	for item in leaves:
		var leaf: Dictionary = item
		leaf["vy"] = float(leaf["vy"]) + 70.0 * delta
		leaf["x"] = float(leaf["x"]) + float(leaf["vx"]) * delta
		leaf["y"] = float(leaf["y"]) + float(leaf["vy"]) * delta
		leaf["rot"] = float(leaf["rot"]) + float(leaf["spin"]) * delta
		leaf["life"] = float(leaf["life"]) - delta
		if float(leaf["life"]) > 0.0:
			keep.append(leaf)
	leaves = keep

func bed_count() -> int:
	var spa: int = int(save["buildings"][4])
	return mini(6, 2 + maxi(1, spa))

func bed_pet(index: int) -> int:
	if index < 0 or index >= save["beds"].size():
		return -1
	return int(save["beds"][index])

func seconds_left(pet_id: int) -> int:
	var rest: Array = save["rest_until"]
	return maxi(0, int(ceil(float(rest[pet_id]) - Time.get_unix_time_from_system())))

func treatable_ids() -> Array:
	var ids: Array = []
	var times: Array = save["times"]
	var awakened: Array = save["awakened"]
	var rest: Array = save["rest_until"]
	var now: float = Time.get_unix_time_from_system()
	for i in range(times.size()):
		if int(times[i]) > 0 and int(awakened[i]) == 0 and float(rest[i]) <= now and job_of(i) == "":
			ids.append(i)
	return ids

func _is_building(id: String) -> bool:
	return ["hall", "smith", "shop", "altar", "spa", "tomorrow", "chamber"].has(id)

func _free_bed() -> int:
	var open_n: int = bed_count()
	for i in range(open_n):
		if int(save["beds"][i]) < 0:
			return i
	return -1

func _clear_bed(pet_id: int) -> void:
	if not save.has("beds"):
		return
	var beds: Array = save["beds"]
	for i in range(beds.size()):
		if int(beds[i]) == pet_id:
			beds[i] = -1

func _building_at(pos: Vector2) -> int:
	var count: int = data["buildings"].size()
	for i in range(count):
		if building_rect(i).has_point(pos):
			return i
	return -1

func color_of(index: int) -> Color:
	var hex: String = data["colors"][index]
	return Color.html(hex)
