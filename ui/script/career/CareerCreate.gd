extends Control

@onready var name_edit: LineEdit = $Center/VBox/NameEdit
@onready var error_label: Label = $Center/VBox/ErrorLabel
@onready var back_button: Button = $Center/VBox/Buttons/BackButton
@onready var create_button: Button = $Center/VBox/Buttons/CreateButton


func _ready() -> void:
	AudioManager.bind_sound_btt()
	back_button.pressed.connect(func(): NavigationManager.go("CareerHome"))
	create_button.pressed.connect(_create_career)
	name_edit.text_submitted.connect(func(_text): _create_career())


func _create_career() -> void:
	var career_id: String = SaveManager.create_career(name_edit.text)

	if career_id.is_empty():
		error_label.text = "Saisissez un nom pour continuer."
		name_edit.grab_focus()
		return

	GameManager.active_career_id = career_id
	NavigationManager.go("CareerEvents")
