extends Node

const STANDARD_MAX: int = 2
const BONUS_MAX: int = 1

# levels that could be put into level_set (first level always appears first, last level always appears last, others appear at random)
var level_pool_1: Array[PackedScene] = [
	preload("uid://d3epvhhwueis2"),
	preload("uid://b5cf7hu82pxsi"),
	preload("uid://b81sjs02815wu"),
	preload("uid://bg1moks7cswgu"),
	preload("uid://bastmqgh8pis8"),
	preload("uid://d1mqa16q3vl4k"),
	preload("uid://bsb4odij1q215"),
	preload("uid://fex5t87pj3kq"),
	preload("uid://b8kb6kxxvgaoq"),
	preload("uid://b6hvobernlj21"),
	preload("uid://r7ftkahsv34a"),
	preload("uid://krlq13e0gg34"),
	preload("uid://bd3l7epv64ccp"),
	preload("uid://oac3ws3s52pp"),
	preload("uid://4k3r7he1cup3"),
]
var level_set: Array[PackedScene] # randomized level set that the player will go through
var current_level: Node2D
var current_level_index: int = -1 # starts at -1 because it is incremented when first level is loaded
# for train car visuals outside of the playable space
var back_car_1: Sprite2D
var back_car_2: Sprite2D
var front_car_1: Sprite2D
var front_car_2: Sprite2D
var front_car_3: Sprite2D

# creates a level set and loads the first level
func ready_train() -> void:
	 # gives time for the scene to load to prevent crashing when grabbing node references
	for i in range(2):
		await get_tree().process_frame
	
	generate_level_set(LevelManager.level_pool_1, 10, 12)
	next_level()

# transitions to a specific new level
# note: risky to use on its own because it does not update current_level_index since the new level does not even necessarily need to be from level_set
func change_level(level: PackedScene) -> void:
	# deletes the current level if one exists
	if current_level:
		current_level.queue_free()
	# if its the first level, grab references to all train cars outside of the playable space so their appearances can be modified
	else:
		back_car_1 = get_tree().current_scene.get_node("Background Train Cars/RedTrainCab")
		back_car_2 = get_tree().current_scene.get_node("Background Train Cars/RedTrainCab2")
		front_car_1 = get_tree().current_scene.get_node("Background Train Cars/RedTrainCab3")
		front_car_2 = get_tree().current_scene.get_node("Background Train Cars/RedTrainCab4")
		front_car_3 = get_tree().current_scene.get_node("Background Train Cars/RedTrainCar")
		
		# front_car_1 and front_car_2 are not visible by default so that even if an error occurs, they won't be blocking anything on screen
		train_car_visibility(front_car_1, true)
		train_car_visibility(front_car_2, true)
	
	# spawn in the new level and make it the current level
	var new_level = level.instantiate()
	current_level = new_level
	add_child.call_deferred(new_level)
	
	# opens the exit door immediately if the level has no enemies
	await get_tree().process_frame # gives enemies time to spawn
	open_door()

# transitions to the next level in the level list
func next_level() -> void:
	current_level_index += 1
	
	# TEMPORARILY LOOPS THE LEVELS AT THE END WHILE A WAY TO WIN THE GAME DOES NOT EXIST. TRAIN VISUALS BREAK WHEN THIS HAPPENS. 
	if !current_level_index < level_set.size():
		current_level_index = 0
	
	if level_set.size() > 0:
		change_level(level_set[current_level_index])
	
	# changes the visibility and positioning of train cars outside of the playable space
	if current_level_index < (level_set.size() - 2):
		if !front_car_1:
			push_error("Error: Variable front_car_1 not found.")
			return
			
		front_car_1.position.x = find_first_front_car_x_pos(front_car_1)
		
		if current_level_index == 1:
			train_car_visibility(back_car_1, true)
		elif current_level_index == 2:
			train_car_visibility(back_car_2, true)
		elif current_level_index == (level_set.size() - 3):
			if !front_car_3:
				push_error("Error: Variable front_car_3 not found.")
				return
			
			front_car_3.position.x = front_car_1.position.x + (front_car_1.texture.get_width() + 2) * front_car_1.scale.x # at the end of train_car_1
			
			train_car_visibility(front_car_2, false)
			train_car_visibility(front_car_3, true)
	elif current_level_index == (level_set.size() - 2):
		train_car_visibility(front_car_1, false)
		
		if front_car_3:
			front_car_3.position.x = find_first_front_car_x_pos(front_car_3)
		else:
			push_error("Error: Variable front_car_3 not found.")
	elif current_level_index == (level_set.size() - 1):
		train_car_visibility(front_car_3, false)
	
	if current_level_index < (level_set.size() - 3):
		if front_car_2:
			front_car_2.position.x = front_car_1.position.x + front_car_1.texture.get_width() * front_car_1.scale.x # at the end of train_car_1
		else:
			push_error("Error: Variable front_car_2 not found.")
	
# creates a level set that is entirely randomized other than the first and last levels
# note: min_levels, max levels, and the resulting num_of_levels do not count the first and last levels
func generate_level_set(level_pool: Array[PackedScene], min_levels: int, max_levels: int) -> void:
	# resets the level list if one already exists
	if level_set != []:
		level_set = []
		current_level_index = -1 # also resets the tracked position of the current level to put the player at the beginning of the list
	
	var num_of_levels = randi_range(min_levels, max_levels)
	var index_range := range(1, level_pool.size() - 1) # array of all available level indices that are available to be randomly selected while forming the level set
	var temp_removed: int = -1 # level index of a temporarily removed level (w/ -1 meaning no level has been temp removed)
	var temp_removed_index: int # yep its the index of the index. yes this is needed. 
	var levels_removed: int = 0
	
	level_set.append(level_pool[0]) # first level is not randomized
	
	# creates a pseudo-random set of levels that is num_of_levels long
	for i in range(num_of_levels):
		# if no levels are available to be added to the level set, end the loop early
		if index_range.size() == 0:
			break
		
		# picks a random level and adds it to the level set
		var random_level_index = index_range.pick_random()
		var selected_level = level_pool[random_level_index]
		level_set.append(selected_level)
		
		# if any level was temporarily removed from index_range, add it back
		if temp_removed != -1:
			index_range.insert(temp_removed_index, temp_removed)
			temp_removed = -1
		
		var selected_level_groups = selected_level.get_state().get_node_groups(0)
		# if the selected level has appeared the same number of times as its type's maximum, prevent it from being selected again
		if ("standard_level" in selected_level_groups && level_set.count(selected_level) == STANDARD_MAX) || ("bonus_level" in selected_level_groups && level_set.count(selected_level) == BONUS_MAX):
			index_range.erase(random_level_index)
			levels_removed += 1
		# temporarily removes the selected level index from index_range to prevent the same level from showing up twice in a row (excluding when no other level is available)
		elif index_range.size() > 1:
			temp_removed_index = max(random_level_index - 1 - levels_removed, 0)
			temp_removed = index_range.pop_at(temp_removed_index)
	
	level_set.append(level_pool[level_pool.size() - 1]) # last level is not randomized

# opens the exit door that transitions the player to the next level if no enemies are present
func open_door() -> void:
	if get_tree().get_nodes_in_group("enemies").size() == 0:
		var door: StaticBody2D = current_level.get_node("door")
		if door:
			var door_sprite_2d: Sprite2D = door.get_node("Sprite2D")
			var door_collision_shape_2d: CollisionShape2D = door.get_node("CollisionShape2D")
			
			# updates the sprite and removes the exit door's collision so the player can reach its hitbox
			if door_sprite_2d && door_collision_shape_2d:
				door_sprite_2d.texture = preload("uid://bfytub413a3uo")
				door_collision_shape_2d.queue_free()

# determines the x position that the first front train car should be moved to based off of the rightmost tile of the current level
func find_first_front_car_x_pos(train_car: Sprite2D) -> float:      
	var tile_map_layer = current_level.get_node("TileMaps/TileMapLayer")
	if tile_map_layer && train_car:
		var rightmost_tile_x_pos: int = tile_map_layer.get_used_rect().size.x * tile_map_layer.rendering_quadrant_size
		var first_front_car_x_pos: float = rightmost_tile_x_pos + train_car.texture.get_width() * train_car.scale.x / 2
		
		return first_front_car_x_pos
	else:
		push_error("Error: Variable tile_map_layer or Sprite2D node referenced by train_car not found.")
		return INF # used to move the train car far out of the playable space

# sets the visibility of a train car outside of the playable space
func train_car_visibility(train_car: Sprite2D, is_visible: bool) -> void:
	if train_car:
		train_car.visible = is_visible
	else:
		push_error("Error: Sprite2D node referenced by train_car not found.")
