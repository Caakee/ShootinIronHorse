extends Area2D

# sends the player to the first train
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# changes to the train scene
		get_tree().call_deferred("change_scene_to_file", "res://Levels/General Train/train.tscn")
		LevelManager.ready_train()
		
		# plays the train music
		if "music_player" in GlobalVars && "train_music_stream" in GlobalVars:
			GlobalVars.music_player.stream = load(GlobalVars.train_music_stream)
			GlobalVars.music_player.play()
		else:
			push_error("Error: Variable music_player or train_music_stream not found.")
