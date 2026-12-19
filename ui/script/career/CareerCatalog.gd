extends RefCounted

const CHAMPIONSHIP_TRACK_ORDER := [0, 1, 2, 4]
const ELIMINATION_TARGET_SCORE := 20
const DEFAULT_LAP_COUNT := 5

const CHAPTERS := [
	{
		"id": "d_novice",
		"group": "D",
		"difficulty": RaceConfig.AIPilot.NOVICE,
		"duels": [
			{"driver": "gaspard", "track": 0, "laps": 2, "reward_track": 1},
			{"driver": "samuel", "track": 1, "laps": 3, "reward_track": 2},
			{"driver": "abel", "track": 2, "laps": 3, "reward_track": 4},
			{"driver": "livia", "track": 4, "laps": 2}
		],
		"championship": "no_stop",
		"championship_laps": [3, 4, 4, 3],
		"reward_car": "dacia"
	},
	{
		"id": "d_medium",
		"group": "D",
		"difficulty": RaceConfig.AIPilot.MEDIUM,
		"duels": [
			{"driver": "gabin", "track": 0, "laps": 3},
			{"driver": "yanis", "track": 4, "laps": 3},
			{"driver": "lenny", "track": 1, "laps": 4},
			{"driver": "axel", "track": 2, "laps": 4}
		],
		"championship": "pit_stops",
		"championship_laps": [4, 7, 7, 4],
		"reward_car": "laguna"
	},
	{
		"id": "c_medium",
		"group": "C",
		"difficulty": RaceConfig.AIPilot.MEDIUM,
		"duels": [
			{"driver": "william_toulouse", "track": 0, "laps": 3, "ghost": true, "reward_car": "clio"},
			{"driver": "bernard_valois", "track": 4, "laps": 3, "ghost": true},
			{"driver": "le_mos", "track": 1, "laps": 3, "ghost": true},
			{"driver": "daniel_dupont", "track": 2, "laps": 3, "ghost": true}
		],
		"championship": "pit_stops",
		"championship_laps": [4, 7, 7, 4],
		"reward_car": "bmw"
	},
	{
		"id": "b_medium",
		"group": "B",
		"difficulty": RaceConfig.AIPilot.MEDIUM,
		"duels": [
			{"driver": "gabin", "track": 0, "laps": DEFAULT_LAP_COUNT},
			{"driver": "yanis", "track": 4, "laps": DEFAULT_LAP_COUNT},
			{"driver": "lenny", "track": 1, "laps": DEFAULT_LAP_COUNT},
			{"driver": "axel", "track": 2, "laps": DEFAULT_LAP_COUNT}
		],
		"championship": "pit_stops",
		"championship_laps": [4, 7, 7, 4],
		"reward_car": "police"
	},
	{
		"id": "d_expert",
		"group": "D",
		"difficulty": RaceConfig.AIPilot.EXPERT,
		"duels": [
			{"driver": "niki_laurage", "track": 0, "laps": DEFAULT_LAP_COUNT},
			{"driver": "ayrton_sauna", "track": 1, "laps": DEFAULT_LAP_COUNT}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "poubelle"
	},
	{
		"id": "c_expert",
		"group": "C",
		"difficulty": RaceConfig.AIPilot.EXPERT,
		"duels": [
			{"driver": "lewis_hamiltemps", "track": 4, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "Auriz_vatonnem", "track": 2, "laps": DEFAULT_LAP_COUNT, "ghost": true}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "gti"
	},
	{
		"id": "b_expert",
		"group": "B",
		"difficulty": RaceConfig.AIPilot.EXPERT,
		"duels": [
			{"driver": "max_verstapenade", "track": 0, "laps": DEFAULT_LAP_COUNT},
			{"driver": "michael_choumache", "track": 4, "laps": DEFAULT_LAP_COUNT},
			{"driver": "alain_prout", "track": 1, "laps": DEFAULT_LAP_COUNT},
			{"driver": "fernando_au_lonzo", "track": 2, "laps": DEFAULT_LAP_COUNT}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "ferrari"
	},
	{
		"id": "a_medium",
		"group": "A",
		"difficulty": RaceConfig.AIPilot.MEDIUM,
		"duels": [
			{"driver": "gabin", "track": 0, "laps": DEFAULT_LAP_COUNT},
			{"driver": "yanis", "track": 4, "laps": DEFAULT_LAP_COUNT},
			{"driver": "lenny", "track": 1, "laps": DEFAULT_LAP_COUNT},
			{"driver": "axel", "track": 2, "laps": DEFAULT_LAP_COUNT}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "pompier"
	},
	{
		"id": "a_expert",
		"group": "A",
		"difficulty": RaceConfig.AIPilot.EXPERT,
		"duels": [
			{"driver": "max_verstapenade", "track": 0, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "michael_choumache", "track": 4, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "fernando_au_lonzo", "track": 1, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "lewis_hamiltemps", "track": 2, "laps": DEFAULT_LAP_COUNT, "ghost": true}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "maclaren"
	},
	{
		"id": "s_medium",
		"group": "S",
		"difficulty": RaceConfig.AIPilot.MEDIUM,
		"duels": [
			{"driver": "gabin", "track": 0, "laps": DEFAULT_LAP_COUNT},
			{"driver": "yanis", "track": 4, "laps": DEFAULT_LAP_COUNT},
			{"driver": "lenny", "track": 1, "laps": DEFAULT_LAP_COUNT},
			{"driver": "axel", "track": 2, "laps": DEFAULT_LAP_COUNT}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "porche"
	},
	{
		"id": "s_expert",
		"group": "S",
		"difficulty": RaceConfig.AIPilot.EXPERT,
		"duels": [
			{"driver": "max_verstapenade", "track": 0, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "michael_choumache", "track": 4, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "fernando_au_lonzo", "track": 1, "laps": DEFAULT_LAP_COUNT, "ghost": true},
			{"driver": "lewis_hamiltemps", "track": 2, "laps": DEFAULT_LAP_COUNT, "ghost": true}
		],
		"championship": "pit_stops",
		"championship_laps": [5, 8, 8, 5],
		"reward_car": "f1"
	}
]


static func get_events() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var previous_event_id := ""

	for chapter: Dictionary in CHAPTERS:
		for duel: Dictionary in chapter["duels"]:
			var driver := AIDriverRoster.get_driver(String(duel["driver"]))
			var track := TrackCatalog.get_track(int(duel["track"]))
			var event_id := "%s_%s" % [chapter["id"], duel["driver"]]
			var event := {
				"id": event_id,
				"kind": "duel",
				"group": String(chapter["group"]),
				"difficulty": int(chapter["difficulty"]),
				"driver_id": String(duel["driver"]),
				"track_id": int(duel["track"]),
				"lap_count": int(duel["laps"]),
				"tire_wear": false,
				"title": "%s%s sur %s" % [
					"Battre le fantôme " if bool(duel.get("ghost", false)) else "Battre ",
					String(driver.get("name", duel["driver"])),
					String(track.get("name", "?"))
				],
				"reward_car": String(duel.get("reward_car", "")),
				"reward_track": int(duel.get("reward_track", -1)),
				"previous_event_id": previous_event_id
			}
			events.append(event)
			previous_event_id = event_id

		var championship_id := "%s_championship" % chapter["id"]
		var championship_kind := String(chapter["championship"])
		var championship_event := {
			"id": championship_id,
			"kind": "championship",
			"group": String(chapter["group"]),
			"difficulty": int(chapter["difficulty"]),
			"driver_id": "",
			"track_id": CHAMPIONSHIP_TRACK_ORDER[0],
			"lap_count": 0,
			"tire_wear": championship_kind == "pit_stops",
			"championship_kind": championship_kind,
			"championship_laps": chapter["championship_laps"].duplicate(),
			"title": "Gagner le championnat %s" % (
				"sans arrêt au stand" if championship_kind == "no_stop" else "avec arrêts au stand"
			),
			"reward_car": String(chapter["reward_car"]),
			"reward_track": -1,
			"previous_event_id": previous_event_id
		}
		events.append(championship_event)
		previous_event_id = championship_id

		var elimination_id := "%s_elimination" % chapter["id"]
		events.append({
			"id": elimination_id,
			"kind": "elimination",
			"group": String(chapter["group"]),
			"difficulty": int(chapter["difficulty"]),
			"driver_id": "",
			"track_id": CHAMPIONSHIP_TRACK_ORDER.pick_random(),
			"lap_count": 0,
			"tire_wear": false,
			"title": "Gagner la course à élimination (%d points)" % ELIMINATION_TARGET_SCORE,
			"reward_car": "",
			"reward_track": -1,
			"previous_event_id": previous_event_id
		})
		previous_event_id = elimination_id

	return events


static func get_event(event_id: String) -> Dictionary:
	for event in get_events():
		if String(event["id"]) == event_id:
			return event

	return {}


static func is_event_available(event: Dictionary, career_data: Dictionary) -> bool:
	var event_id := String(event.get("id", ""))
	var event_results: Dictionary = career_data.get("event_results", {})

	if event_results.has(event_id):
		return true

	var previous_id := String(event.get("previous_event_id", ""))

	if previous_id.is_empty():
		return true

	var previous_result: Dictionary = event_results.get(previous_id, {})
	return bool(previous_result.get("won", false))


static func get_progress(career_data: Dictionary) -> int:
	var events := get_events()
	var event_results: Dictionary = career_data.get("event_results", {})
	var wins := 0

	for event in events:
		var result: Dictionary = event_results.get(String(event["id"]), {})

		if bool(result.get("won", false)):
			wins += 1

	return int(round(float(wins) * 100.0 / float(events.size()))) if not events.is_empty() else 0
