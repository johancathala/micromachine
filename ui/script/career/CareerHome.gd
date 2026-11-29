extends Control

const CAREER_CATALOG = preload("res://ui/script/career/CareerCatalog.gd")

@onready var careers_list: VBoxContainer = $Margin/VBox/CareersScroll/Careers
@onready var new_career_button: Button = $Margin/VBox/HBox/NewCareerButton
@onready var back_button: Button = $Margin/VBox/HBox/BackButton
@onready var focus_manager: MenuFocusManager = $MenuFocusManager


func _ready() -> void:
	AudioManager.bind_sound_btt()
	new_career_button.pressed.connect(func(): NavigationManager.go("CareerCreate"))
	back_button.pressed.connect(func(): NavigationManager.go("MainMenu"))

	var focus_controls: Array[Control] = []

	for career in SaveManager.get_careers():
		var career_id := String(career["id"])
		var button := Button.new()
		button.text = "%s — %d%%" % [
			String(career["name"]),
			CAREER_CATALOG.get_progress(career)
		]
		button.custom_minimum_size.y = 76
		button.pressed.connect(_open_career.bind(career_id))
		careers_list.add_child(button)
		focus_controls.append(button)

	focus_controls.append(new_career_button)
	focus_controls.append(back_button)
	focus_manager.set_vertical_navigation(focus_controls)


func _open_career(career_id: String) -> void:
	if SaveManager.get_career(career_id).is_empty():
		push_error("CareerHome : carrière introuvable.")
		return

	GameManager.active_career_id = career_id
	NavigationManager.go("CareerEvents")
