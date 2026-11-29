extends Control
class_name RaceRecap


const RESULT_ROW_SCENE := preload(
	"res://ui/scene/RaceResultRow.tscn"
)


@onready var title_label: Label = $MarginContainer/VBoxContainer/Title

@onready var track_name_label: Label = $MarginContainer/VBoxContainer/TrackName

@onready var results_list: VBoxContainer = $MarginContainer/VBoxContainer/ResultsPanel/MarginContainer/ResultsScroll/ResultsList

@onready var best_lap_name_label: Label = $MarginContainer/VBoxContainer/BestLapPanel/BestLapNameLabel

@onready var best_lap_label: Label = $MarginContainer/VBoxContainer/BestLapPanel/BestLapLabel

@onready var restart_button: Button = $MarginContainer/VBoxContainer/Buttons/RestartButton

@onready var track_selection_button: Button = $MarginContainer/VBoxContainer/Buttons/TrackSelectionButton

@onready var main_menu_button: Button = $MarginContainer/VBoxContainer/Buttons/MainMenuButton

@onready var focus_manager: MenuFocusManager = $MenuFocusManager

var results: Array[Dictionary] = []

var global_best_lap: float = 0.0
var global_best_lap_participant: String = ""

var global_best_sections: Array[float] = []


func _ready() -> void:
	AudioManager.play_results_music()
	restart_button.pressed.connect(
		_on_restart_pressed
	)

	track_selection_button.pressed.connect(
		_on_track_selection_pressed
	)

	main_menu_button.pressed.connect(
		_on_main_menu_pressed
	)

	results = GameManager.get_last_race_results()
	var race_config: RaceConfig = GameManager.get_active_race_config()
	var career_summary := ""

	if race_config != null:
		track_name_label.text = "Circuit : " + race_config.track.name

		if race_config.is_championship():
			if not race_config.race_completed or not GameManager.record_championship_race_results():
				track_selection_button.disabled = true

			restart_button.hide()
			track_selection_button.text = "CLASSEMENT DU CHAMPIONNAT ›"
		elif race_config.is_career():
			career_summary = (
				_record_career_result(race_config)
				if race_config.race_completed
				else "Course interrompue — aucun résultat de carrière n'a été enregistré."
			)
			main_menu_button.text = "RETOUR À LA CARRIÈRE"

		BestTimesManager.save_race_results(
			results,
			race_config
		)

	_build_results()
	if not career_summary.is_empty():
		_add_career_summary(career_summary)
	AudioManager.bind_sound_btt()
	set_focus()


func _record_career_result(race_config: RaceConfig) -> String:
	var player_result: Dictionary = {}

	for result in results:
		if not bool(result.get("is_ai", false)):
			player_result = result
			break

	if player_result.is_empty():
		push_error("RaceRecap : résultat du joueur carrière introuvable.")
		return ""

	var outcome: Dictionary = SaveManager.record_career_event_result(
		race_config.career_id,
		race_config.career_event_id,
		int(player_result.get("position", 0)),
		String(player_result.get("car_id", ""))
	)

	if outcome.is_empty():
		return ""

	var summary := (
		"Épreuve remportée !" if bool(outcome.get("won", false))
		else "Épreuve non remportée — vous pourrez la retenter."
	)
	var rewards: Array = outcome.get("rewards", [])

	if not rewards.is_empty():
		summary += "\n" + "\n".join(rewards)

	return summary


func _add_career_summary(summary: String) -> void:
	var label := Label.new()
	label.text = summary
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("#ffe082"))
	results_list.add_child(label)


func set_focus() -> void:
	var race_config: RaceConfig = GameManager.get_active_race_config()

	if race_config != null and race_config.is_championship():
		focus_manager.set_horizontal_navigation([
			main_menu_button,
			track_selection_button
		], false)
		focus_manager.set_neighbors(main_menu_button, null, null, null, track_selection_button)
		focus_manager.set_neighbors(track_selection_button, null, null, main_menu_button)
		return

	focus_manager.set_vertical_navigation([
		results_list,
		main_menu_button
	])
	
	focus_manager.set_neighbors(main_menu_button,null,null,restart_button,track_selection_button)
	focus_manager.set_neighbors(track_selection_button,null,null,main_menu_button,restart_button)
	focus_manager.set_neighbors(restart_button,null,null,track_selection_button,main_menu_button)


func _build_results() -> void:

	# Contre-la-montre : classement des tours de la session.
	var race_config: RaceConfig = GameManager.get_active_race_config()

	if race_config != null and race_config.is_time_trial() and not GameManager.last_ghost_laps.is_empty():
		_build_time_trial()
		return

	if results.is_empty():

		push_warning(
			"RaceRecap : aucun résultat disponible."
		)

		return

	_build_title()
	
	_find_global_bests()

	_build_result_rows()

	_update_global_best_label()


# ============================================================
# CONTRE-LA-MONTRE : classement des tours et médailles
# ============================================================
# Chaque tour valide de la session est une ligne, comme un pilote dans
# un classement, du plus rapide au plus lent. Le meilleur temps du
# joueur avec cette voiture sur ce circuit est enregistré d'office
# (son fantôme Or ; le Platine est le meilleur de tous les joueurs).
# Les boutons ARGENT et BRONZE gardent un tour comme fantôme de cette
# médaille (un par médaille : si elle existe
# déjà, un second appui confirme le remplacement). Ces fantômes sont
# proposés sur l'écran des IA (« Flavien Or »).

const TT_FONT_SIZE := 28
const TT_SMALL_FONT_SIZE := 20
const TT_BUTTON_MEDALS := ["argent", "bronze"]

var _tt_laps: Array[Dictionary] = []
var _tt_medals: Dictionary = {}
var _tt_medals_label: Label = null
# Bouton en attente de confirmation (remplacement d'une médaille).
var _tt_pending: Button = null
# Boutons de médaille de toutes les lignes.
var _tt_buttons: Array[Button] = []


func _build_time_trial() -> void:
	_tt_laps.clear()
	_tt_laps.append_array(GameManager.last_ghost_laps)
	_tt_laps.sort_custom(func(a, b): return float(a["lap_time"]) < float(b["lap_time"]))

	var first: Dictionary = _tt_laps[0]
	title_label.text = "CONTRE-LA-MONTRE"
	best_lap_name_label.text = String(first.get("nickname", "?"))
	best_lap_label.text = _format_time(float(first["lap_time"]))

	for child in results_list.get_children():
		child.queue_free()

	_tt_medals_label = Label.new()
	_tt_medals_label.add_theme_font_size_override("font_size", TT_SMALL_FONT_SIZE)
	_tt_medals_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tt_medals_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	results_list.add_child(_tt_medals_label)
	_refresh_medals()

	var best := float(first["lap_time"])
	_tt_buttons.clear()

	for i in range(_tt_laps.size()):
		results_list.add_child(_time_trial_row(i, _tt_laps[i], best))

	_refresh_medal_buttons()


func _time_trial_row(rank: int, lap: Dictionary, best: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var lap_time := float(lap["lap_time"])

	var cells := [
		[RaceParticipantHUD.PLACE.get(rank + 1, str(rank + 1)), 90, HORIZONTAL_ALIGNMENT_CENTER],
		["Tour %d" % int(lap.get("lap", 0)), 120, HORIZONTAL_ALIGNMENT_LEFT],
		[_format_time(lap_time), 150, HORIZONTAL_ALIGNMENT_RIGHT],
		["" if rank == 0 else "+%.3f" % (lap_time - best), 120, HORIZONTAL_ALIGNMENT_RIGHT],
	]

	for cell in cells:
		var label := Label.new()
		label.text = cell[0]
		label.custom_minimum_size = Vector2(cell[1], 0)
		label.horizontal_alignment = cell[2]
		label.add_theme_font_size_override("font_size", TT_FONT_SIZE)
		row.add_child(label)

	(row.get_child(0) as Label).modulate = RaceParticipantHUD.POSITION_COLORS.get(rank + 1, Color.WHITE)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(24, 0)
	row.add_child(spacer)

	for medal in TT_BUTTON_MEDALS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(170, 0)
		button.add_theme_font_size_override("font_size", TT_SMALL_FONT_SIZE)
		button.add_theme_color_override("font_color", GhostManager.MEDAL_COLORS[medal])
		button.set_meta("medal", medal)
		button.set_meta("label", "GARDER EN %s" % String(GhostManager.MEDAL_NAMES[medal]).to_upper())
		button.text = button.get_meta("label")
		button.set_meta("lap_time", float(lap["lap_time"]))
		button.pressed.connect(_on_medal_pressed.bind(button, lap, medal))
		row.add_child(button)
		_tt_buttons.append(button)

	return row


func _on_medal_pressed(button: Button, lap: Dictionary, medal: String) -> void:
	# Médaille déjà prise par un autre tour : confirmer le remplacement.
	var current: Dictionary = _tt_medals.get(medal, {})
	var same_lap := not current.is_empty() and is_equal_approx(float(current.get("lap_time", 0.0)), float(lap["lap_time"]))

	if not current.is_empty() and not same_lap and _tt_pending != button:
		_cancel_pending()
		_tt_pending = button
		button.text = "REMPLACER %s ?" % _format_time(float(current["lap_time"]))
		return

	_cancel_pending()

	if GhostManager.save_medal(lap, medal):
		_refresh_medals()
		_refresh_medal_buttons()


## « ARGENT GARDÉ » sur le seul tour qui détient la médaille ; les
## autres boutons reprennent leur libellé.
func _refresh_medal_buttons() -> void:
	for button in _tt_buttons:
		var medal := String(button.get_meta("medal"))
		var kept: Dictionary = _tt_medals.get(medal, {})

		if not kept.is_empty() and is_equal_approx(float(kept.get("lap_time", 0.0)), float(button.get_meta("lap_time"))):
			button.text = "%s GARDÉ" % String(GhostManager.MEDAL_NAMES[medal]).to_upper()
		else:
			button.text = button.get_meta("label")


func _cancel_pending() -> void:
	_tt_pending = null
	_refresh_medal_buttons()


## Fantômes du joueur pour ce circuit et cette voiture.
func _refresh_medals() -> void:
	var lap: Dictionary = _tt_laps[0]
	_tt_medals = GhostManager.load_medals(int(lap.get("track_id", -1)), String(lap.get("car_id", "")), String(lap.get("nickname", "")))

	var parts: PackedStringArray = []
	var record := GhostManager.load_best_ghost(int(lap.get("track_id", -1)), String(lap.get("car_id", "")))

	parts.append("Platine %s" % (
		"%s (%s)" % [_format_time(float(record["lap_time"])), String(record.get("nickname", "?"))]
		if not record.is_empty() else "—"
	))

	for medal in GhostManager.MEDALS:
		var data: Dictionary = _tt_medals.get(medal, {})
		parts.append("%s %s" % [
			GhostManager.MEDAL_NAMES[medal],
			_format_time(float(data["lap_time"])) if not data.is_empty() else "—"
		])

	_tt_medals_label.text = "Fantômes avec cette voiture : " + "   ·   ".join(parts) + "\n(Platine : le meilleur de tous les joueurs. Or : ton meilleur temps, enregistré d'office.)"


func _build_title() -> void:
	
	var nickname : String = results.get(0).get(
				"nickname",
				"?"
			)
	title_label.text = nickname + " GAGNE LA COURSE !"

func _find_global_bests() -> void:

	global_best_lap = 0.0
	global_best_lap_participant = ""

	global_best_sections.clear()

	var section_count := 0

	# --------------------------------------------------------
	# Déterminer le nombre de secteurs
	# --------------------------------------------------------
	for result in results:

		var best_sections: Array = (
			result.get(
				"best_section_times",
				[]
			)
		)

		section_count = max(
			section_count,
			best_sections.size()
		)


	for i in range(section_count):

		global_best_sections.append(
			0.0
		)

	# --------------------------------------------------------
	# Meilleur tour + meilleurs secteurs
	# --------------------------------------------------------
	for result in results:

		var nickname := String(
			result.get(
				"nickname",
				"?"
			)
		)

		var best_lap := float(
			result.get(
				"best_lap_time",
				0.0
			)
		)

		if (
			best_lap > 0.0
			and (
				global_best_lap <= 0.0
				or best_lap < global_best_lap
			)
		):

			global_best_lap = best_lap
			global_best_lap_participant = nickname


		var best_sections: Array = (
			result.get(
				"best_section_times",
				[]
			)
		)

		for i in range(
			min(
				best_sections.size(),
				global_best_sections.size()
			)
		):

			var value := float(
				best_sections[i]
			)

			if value <= 0.0:
				continue

			if (
				global_best_sections[i] <= 0.0
				or value < global_best_sections[i]
			):

				global_best_sections[i] = value


func _build_result_rows() -> void:

	for child in results_list.get_children():
		child.queue_free()

	var section_count := (
		global_best_sections.size()
	)

	for result in results:

		var row := RESULT_ROW_SCENE.instantiate()

		results_list.add_child(row)

		row.setup(
			result,
			global_best_lap,
			global_best_sections,
			section_count
		)


func _update_global_best_label() -> void:

	if global_best_lap <= 0.0:
		best_lap_name_label.text = (
			"DNF"
		)
		best_lap_label.text = (
			"--:--.---"
		)
		return
	
	best_lap_name_label.text = (
			global_best_lap_participant
		)
	
	best_lap_label.text = (
		"%s"
		% [
			_format_time(global_best_lap)
		]
	)


func _on_restart_pressed() -> void:

	if not GameManager.restart_active_race():
		return

	AudioManager.play_start_event()
	await get_tree().create_timer(1.0).timeout
	NavigationManager.go("Race",true,true)


func _on_track_selection_pressed() -> void:
	var race_config: RaceConfig = GameManager.get_active_race_config()

	if race_config != null and race_config.is_championship():
		NavigationManager.go("ChampionshipStandings")
		return

	GameManager.prepare_race_setup()

	NavigationManager.go("RaceSetup")


func _on_main_menu_pressed() -> void:
	var race_config: RaceConfig = GameManager.get_active_race_config()

	GameManager.clear_active_race()

	if race_config != null and race_config.is_career():
		NavigationManager.go("CareerEvents")
	else:
		NavigationManager.go("MainMenu")


func _format_time(time_seconds: float) -> String:

	if time_seconds <= 0.0:
		return "--:--.---"

	var minutes := int(
		time_seconds
	 / 60)

	var seconds := int(
		time_seconds
	) % 60

	var milliseconds := int(
		(time_seconds - floor(time_seconds))
		* 1000.0
	)

	if minutes == 0:
		return "%02d.%03d" % [
		seconds,
		milliseconds
	]

	return "%02d:%02d.%03d" % [
		minutes,
		seconds,
		milliseconds
	]
