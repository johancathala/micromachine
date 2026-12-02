extends Node

const CAREER_CATALOG = preload("res://ui/script/career/CareerCatalog.gd")

# ============================================================
# PROFIL
# ============================================================

var profile: Dictionary = {
	"initialized": false,
	"nickname": ""
}

# ============================================================
# PLAYER NICKNAMES
# ============================================================

var player_nicknames: Dictionary = {
	"keyboard": "",
	"gamepads": {}
}

# ============================================================
# AUDIO
# ============================================================

var audio_settings: Dictionary = {
	"master_volume": 1.0,
	"music_volume": 1.0,
	"sfx_volume": 1.0
}


# ============================================================
# CONTROLES
# ============================================================

var control_settings: Dictionary = {
	"keyboard": {},
	"gamepads": {}
}


# ============================================================
# AFFICHAGE
# ============================================================

var display_settings: Dictionary = {
	"window_mode": DisplayServer.WINDOW_MODE_WINDOWED,
	"resolution": Vector2i(1920, 1080),
	"vsync": true,
	"ui_scale": "normal"
}

# ============================================================
# CARRIÈRE
# ============================================================

# Voitures débloquées en carrière. Une voiture marquée
# « unlocked_by_default » dans sa définition est toujours disponible.
var career: Dictionary = {
	"unlocked_cars": [],
	"unlocked_tracks": [0],
	"saves": []
}

# ============================================================
# CONSTANTES
# ============================================================

const SAVE_PATH := "user://profile.cfg"

const DEFAULT_RESOLUTION := Vector2i(1920, 1080)

const DEFAULT_WINDOW_MODE := DisplayServer.WINDOW_MODE_FULLSCREEN

const DEFAULT_VSYNC := true

const DEFAULT_UI_SCALE := "normal"

# ============================================================
# INITIALISATION
# ============================================================

func initialize() -> void:
	
	_ensure_profile_structure()
	_ensure_audio_structure()
	_ensure_control_structure()
	_ensure_display_structure()
	_ensure_career_structure()

func is_first_launch() -> bool:
	if profile.get("nickname", "") == "":
		return true
	else:
		return false
	

# ============================================================
# CHARGEMENT / SAUVEGARDE
# ============================================================

func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		initialize()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)

	if file == null:
		initialize()
		return

	var content := file.get_as_text()
	file.close()

	var json := JSON.new()

	if json.parse(content) != OK:
		initialize()
		return

	var data = json.data

	if not data is Dictionary:
		initialize()
		return

	# --------------------------------------------------------
	# Profil
	# --------------------------------------------------------

	if data.has("profile") and data["profile"] is Dictionary:
		profile = data["profile"].duplicate(true)
	
	# --------------------------------------------------------
	# player_nicknames
	# --------------------------------------------------------

	if data.has("player_nicknames") and data["player_nicknames"] is Dictionary:
		player_nicknames = data["player_nicknames"].duplicate(true)

	# --------------------------------------------------------
	# Audio
	# --------------------------------------------------------

	if data.has("audio") and data["audio"] is Dictionary:
		audio_settings = data["audio"].duplicate(true)

	# --------------------------------------------------------
	# Contrôles
	# --------------------------------------------------------

	if data.has("controls") and data["controls"] is Dictionary:
		control_settings = data["controls"].duplicate(true)

	# --------------------------------------------------------
	# Affichage
	# --------------------------------------------------------

	if data.has("display") and data["display"] is Dictionary:
		display_settings = data["display"].duplicate(true)

	# --------------------------------------------------------
	# Carrière
	# --------------------------------------------------------

	if data.has("career") and data["career"] is Dictionary:
		career = data["career"].duplicate(true)

	# --------------------------------------------------------
	# Complète les éventuelles données manquantes
	# --------------------------------------------------------

	initialize()


func save_profile() -> void:
	_ensure_profile_structure()
	_ensure_player_nicknames_structure()
	_ensure_audio_structure()
	_ensure_control_structure()
	_ensure_display_structure()
	_ensure_career_structure()

	var data := {
		"profile": profile,
		"player_nicknames": player_nicknames,
		"audio": audio_settings,
		"controls": control_settings,
		"display": display_settings,
		"career": career
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)

	if file == null:
		push_error("Impossible d'ouvrir le fichier de sauvegarde : " + SAVE_PATH)
		return

	file.store_string(JSON.stringify(data, "\t"))
	file.close()


# ============================================================
# PROFIL
# ============================================================

func get_profile() -> Dictionary:
	_ensure_profile_structure()
	return profile


func get_nickname() -> String:
	_ensure_profile_structure()
	return str(profile.get("nickname", ""))


func set_nickname(nickname: String) -> void:
	_ensure_profile_structure()

	profile["nickname"] = nickname

	save_profile()

func get_player_nickname(
	device_type: String,
	device_id: int = -1
) -> String:

	_ensure_player_nicknames_structure()

	if device_type == "keyboard":
		return str(player_nicknames.get(
			_keyboard_key(device_id), ""
		))

	if device_type == "gamepad":
		var gamepads: Dictionary = player_nicknames["gamepads"]
		return str(gamepads.get(str(device_id), ""))

	return ""

func set_player_nickname(
	device_type: String,
	device_id: int,
	nickname: String
) -> void:

	_ensure_player_nicknames_structure()

	if device_type == "keyboard":
		player_nicknames[_keyboard_key(device_id)] = nickname

	elif device_type == "gamepad":
		var gamepads: Dictionary = player_nicknames["gamepads"]

		gamepads[str(device_id)] = nickname

		player_nicknames["gamepads"] = gamepads

	save_profile()


func is_profile_initialized() -> bool:
	_ensure_profile_structure()
	return bool(profile.get("initialized", false))


func set_profile_initialized(value: bool) -> void:
	_ensure_profile_structure()

	profile["initialized"] = value

	save_profile()


# ============================================================
# CARRIÈRE : VOITURES DÉBLOQUÉES
# ============================================================

## Une voiture est disponible si elle l'est d'office ou si le joueur
## l'a débloquée en carrière.
func is_car_unlocked(car_id: String, career_id: String = "") -> bool:
	_ensure_career_structure()

	if not CarCatalog.has_car(car_id):
		return false

	var car := CarCatalog.get_car(car_id)

	if car.unlocked_by_default:
		return true

	if not career_id.is_empty():
		var career_save := get_career(career_id)

		if career_save.is_empty():
			return false

		return career_save["unlocked_cars"].has(car_id)

	return career["unlocked_cars"].has(car_id)


## Débloque une voiture (appelé par le mode carrière).
func unlock_car(car_id: String, career_id: String = "") -> void:
	_ensure_career_structure()

	if not CarCatalog.has_car(car_id):
		push_warning("SaveManager : voiture inconnue " + car_id)
		return

	var career_index := -1

	if not career_id.is_empty():
		career_index = _career_index(career_id)

		if career_index < 0:
			push_error("SaveManager : carrière introuvable " + career_id)
			return

	var changed := false

	if not career["unlocked_cars"].has(car_id):
		career["unlocked_cars"].append(car_id)
		changed = true

	if career_index >= 0:
		var career_save: Dictionary = career["saves"][career_index]

		if not career_save["unlocked_cars"].has(car_id):
			career_save["unlocked_cars"].append(car_id)
			career["saves"][career_index] = career_save
			changed = true

	if changed:
		save_profile()


func is_track_unlocked(track_id: int, career_id: String = "") -> bool:
	_ensure_career_structure()

	for track in TrackCatalog.get_tracks():
		if int(track.get("id", -1)) == track_id:
			if not career_id.is_empty():
				var career_save := get_career(career_id)

				if career_save.is_empty():
					return false

				return career_save["unlocked_tracks"].has(track_id)

			return career["unlocked_tracks"].has(track_id)

	return false


func unlock_track(track_id: int, career_id: String = "") -> bool:
	_ensure_career_structure()

	if TrackCatalog.get_track(track_id).is_empty():
		push_warning("SaveManager : circuit inconnu %d" % track_id)
		return false

	var career_index := -1

	if not career_id.is_empty():
		career_index = _career_index(career_id)

		if career_index < 0:
			push_error("SaveManager : carrière introuvable " + career_id)
			return false

	var changed := false

	if not career["unlocked_tracks"].has(track_id):
		career["unlocked_tracks"].append(track_id)
		changed = true

	if career_index >= 0:
		var career_save: Dictionary = career["saves"][career_index]

		if not career_save["unlocked_tracks"].has(track_id):
			career_save["unlocked_tracks"].append(track_id)
			career["saves"][career_index] = career_save
			changed = true

	if changed:
		save_profile()

	return changed


func get_careers() -> Array[Dictionary]:
	_ensure_career_structure()
	var result: Array[Dictionary] = []

	for career_save in career["saves"]:
		result.append(career_save.duplicate(true))

	return result


func get_career(career_id: String) -> Dictionary:
	_ensure_career_structure()

	for career_save in career["saves"]:
		if String(career_save.get("id", "")) == career_id:
			return career_save.duplicate(true)

	return {}


func create_career(career_name: String) -> String:
	var clean_name := career_name.strip_edges()

	if clean_name.is_empty():
		push_warning("SaveManager : le nom de carrière ne peut pas être vide.")
		return ""

	_ensure_career_structure()
	var career_id := "%d_%d" % [int(Time.get_unix_time_from_system()), randi()]

	while not get_career(career_id).is_empty():
		career_id = "%d_%d" % [int(Time.get_unix_time_from_system()), randi()]

	career["saves"].append({
		"id": career_id,
		"name": clean_name,
		"created_at": int(Time.get_unix_time_from_system()),
		"event_results": {},
		"unlocked_cars": [],
		"unlocked_tracks": [0]
	})
	save_profile()
	return career_id


func record_career_event_result(
	career_id: String,
	event_id: String,
	position: int,
	car_id: String
) -> Dictionary:
	if position < 1:
		push_error("SaveManager : position de course carrière invalide.")
		return {}

	var event: Dictionary = CAREER_CATALOG.get_event(event_id)

	if event.is_empty():
		push_error("SaveManager : épreuve carrière inconnue " + event_id)
		return {}

	_ensure_career_structure()
	var career_index := -1

	for i in range(career["saves"].size()):
		if String(career["saves"][i].get("id", "")) == career_id:
			career_index = i
			break

	if career_index < 0:
		push_error("SaveManager : carrière introuvable " + career_id)
		return {}

	var career_save: Dictionary = career["saves"][career_index]
	var event_results: Dictionary = career_save.get("event_results", {})
	var previous: Dictionary = event_results.get(event_id, {})
	var previous_position := int(previous.get("position", 0))
	var best_position := mini(previous_position, position) if previous_position > 0 else position
	var result := {
		"position": best_position,
		"car_id": String(previous.get("car_id", car_id)) if previous_position <= position else car_id,
		"won": best_position == 1
	}
	event_results[event_id] = result
	career_save["event_results"] = event_results
	career["saves"][career_index] = career_save

	var rewards: Array[String] = []

	if bool(result["won"]):
		var reward_track := int(event.get("reward_track", -1))

		if reward_track >= 0:
			unlock_track(reward_track, career_id)
			var track := TrackCatalog.get_track(reward_track)
			rewards.append("Circuit débloqué : %s" % String(track.get("name", "?")))

		var reward_car := String(event.get("reward_car", ""))

		if not reward_car.is_empty():
			unlock_car(reward_car, career_id)
			var car := CarCatalog.get_car(reward_car)

			if car != null:
				rewards.append("Voiture débloquée : %s" % car.display_name)

	save_profile()
	return {
		"won": bool(result["won"]),
		"position": best_position,
		"rewards": rewards
	}


## Voitures disponibles, dans l'ordre du catalogue.
func get_unlocked_cars(career_id: String = "") -> Array[CarDefinition]:
	var result: Array[CarDefinition] = []

	for car in CarCatalog.get_cars():
		if is_car_unlocked(car.id, career_id):
			result.append(car)

	return result


## Voitures disponibles d'un groupe (D, C, B, A, S).
func get_unlocked_cars_in_group(group: String, career_id: String = "") -> Array[CarDefinition]:
	var result: Array[CarDefinition] = []

	for car in CarCatalog.get_cars_in_group(group):
		if is_car_unlocked(car.id, career_id):
			result.append(car)

	return result


func _career_index(career_id: String) -> int:
	for i in range(career["saves"].size()):
		if String(career["saves"][i].get("id", "")) == career_id:
			return i

	return -1


func _ensure_profile_structure() -> void:
	if not profile is Dictionary:
		profile = {}

	if not profile.has("initialized"):
		profile["initialized"] = false

	if not profile.has("nickname"):
		profile["nickname"] = ""

func _ensure_player_nicknames_structure() -> void:
	if not player_nicknames.has("keyboard"):
		player_nicknames["keyboard"] = ""

	if not player_nicknames.has("gamepads"):
		player_nicknames["gamepads"] = {}


# ============================================================
# AUDIO
# ============================================================

func get_audio_setting(audio_name: String, default_value = null):
	_ensure_audio_structure()

	return audio_settings.get(audio_name, default_value)


func set_audio_setting(audio_name: String, value) -> void:
	_ensure_audio_structure()

	audio_settings[audio_name] = value

	save_profile()


func reset_audio_settings() -> void:
	audio_settings = {
		"master_volume": 1.0,
		"music_volume": 1.0,
		"sfx_volume": 1.0
	}

	save_profile()

func apply_audio_settings() -> void:
	AudioServer.set_bus_volume_linear(
		AudioServer.get_bus_index("Master"),
		audio_settings.get("master_volume", 1.0)
	)

	var music_bus := AudioServer.get_bus_index("Music")

	if music_bus >= 0:
		AudioServer.set_bus_volume_linear(
			music_bus,
			audio_settings.get("music_volume", 1.0)
		)

	var sfx_bus := AudioServer.get_bus_index("SFX")

	if sfx_bus >= 0:
		AudioServer.set_bus_volume_linear(
			sfx_bus,
			audio_settings.get("sfx_volume", 1.0)
		)


func _ensure_audio_structure() -> void:
	if not audio_settings is Dictionary:
		audio_settings = {}

	if not audio_settings.has("master_volume"):
		audio_settings["master_volume"] = 1.0

	if not audio_settings.has("music_volume"):
		audio_settings["music_volume"] = 1.0

	if not audio_settings.has("sfx_volume"):
		audio_settings["sfx_volume"] = 1.0


# ============================================================
# CONTROLES
# ============================================================

## Clé de sauvegarde d'un joueur clavier :
## "keyboard" pour le clavier 1 (format historique),
## "keyboard_2", "keyboard_3"… pour les suivants.
func _keyboard_key(keyboard_index: int) -> String:
	if keyboard_index >= 1:
		return "keyboard_%d" % (keyboard_index + 1)

	return "keyboard"


func get_keyboard_binding(
	action: String,
	default_value = null,
	keyboard_index: int = 0
):
	_ensure_control_structure()

	var key := _keyboard_key(keyboard_index)

	if not control_settings.get(key) is Dictionary:
		return default_value

	return control_settings[key].get(
		action,
		default_value
	)


func set_keyboard_binding(
	action: String,
	event_data,
	keyboard_index: int = 0
) -> void:
	_ensure_control_structure()

	var key := _keyboard_key(keyboard_index)

	if not control_settings.get(key) is Dictionary:
		control_settings[key] = {}

	control_settings[key][action] = event_data

	save_profile()


func reset_keyboard_bindings(
	default_bindings: Dictionary,
	keyboard_index: int = 0
) -> void:
	_ensure_control_structure()

	control_settings[_keyboard_key(keyboard_index)] = (
		default_bindings.duplicate(true)
	)

	save_profile()


func get_gamepad_binding(
	device_id: int,
	action: String,
	default_value = null
):
	_ensure_control_structure()

	var device_key := str(device_id)

	if not control_settings["gamepads"].has(device_key):
		return default_value

	return control_settings["gamepads"][device_key].get(
		action,
		default_value
	)


func set_gamepad_binding(
	device_id: int,
	action: String,
	event_data
) -> void:
	_ensure_control_structure()

	var device_key := str(device_id)

	if not control_settings["gamepads"].has(device_key):
		control_settings["gamepads"][device_key] = {}

	control_settings["gamepads"][device_key][action] = event_data

	save_profile()


func reset_gamepad_bindings(
	device_id: int,
	default_bindings: Dictionary
) -> void:
	_ensure_control_structure()

	var device_key := str(device_id)

	control_settings["gamepads"][device_key] = (
		default_bindings.duplicate(true)
	)

	save_profile()


func get_gamepad_settings(device_id: int) -> Dictionary:
	_ensure_control_structure()

	var device_key := str(device_id)

	if not control_settings["gamepads"].has(device_key):
		return {}

	return control_settings["gamepads"][device_key]


func clear_gamepad_settings(device_id: int) -> void:
	_ensure_control_structure()

	var device_key := str(device_id)

	control_settings["gamepads"].erase(device_key)

	save_profile()


func _ensure_control_structure() -> void:
	if not control_settings is Dictionary:
		control_settings = {}

	if not control_settings.has("keyboard"):
		control_settings["keyboard"] = {}

	if not control_settings["keyboard"] is Dictionary:
		control_settings["keyboard"] = {}

	if not control_settings.has("gamepads"):
		control_settings["gamepads"] = {}

	if not control_settings["gamepads"] is Dictionary:
		control_settings["gamepads"] = {}


# ============================================================
# AFFICHAGE - ACCES AUX PARAMETRES
# ============================================================

func get_display_setting(display_name: String, default_value = null):
	_ensure_display_structure()

	return display_settings.get(
		display_name,
		default_value
	)


func set_display_setting(display_name: String, value) -> void:
	_ensure_display_structure()

	display_settings[display_name] = value

	save_profile()


func reset_display_settings() -> void:
	display_settings = {
		"window_mode": DEFAULT_WINDOW_MODE,
		"resolution": DEFAULT_RESOLUTION,
		"vsync": DEFAULT_VSYNC,
		"ui_scale": DEFAULT_UI_SCALE
	}

	save_profile()

	apply_display_settings()


func _ensure_display_structure() -> void:
	if not display_settings is Dictionary:
		display_settings = {}

	if not display_settings.has("window_mode"):
		display_settings["window_mode"] = DEFAULT_WINDOW_MODE

	if not display_settings.has("resolution"):
		display_settings["resolution"] = DEFAULT_RESOLUTION

	# JSON transforme les Vector2i en tableau.
	# On reconvertit donc ici les anciennes sauvegardes.
	if display_settings["resolution"] is Array:
		var resolution_array: Array = display_settings["resolution"]

		if resolution_array.size() >= 2:
			display_settings["resolution"] = Vector2i(
				int(resolution_array[0]),
				int(resolution_array[1])
			)
		else:
			display_settings["resolution"] = DEFAULT_RESOLUTION

	if not display_settings["resolution"] is Vector2i:
		display_settings["resolution"] = DEFAULT_RESOLUTION

	if not display_settings.has("vsync"):
		display_settings["vsync"] = DEFAULT_VSYNC

	if not display_settings.has("ui_scale"):
		display_settings["ui_scale"] = DEFAULT_UI_SCALE


func _ensure_career_structure() -> void:
	if not career is Dictionary:
		career = {}

	if not career.has("unlocked_cars") or not career["unlocked_cars"] is Array:
		career["unlocked_cars"] = []

	# Nettoie les vieilles sauvegardes : voitures connues, sans doublon.
	var cleaned: Array = []

	for car_id in career["unlocked_cars"]:
		var id := String(car_id)

		if CarCatalog.has_car(id) and not cleaned.has(id):
			cleaned.append(id)

	career["unlocked_cars"] = cleaned

	if not career.has("unlocked_tracks") or not career["unlocked_tracks"] is Array:
		career["unlocked_tracks"] = [0]

	var cleaned_tracks: Array[int] = [0]

	for track_id in career["unlocked_tracks"]:
		var id := int(track_id)

		for track in TrackCatalog.get_tracks():
			if int(track.get("id", -1)) == id and not cleaned_tracks.has(id):
				cleaned_tracks.append(id)

	career["unlocked_tracks"] = cleaned_tracks

	if not career.has("saves") or not career["saves"] is Array:
		career["saves"] = []

	var cleaned_saves: Array[Dictionary] = []

	for career_save in career["saves"]:
		if not career_save is Dictionary:
			continue

		var career_id_value := String(career_save.get("id", ""))
		var career_name_value := String(career_save.get("name", "")).strip_edges()

		if career_id_value.is_empty() or career_name_value.is_empty():
			continue

		if not career_save.get("event_results", {}) is Dictionary:
			career_save["event_results"] = {}

		if not career_save.get("unlocked_cars", []) is Array:
			career_save["unlocked_cars"] = []

		var saved_cars: Array[String] = []
		for car_id in career_save["unlocked_cars"]:
			var car_id_value := String(car_id)
			if CarCatalog.has_car(car_id_value) and not saved_cars.has(car_id_value):
				saved_cars.append(car_id_value)
		career_save["unlocked_cars"] = saved_cars

		if not career_save.get("unlocked_tracks", []) is Array:
			career_save["unlocked_tracks"] = [0]

		var saved_tracks: Array[int] = [0]
		for track_id in career_save["unlocked_tracks"]:
			var track_id_value := int(track_id)
			for track in TrackCatalog.get_tracks():
				if int(track.get("id", -1)) == track_id_value and not saved_tracks.has(track_id_value):
					saved_tracks.append(track_id_value)
		career_save["unlocked_tracks"] = saved_tracks

		cleaned_saves.append(career_save)

	career["saves"] = cleaned_saves


# ============================================================
# AFFICHAGE - APPLICATION COMPLETE
# ============================================================

func apply_display_settings() -> void:
	_ensure_display_structure()

	var mode: DisplayServer.WindowMode = get_display_setting(
			"window_mode",
			DEFAULT_WINDOW_MODE
		)

	var resolution: Vector2i = get_display_setting(
		"resolution",
		DEFAULT_RESOLUTION
	)

	var vsync: bool = bool(
		get_display_setting(
			"vsync",
			DEFAULT_VSYNC
		)
	)

	var ui_scale: String = str(
		get_display_setting(
			"ui_scale",
			DEFAULT_UI_SCALE
		)
	)

	_apply_window_mode(mode, resolution)
	_apply_vsync(vsync)
	_apply_ui_scale(ui_scale)


# ============================================================
# AFFICHAGE - MODE DE FENETRE
# ============================================================

func _apply_window_mode(
	mode: DisplayServer.WindowMode,
	resolution: Vector2i
) -> void:

	match mode:

		DisplayServer.WINDOW_MODE_WINDOWED:
			# En mode fenêtré, la résolution correspond
			# directement à la taille de la fenêtre.

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			DisplayServer.window_set_size(resolution)


		DisplayServer.WINDOW_MODE_FULLSCREEN:
			# Plein écran fenêtré / borderless.
			#
			# La résolution choisie n'est PAS appliquée
			# au moniteur. Le jeu utilise la résolution
			# native actuelle du moniteur.

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN
			)


		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			# Pour l'exclusif, on passe d'abord en fenêtré,
			# on définit la résolution, puis on repasse
			# en exclusif.

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			DisplayServer.window_set_size(resolution)

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
			)


		_:
			# Sécurité en cas de valeur invalide.

			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			DisplayServer.window_set_size(
				DEFAULT_RESOLUTION
			)


# ============================================================
# AFFICHAGE - V-SYNC
# ============================================================

func _apply_vsync(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED
		)
	else:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_DISABLED
		)


# ============================================================
# AFFICHAGE - ECHELLE UI
# ============================================================

func _apply_ui_scale(scale_name: String) -> void:
	var scale := 1.0

	match scale_name:
		"small":
			scale = 0.85

		"normal":
			scale = 1.0

		"large":
			scale = 1.15

		_:
			scale = 1.0

	get_tree().root.content_scale_factor = scale
