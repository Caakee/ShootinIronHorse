extends Label

@export var spawnables: Array[PackedScene] = [null]

func _ready() -> void:
	var random_index = randi_range(0, spawnables.size() - 1) # picks a random spawnable to spawn
	
	if spawnables[random_index] != null: # spawns nothing if the randomly selected spawnable is null
		# spawns the randomly selected spawnable
		var spawnable_instance = spawnables[random_index].instantiate()
		spawnable_instance.global_position = position
		if "current_level" in LevelManager && LevelManager.current_level != null:
			LevelManager.current_level.add_child.call_deferred(spawnable_instance)
		else:
			push_error("Error: Variable current_level not found.")
	
	queue_free() # deletes the spawner
