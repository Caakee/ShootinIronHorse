extends Node

# removes a node that plays a sound effect upon despawning without cutting off the sound
func remove_node_with_sfx(node: Node, sfx: AudioStreamPlayer) -> void:
	sfx.play()
	
	# keeps the node around but not interactable so the sfx can finish playing
	node.visible = false
	if "collision_shape_2d" in node:
		node.collision_shape_2d.set_deferred("disabled", true)
	else:
		push_warning("Warning: Variable collision_shape_2d not found.")
	await sfx.finished
	
	node.queue_free() # despawns the node

# creates a bullet
func spawn_bullet(shooter: Node2D, bullet: Dictionary, muzzle: Marker2D, offset: float) -> void:
	# prevents the creation of a bullet if anything is wrong with the bullet dictionary
	if "sprite" not in bullet || "size_multiplier" not in bullet || "speed" not in bullet || "damage" not in bullet || "despawn_time" not in bullet || "group" not in bullet:
		push_error("Error: One or more critical keys were not found in the bullet dictionary.")
		return
	if !bullet["sprite"] is String || !bullet["size_multiplier"] is float || !bullet["speed"] is float || !bullet["damage"] is float || !bullet["despawn_time"] is float || !bullet["group"] is String:
		push_error("Error: One or more critical values were not of the right type in the bullet dictionary. Be extra careful to make sure all numerical values are floats.")
		return
	
	var bullet_instance = Bullet.create(bullet["sprite"], bullet["size_multiplier"], bullet["speed"], bullet["damage"], bullet["despawn_time"], bullet["group"])
	if "current_level" in LevelManager && LevelManager.current_level != null:
		LevelManager.current_level.add_child(bullet_instance)
	else:
		get_tree().current_scene.add_child(bullet_instance)
	
	# bullet spawn position
	if muzzle != null: # at the gun's muzzle
		bullet_instance.global_position = muzzle.global_position
	else: # at the gun's position if the muzzle cannot be found
		bullet_instance.global_position = shooter.global_position
	
	# sets the angle of the bullet
	bullet_instance.rotation_degrees = shooter.rotation_degrees + offset

# easy and clean way to prepare sound effects to be played through code
func ready_sound(stream_player: AudioStreamPlayer, stream: String) -> void:
	stream_player.stream = load(stream)
	add_child(stream_player)
