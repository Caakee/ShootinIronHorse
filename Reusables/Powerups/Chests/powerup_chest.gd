extends StaticBody2D

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var failure_sfx: AudioStreamPlayer = $"Failure SFX"

var interactable = true # ensures the chest can only be opened once

# opens the chest
func interact() -> void:
	# changes the sprite of the chest to be opened and adjusts the collision shape accordingly
	sprite_2d.texture = load("uid://dqro02vs8sdto")
	collision_shape_2d.shape.size = sprite_2d.texture.get_size()
	
	interactable = false
	
	# skips spawning a powerup if any of these conditions are true
	if "powerup_pool" not in GlobalVars || "removed_powerups" not in GlobalVars: # powerup_pool or removed_powerups variable cannot be found
		push_error("Error: Variable powerup_pool or removed_powerups not found.")
		return
	
	var lootpool_size = GlobalVars.powerup_pool.size() - GlobalVars.removed_powerups # how many powerups are in the lootpool
	var powerup_instance
	
	# skips spawning a powerup if no powerups are in the loot pool
	if !lootpool_size > 0:
		failure_sfx.play()
		return
	
	# selects a random powerup from the lootpool
	var random_powerup_index = randi_range(0, lootpool_size - 1)
	var random_powerup = GlobalVars.powerup_pool[random_powerup_index]
	
	# spawns the randomly selected powerup and removes it from the loot pool if it is a one-time powerup
	if random_powerup[0] == "GunPowerup":
		powerup_instance = GunPowerup.create_gp(random_powerup[1], random_powerup[2])
		
		remove_from_pool(random_powerup_index)
	elif random_powerup[0] == "StatPowerup":
		powerup_instance = StatPowerup.create_sp(random_powerup[1], random_powerup[2], random_powerup[3])
		
		if random_powerup[2] == "revives":
			remove_from_pool(random_powerup_index)
	else: # prevents the program from crashing if the Powerup type of the selected powerup is improperly set
		print("Powerup type " + random_powerup[0] + " not found.")
		return
	
	# adds the powerup to the scene with the proper positioning
	powerup_instance.global_position = position + Vector2(0, -20)
	if "current_level" in LevelManager && LevelManager.current_level != null:
		LevelManager.current_level.add_child(powerup_instance)
	else:
		push_error("Error: Variable current_level not found.")

# removes a powerup from the loot pool
func remove_from_pool(powerup_index) -> void:
	GlobalVars.powerup_pool.push_back(GlobalVars.powerup_pool.pop_at(powerup_index)) # moves the powerup to the back of the loot pool array
	GlobalVars.removed_powerups += 1 # shortens the effective size of the loot pool array
