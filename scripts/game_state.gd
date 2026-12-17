extends Node
## Global story state. Autoloaded as `GameState`.
## Every choice, relationship change and collectible goes through here,
## so the save file and the ending checks only ever read one place.

signal flag_changed(flag: StringName, value: Variant)
signal relationship_changed(character: StringName, value: int)
signal item_collected(category: StringName, id: StringName)

const SAVE_PATH := "user://save.json"
const RELATIONSHIP_MIN := -10
const RELATIONSHIP_MAX := 10

## Relationship needed with Jason for him to show up at the cabin.
const JASON_CABIN_THRESHOLD := 6

## Hidden ending collectibles. Fill in the real ids as chapters are written.
const ALL_REMINDERS: Array[StringName] = [&"lighter"]
const ALL_JOURNAL_PAGES: Array[StringName] = [&"page_01"]

var chapter: int = 1

## Scene to resume from when loading. Set by SceneChanger on every scene change.
var current_scene: String = ""

## Story flags, e.g. &"told_truth_at_ranch", &"met_roy_at_lions_den".
var flags: Dictionary = {}

var relationships: Dictionary = {
	&"jason": 0,
	&"aurora": 0,
	&"mike": 0,
	&"jesse": 0,
	&"sasha": 0,
	&"cameron": 0,
	&"syd": 0,
	&"mari": 0,
}

## Collected items, grouped by category: &"reminders", &"journal", &"clues".
var collected: Dictionary = {
	&"reminders": [],
	&"journal": [],
	&"clues": [],
}


# ---------- flags ----------

func set_flag(flag: StringName, value: Variant = true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func has_flag(flag: StringName) -> bool:
	return bool(flags.get(flag, false))


# ---------- relationships ----------

func change_relationship(character: StringName, amount: int) -> void:
	var value: int = clampi(get_relationship(character) + amount, RELATIONSHIP_MIN, RELATIONSHIP_MAX)
	relationships[character] = value
	relationship_changed.emit(character, value)


func get_relationship(character: StringName) -> int:
	return int(relationships.get(character, 0))


# ---------- collectibles ----------

func collect(category: StringName, id: StringName) -> void:
	if not collected.has(category):
		collected[category] = []
	if id in collected[category]:
		return
	collected[category].append(id)
	item_collected.emit(category, id)


func has_collected(category: StringName, id: StringName) -> bool:
	return id in collected.get(category, [])


func has_all(category: StringName, ids: Array[StringName]) -> bool:
	for id in ids:
		if not has_collected(category, id):
			return false
	return true


# ---------- endings ----------

## The hidden "Saving Jackson" option only appears when all four are true.
func can_save_jackson() -> bool:
	return has_all(&"reminders", ALL_REMINDERS) \
		and has_all(&"journal", ALL_JOURNAL_PAGES) \
		and has_flag(&"learned_host_weakness") \
		and get_relationship(&"jason") >= JASON_CABIN_THRESHOLD


# ---------- save / load ----------

func save_game() -> void:
	var data := {
		"chapter": chapter,
		"scene": current_scene,
		"flags": flags,
		"relationships": relationships,
		"collected": collected,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	chapter = int(parsed.get("chapter", 1))
	current_scene = str(parsed.get("scene", ""))
	flags = _keys_to_names(parsed.get("flags", {}))
	relationships = _keys_to_names(parsed.get("relationships", {}))
	for key in relationships:
		relationships[key] = int(relationships[key])
	var loaded: Dictionary = _keys_to_names(parsed.get("collected", {}))
	for category in loaded:
		var ids: Array = []
		for id in loaded[category]:
			ids.append(StringName(id))
		collected[category] = ids
	return true


## True when there is a save with a scene to resume.
func has_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return typeof(parsed) == TYPE_DICTIONARY and str(parsed.get("scene", "")) != ""


func new_game() -> void:
	chapter = 1
	current_scene = ""
	flags.clear()
	for key in relationships:
		relationships[key] = 0
	for key in collected:
		collected[key] = []


func _keys_to_names(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source:
		out[StringName(key)] = source[key]
	return out
