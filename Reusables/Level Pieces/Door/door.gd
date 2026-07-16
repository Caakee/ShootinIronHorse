extends StaticBody2D

var player_collision_shape_2d: CollisionShape2D

func _ready() -> void:
	if "player" in GlobalVars && GlobalVars.player != null:
		player_collision_shape_2d = GlobalVars.player.get_node("CollisionShape2D")
	else:
		push_error("Error: Variable player not found.")

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		 # prevents colliding with objects in the room being exited located at the spawn position
		if player_collision_shape_2d != null:
			player_collision_shape_2d.set_deferred("disabled", true)
		else:
			push_error("Error: Variable player_collision_shape_2d not found.")
		
		# moves the player to the standard spawn position
		if "player" in GlobalVars && GlobalVars.player != null:
			GlobalVars.player.position = Vector2(16, -16)
		else:
			push_error("Error: Variable player not found.")

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		# sends the player to the next level once we know they have definitely had their position moved
		if LevelManager.has_method("next_level"):
			LevelManager.next_level()
		else:
			push_error("Error: Method next_level not found.")
		
		# reenables player collision
		if player_collision_shape_2d != null:
			player_collision_shape_2d.set_deferred("disabled", false)
		else:
			push_error("Error: Variable player_collision_shape_2d not found.")
		
		if "player" not in GlobalVars || GlobalVars.player == null :
			push_error("Error: Variable player not found.")
			return
		if !GlobalVars.player.has_method("move_and_slide"):
			push_error("Error: Method move_and_slide not found.")
			return
		
		# updates is_on_floor to prevent the player from being squashed upon screen transition without ever jumping
		GlobalVars.player.call_deferred("move_and_slide")
