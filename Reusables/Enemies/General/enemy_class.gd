class_name Enemy extends CharacterBody2D

# IMPORTANT: needs to be manually created for each enemy
@export var sprite_2d: Sprite2D
@export var hitbox: Area2D

const MEDKIT = preload("uid://b0dkntb1ya0rj")
const AMMO_BOX = preload("uid://dyshqhqal5dk2")
const FLASH = preload("uid://cnx4sgce6o2jr")

var speed: float
var health: float
var coins_on_kill: int
var contact_damage: float
var flash_time: float
var flash_timer: Timer
var direction: float # horizontal direction

# constructor (default values are that of the leaper)
func _init() -> void:
	speed = 100
	health = 75
	coins_on_kill = 5
	contact_damage = 10
	flash_time = 0.075
	direction = 1 # starts by going right

func _ready() -> void:
	add_to_group("enemies")
	
	# collision shape setup
	collision_layer = 0
	set_collision_layer_value(2, true)
	collision_mask = 0
	set_collision_mask_value(1, true)
	set_collision_mask_value(3, true)
	set_collision_mask_value(4, true)
	
	# hitbox setup
	if hitbox != null:
		hitbox.collision_mask = 0
		hitbox.set_collision_mask_value(2, true)
		hitbox.body_entered.connect(_on_hitbox_body_entered)
	else:
		push_error("Error: Variable hitbox not found.")
	
	# hit flash shader
	if sprite_2d != null:
		var shader_material = ShaderMaterial.new()
		shader_material.shader = FLASH
		sprite_2d.material = shader_material
		ready_flash_timer()
	else:
		push_error("Error: Variable sprite_2d not found.")

# decreases the enemy's health
func take_damage(damage: float) -> void:
	health -= damage
	flash() # damage indicator
	
	if health <= 0:
		death()

# what happens when the enemy dies
func death() -> void:
	# gives the player coins and updates the hud accordingly
	give_coins(coins_on_kill)
	if "coin_count_change" in GlobalVars:
		GlobalVars.coin_count_change.emit()
	else:
		push_error("Error: Signal coin_count_change not found.")
	
	random_item()
	
	# opens the exit door if the enemy was the last in the level
	remove_from_group("enemies") # allows us to get an accurate count of how many enemies are left before the enemy is actually deleted
	if LevelManager.has_method("open_door"):
		LevelManager.open_door()
	else:
		push_error("Error: Method open_door not found.")
	
	queue_free() # despawns the enemy

# gives the player coins
func give_coins(amount: int) -> void:
	if "coins" in GlobalVars:
		GlobalVars.coins += amount
	else:
		push_error("Error: Variable coins not found.")

# triggers a random chance of spawning an item
func random_item() -> void:
	var drop_rng = randf() # decides if an item should be dropped
	
	if drop_rng < 0.05: # medkit
		create_item(MEDKIT)
	elif drop_rng < 0.1: # ammo box
		create_item(AMMO_BOX)

# instantiates an item at the enemy's position
func create_item(ITEM: PackedScene) -> void:
	var item_instance = ITEM.instantiate()
	item_instance.global_position = global_position
	if "current_level" in LevelManager && LevelManager.current_level != null:
		LevelManager.current_level.call_deferred("add_child", item_instance)
	else:
		push_error("Error: Variable current_level not found.")

# creates the timer that removes the flash effect that's triggered upon taking damage
func ready_flash_timer() -> void:
	flash_timer = Timer.new()
	flash_timer.wait_time = flash_time
	flash_timer.one_shot = false # doesn't loop
	flash_timer.timeout.connect(_on_flash_timer_timeout)
	add_child(flash_timer)

# makes the enemy's sprite flash white
func flash() -> void:
	if sprite_2d != null:
		sprite_2d.material.set_shader_parameter("flash_modifier", 0.7)
		flash_timer.start()

# makes the enemy's sprite flip horizontally
func flip(facing_left: bool) -> void:
	sprite_2d.flip_h = facing_left

# removes the flash effect from the sprite
func _on_flash_timer_timeout() -> void:
	sprite_2d.material.set_shader_parameter("flash_modifier", 0)

# damages the player upon making contact with them
func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# skips damaging the player if the take_damage function cannot be found
		if !body.has_method("take_damage"):
			push_error("Error: Method take_damage not found.")
			return
		
		body.take_damage(contact_damage)
