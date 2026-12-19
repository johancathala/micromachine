extends Control

const CAREER_CATALOG = preload("res://ui/script/career/CareerCatalog.gd")
const CHAMPIONSHIP_LAPS := [3, 5, 5, 3]

@onready var career_name_label: Label = $Margin/VBox/Header/CareerName
@onready var progress_label: Label = $Margin/VBox/Header/Progress
@onready var event_title_label: Label = $Margin/VBox/EventTitle
@onready var details_label: Label = $Margin/VBox/Details
@onready var attempt_label: Label = $Margin/VBox/Attempt
@onready var reward_label: Label = $Margin/VBox/Reward
@onready var previous_button: Button = $Margin/VBox/Navigation/PreviousButton
@onready var event_number_label: Label = $Margin/VBox/Navigation/EventNumber
@onready var next_button: Button = $Margin/VBox/Navigation/NextButton
@onready var back_button: Button = $Margin/VBox/Buttons/BackButton
@onready var start_button: Button = $Margin/VBox/Buttons/StartButton
@onready var focus_manager: MenuFocusManager = $MenuFocusManager

var career_id := ""
var career_data: Dictionary = {}
var available_events: Array[Dictionary] = []
var selected_index := 0


func _ready() -> void:
	AudioManager.bind_sound_btt()
	career_id = GameManager.active_career_id
	career_data = SaveManager.get_career(career_id)

	if career_data.is_empty():
		push_error("CareerEvents : carrière active introuvable.")
		back_button.pressed.connect(func(): NavigationManager.go("CareerHome"))
		start_button.disabled = true
		return

	career_name_label.text = String(career_data["name"])
	available_events.clear()

	for event in CAREER_CATALOG.get_events():
		if CAREER_CATALOG.is_event_available(event, career_data):
			available_events.append(event)

	selected_index = _first_unwon_available_event_index()

	if available_events.is_empty():
		event_title_label.text = "CARRIÈRE TERMINÉE !"
		details_label.text = "Toutes les épreuves ont été gagnées."
		attempt_label.text = ""
		reward_label.text = ""
		start_button.disabled = true

	back_button.pressed.connect(func(): NavigationManager.go("MainMenu"))
	previous_button.pressed.connect(_move_selection.bind(-1))
	next_button.pressed.connect(_move_selection.bind(1))
	start_button.pressed.connect(_start_event)
	_refresh_event()
	focus_manager.set_vertical_navigation([
		next_button,
		start_button
	])
	focus_manager.set_horizontal_navigation([
		back_button,
		start_button
	])
	focus_manager.set_horizontal_navigation([
		previous_button,
		next_button,
	])
	focus_manager.set_focus(start_button)


func _first_unwon_available_event_index() -> int:
	var event_results: Dictionary = career_data.get("event_results", {})

	for i in range(available_events.size()):
		var event_id := String(available_events[i]["id"])
		var result: Dictionary = event_results.get(event_id, {})

		if not bool(result.get("won", false)):
			return i

	return 0


func _move_selection(direction: int) -> void:
	if available_events.is_empty():
		return

	selected_index = posmod(selected_index + direction, available_events.size())
	_refresh_event()


func _refresh_event() -> void:
	progress_label.text = "%d%%" % CAREER_CATALOG.get_progress(career_data)
	previous_button.disabled = available_events.size() < 2
	next_button.disabled = available_events.size() < 2

	if available_events.is_empty():
		event_number_label.text = "0 / 0"
		return

	var event: Dictionary = available_events[selected_index]
	var events: Array[Dictionary] = CAREER_CATALOG.get_events()
	var event_results: Dictionary = career_data.get("event_results", {})
	var result: Dictionary = event_results.get(String(event["id"]), {})
	var event_position := 0

	for i in range(events.size()):
		if String(events[i]["id"]) == String(event["id"]):
			event_position = i + 1
			break

	event_title_label.text = String(event["title"])
	event_number_label.text = "%d / %d épreuves" % [event_position, events.size()]
	details_label.text = _event_details(event)
	attempt_label.text = _attempt_text(result)
	reward_label.text = _reward_text(event)
	start_button.disabled = false


func _event_details(event: Dictionary) -> String:
	var difficulty: String = RaceConfig.AI_PILOT_NAMES[int(event["difficulty"])]
	var text := "Groupe %s · Niveau %s" % [String(event["group"]), difficulty]

	if String(event["kind"]) == "championship":
		text += "\n4 courses : Classique → Paddock 1 → Paddock 2 → Reverse"
		text += "\n%d / %d / %d / %d tours · %s" % [
			int(event["championship_laps"][0]),
			int(event["championship_laps"][1]),
			int(event["championship_laps"][2]),
			int(event["championship_laps"][3]),
			"avec arrêts au stand" if bool(event["tire_wear"]) else "sans arrêt au stand"
		]
	elif String(event["kind"]) == "elimination":
		text += "\nÉlimination · premier à %d points" % CAREER_CATALOG.ELIMINATION_TARGET_SCORE
	else:
		var track := TrackCatalog.get_track(int(event["track_id"]))
		text += "\n%s · %d tours · voiture du groupe %s" % [
			String(track.get("name", "?")),
			int(event["lap_count"]),
			String(event["group"])
		]

	return text


func _attempt_text(result: Dictionary) -> String:
	if result.is_empty():
		return "Pas encore disputée"

	var rank := int(result.get("position", 0))
	var place := "Vainqueur" if rank == 1 else "%sᵉ" % str(rank)
	var car := CarCatalog.get_car(String(result.get("car_id", "")))
	var car_name := car.display_name if car != null else "voiture inconnue"
	return "Meilleur résultat : %s avec %s" % [place, car_name]


func _reward_text(event: Dictionary) -> String:
	var rewards: PackedStringArray = []
	var car_id := String(event.get("reward_car", ""))

	if not car_id.is_empty():
		var car := CarCatalog.get_car(car_id)
		rewards.append("Voiture : %s" % (car.display_name if car != null else car_id))

	var track_id := int(event.get("reward_track", -1))

	if track_id >= 0:
		var track := TrackCatalog.get_track(track_id)
		rewards.append("Circuit : %s" % String(track.get("name", "?")))

	return "Récompense si victoire : " + " · ".join(rewards) if not rewards.is_empty() else ""


func _start_event() -> void:
	if available_events.is_empty():
		return

	var event: Dictionary = available_events[selected_index]
	var config := RaceConfig.new()
	config.mode = GameManager.GameMode.SINGLE_RACE
	config.race_rules = (
		RaceConfig.RaceRules.ELIMINATION
		if String(event["kind"]) == "elimination"
		else RaceConfig.RaceRules.CLASSIC
	)
	config.track = TrackCatalog.get_track(int(event["track_id"])).duplicate(true)
	config.lap_count = int(event.get("lap_count", 3))
	config.target_score = CAREER_CATALOG.ELIMINATION_TARGET_SCORE
	config.tire_wear = bool(event.get("tire_wear", true))
	config.career_id = career_id
	config.career_event_id = String(event["id"])
	config.career_group = String(event["group"])

	var colors := ColorCatalog.get_colors()

	if colors.is_empty():
		push_error("CareerEvents : aucune couleur de voiture n'est disponible.")
		return

	config.ai_slots.clear()

	var drivers: Array[Dictionary] = []

	if String(event["kind"]) == "duel":
		var driver := AIDriverRoster.get_driver(String(event["driver_id"]))
		if not driver.is_empty():
			drivers.append(driver)
	else:
		for driver in AIDriverRoster.for_level(int(event["difficulty"])):
			drivers.append(driver)
			if drivers.size() >= RaceConfig.TOTAL_RACE_SLOTS - 1:
				break

	var ai_cars: Array[CarDefinition] = SaveManager.get_unlocked_cars_in_group(
		config.career_group,
		config.career_id
	)

	if ai_cars.is_empty():
		push_error("CareerEvents : aucune voiture IA disponible dans le groupe requis.")
		return

	if drivers.is_empty():
		push_error("CareerEvents : aucun adversaire défini pour cette épreuve.")
		return

	for i in range(drivers.size()):
		var driver := drivers[i]
		config.ai_slots.append({
			"pilot": int(driver["level"]),
			"driver": String(driver["id"]),
			"style": String(driver["style"]),
			"car_id": ai_cars[i % ai_cars.size()].id,
			"color_id": String(colors[(i + 1) % colors.size()]["id"])
		})

	if String(event["kind"]) == "championship":
		config.mode = GameManager.GameMode.CHAMPIONSHIP
		var lap_counts: Array = event["championship_laps"]

		for i in range(CAREER_CATALOG.CHAMPIONSHIP_TRACK_ORDER.size()):
			var track: Dictionary = TrackCatalog.get_track(CAREER_CATALOG.CHAMPIONSHIP_TRACK_ORDER[i]).duplicate(true)
			track["lap_count"] = int(lap_counts[i])
			config.championship_tracks.append(track)
	elif config.allows_ai():
		var scheduled_track := config.track.duplicate(true)
		scheduled_track["lap_count"] = config.lap_count
		config.championship_tracks.append(scheduled_track)

	config.build_participants()
	GameManager.set_pending_race_config(config)
	NavigationManager.go("CarSelection")

func _on_back_pressed() -> void:
	NavigationManager.go_back_menu()
