extends Control

@onready var label: Label = $VBoxContainer/Control/Label
@export_multiline var label_text: String
@onready var town_button: Button = $"VBoxContainer/Town Button"
@export_multiline var town_button_text: String

func _ready() -> void:
	label.text = label_text
	
	if get_tree().current_scene.scene_file_path != "res://Levels/Town/town.tscn":
		town_button.text = town_button_text
	else:
		town_button.queue_free() # removes the redundant return to town button if the player is already there

func _process(_delta: float) -> void:
	if Input.is_action_just_released("pause") && get_tree().paused:
		unpause()

# brings the player to the start of the town
func _on_town_button_pressed() -> void:
	# deletes the train if there was one
	for child in LevelManager.get_children():
		child.queue_free()
	
	# unpauses the game if it was paused
	if get_tree().paused:
		get_tree().paused = false
	
	# changes to the town scene
	get_tree().change_scene_to_file("res://Levels/Town/town.tscn")
	
	# plays the town music
	if "music_player" in GlobalVars && "town_music_stream" in GlobalVars:
		if GlobalVars.music_player.stream != load(GlobalVars.town_music_stream): # prevents the music looping upon loading the town from the main menu
			GlobalVars.music_player.stream = load(GlobalVars.town_music_stream)
			GlobalVars.music_player.play()
	else:
		push_error("Error: Variable music_player or town_music_stream not found.")

# closes the game
func _on_quit_button_pressed() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST) # ensures the game saves
	get_tree().quit()

# unpauses the game
func unpause() -> void:
	get_tree().paused = false
	
	# removes the pause menu
	var menu = get_tree().current_scene.get_node("menu")
	if menu:
		menu.queue_free()
	else:
		push_error("Error: Variable menu not found.")
