extends CharacterBody2D

@onready var sprite_2d = $Sprite2D
@onready var jump_buffer_timer: Timer = $"Timers/Jump Buffer Timer" # determines how early the player can hit jump before landing to trigger a jump upon landing
@onready var coyote_timer: Timer = $"Timers/Coyote Timer" # determines how long the player has to jump after walking off a ledge
@onready var scroll_delay: Timer = $"Timers/Scroll Delay" # determines how much time must pass between weapon swaps with the scroll wheel
@onready var i_frames: Timer = $"Timers/I-Frames" # gives the player invulnerability while active
@onready var dash_recharge: Timer = $"Timers/Dash Recharge"
@onready var jump_sfx: AudioStreamPlayer = $"Sounds/Jump SFX"
@onready var dash_sfx: AudioStreamPlayer = $"Sounds/Dash SFX"
@onready var revive_sfx: AudioStreamPlayer = $"Sounds/Revive SFX"
@onready var hit_sfx: AudioStreamPlayer = $"Sounds/Hit SFX"
@onready var hud: CanvasLayer = $HUD
@onready var interact_raycast: RayCast2D = $"Interact Raycast"
@onready var camera_2d: Camera2D = $Camera2D

const DECELERATION_TIME: float = 0.08 # how long it takes to fully decelerate in seconds
const MENU = preload("uid://prp1epvvwe6w")

@export var camera_limit_left: int = -10000000
@export var camera_limit_right: int = 10000000

var stats: Dictionary = { # stats that need to be adjustable by powerups
	"speed": 300.0,
	"jump_velocity": -400.0, # determines jump speed and max jump height
	"max_health": 100.0,
	"medkit_effectiveness": 1.0, # medkit healing multiplier
	"max_dashes": 0,
	"revives": 0
}
var health: float = stats["max_health"]
var jumping := false
var was_on_floor: bool
var inventory: Array[PlayerGun] = [] # stores the guns the player can equip
var equip_index: int = -1 # inventory index of the equipped gun, incremented once upon startup
var equipped_gun: PlayerGun
var knockback := Vector2.ZERO # used to launch the player
var knockback_timer: float = 0 # how long knockback will be active for
var dashes: int = stats["max_dashes"]
var last_interact_raycast_collider

func _ready() -> void:
	# makes it easy for other nodes to reference the player
	if "player" in GlobalVars:
		GlobalVars.player = get_tree().current_scene.get_node("player")
	else:
		push_error("Error: Variable player not found.")
	
	# gives and equips a starting pistol
	add_to_inventory("uid://d0kfy0h53uwsc")
	
	_ready_hud()
	
	# allows for different camera limits per player instance
	camera_2d.limit_left = camera_limit_left
	camera_2d.limit_right = camera_limit_right
	
	# prevents the i-frames visual from lingering upon returning to town
	sprite_2d.material.set_shader_parameter("flash_modifier", 0)
	
	# puts powerups that were removed from the powerup pool back in upon returning to town
	if "removed_powerups" in GlobalVars:
		GlobalVars.removed_powerups = 0
	else:
		push_error("Error: Variable removed_powerups not found.")
	
	# prevents the player from being squashed upon spawning in (can happen in any of the first 3 frames)
	for i in range(3):
		await get_tree().physics_frame
		was_on_floor = true

# sets the starting state of various hud elements
func _ready_hud() -> void:
	if hud.has_method("_on_health_change") && hud.has_method("_on_max_health_change"):
		hud._on_health_change()
		hud._on_max_health_change()
	else: # skips updating the health bar if either relevant method cannot be found
		push_error("Error: Method _on_health_change or _on_max_health_change not found.")
	
	# skips enabling the hud's dash info if the dashes variable cannot be found
	if "dashes" not in hud:
		push_error("Error: Variable dashes not found.")
		return
	
	if stats["max_dashes"] > 0:
		hud.dashes.visible = true
	
	# skips updating the dash count hud if the _on_dash_count_change method cannot be found
	if !hud.has_method("_on_dash_count_change"):
		push_error("Error: Method _on_dash_count_change not found.")
		return
	
	hud._on_dash_count_change()

func _physics_process(delta: float) -> void:
	if not is_on_floor(): # in air
		velocity += get_gravity() * delta # adds gravity
	else: # on the floor
		if !was_on_floor: # if the player just landed
			# squash the sprite
			sprite_2d.scale = Vector2(1.3, 0.8)
			jumping = false
		
			 # if the jump buffer window is open, jump
			if !jump_buffer_timer.is_stopped():
				jump()
	
	if knockback_timer > 0: # if knockback is active
		apply_knockback(delta)
	else:
		movement_handler(delta)
	jump_handler()
	coyote_time()
	dash_handler()

func _process(delta: float) -> void:
	# visuals
	reset_scale(delta)
	
	# guns
	reload_handler()
	shoot_handler()
	swap_gun_handler()
	
	# misc interactions
	interact()
	pause_handler()
	
	# dev
	#dev_stuff()

# handles standard directional movement
func movement_handler(delta: float) -> void:
	var direction := Input.get_axis("left", "right") # returns a float that indicates the direction(s) the player is holding
	# moving
	if direction && abs(velocity.x) <= stats["speed"]:
		velocity.x = direction * stats["speed"]
	# deceleration
	else:
		velocity.x = move_toward(velocity.x, 0, stats["speed"] * delta / DECELERATION_TIME)

# handles whether the player should be jumping
func jump_handler() -> void:
	# player hits jump
	if Input.is_action_just_pressed("jump"):
		# jump if on ground or coyote time is active
		if is_on_floor() || (!coyote_timer.is_stopped() and jumping == false):
			jump()
		# start the jump buffer window if in air
		else:
			jump_buffer_timer.start()
	
	# player lets go of jump during a jump, ending the jump early (variable jump height)
	if Input.is_action_just_released("jump") && velocity.y < 0 && jumping == true:
		velocity.y = stats["jump_velocity"] / 4 # retains some velocity to give some leniency and not instantly start falling
		jump_sfx.stop()

# the actual act of jumping
func jump() -> void:
	velocity.y = stats["jump_velocity"] # triggers the jump
	sprite_2d.scale = Vector2(0.8, 1.3) # stretches sprite
	jump_sfx.play()
	jumping = true

# handles and grants coyote time (allows jumping midair for a period after walking off a ledge)
func coyote_time() -> void:
	was_on_floor = is_on_floor() # determines the ground state of the player from the prior frame

	move_and_slide() # updates is_on_floor() and applies player velocity
	
	# starts the coyote time window if the player just left the ground
	if was_on_floor && !is_on_floor():
		coyote_timer.start()

# resets the sprite scale of the player sprite so any squishing/squashing isn't permanent
func reset_scale(delta) -> void:
	if sprite_2d.scale != Vector2(1, 1): # if the player has seen any squishing/squashing
		sprite_2d.scale.x = move_toward(sprite_2d.scale.x, 1, delta)
		sprite_2d.scale.y = move_toward(sprite_2d.scale.y, 1, delta)

# handles inputs related to reloading
func reload_handler() -> void:
	if equipped_gun.has_method("reload"):
		# standard reload
		if Input.is_action_just_pressed("reload"):
			equipped_gun.reload()
		
		# QUALITY OF LIFE: start reloading by pressing shoot when the mag is empty
		if Input.is_action_just_pressed("shoot"):
			# prevents reloading by pressing shoot when the mag is empty if current_mag cannot be found
			if "current_mag" not in equipped_gun:
				push_error("Error: Variable current_mag not found.")
				return
			
			if equipped_gun.current_mag == 0:
				equipped_gun.reload()

# handles inputs related to shooting
func shoot_handler() -> void:
	if equipped_gun.has_method("shoot"):
		if "full_auto" in equipped_gun: # standard functionality
			# single fire shooting
			if equipped_gun.full_auto == false:
				if Input.is_action_just_pressed("shoot"):
					equipped_gun.shoot()
			# full auto shooting
			else:
				if Input.is_action_pressed("shoot"):
					equipped_gun.shoot()
		else: # backup shooting functionality if the full_auto variable cannot be found
			if Input.is_action_just_pressed("shoot"):
				equipped_gun.shoot()
				
				push_error("Error: Variable full_auto not found.")

# handles inputs related to swapping guns
func swap_gun_handler() -> void:
	# gun swapping
	if scroll_delay.is_stopped(): # if enough time has passed since the last swap
		 # equips the next gun
		if Input.is_action_just_pressed("next_gun"):
			swap_gun(equip_index + 1)
			scroll_delay.start()
		# equips the previous gun
		elif Input.is_action_just_pressed("prev_gun"):
			swap_gun(equip_index - 1)
			scroll_delay.start()

# adds a gun to the player's inventory and automatically equips it
func add_to_inventory(gun_uid) -> void:
	var gun = load(gun_uid).instantiate() # creates the gun
	inventory.append(gun) # adds it to the inventory
	add_child(gun) # makes it usable
	
	# equips the new gun
	equip_index = inventory.size() - 1
	swap_gun(equip_index)
	
	# skips connecting signals related to guns updating the hud if the connect_gun_signals method cannot be found
	if !hud.has_method("connect_gun_signals"):
		push_error("Error: Method connect_gun_signals not found.")
		return
	
	hud.connect_gun_signals() # ensures the new gun can affect the HUD

# swaps the player's equipped gun to a different one
func swap_gun(new_equip_index) -> void:
	var multiple_guns: bool = inventory.size() > 1
	
	if multiple_guns: # makes sure the player has another gun to swap to
		# cancels any ongoing reloads
		if equipped_gun.has_method("cancel_reload"):
			equipped_gun.cancel_reload()
		
		# stops any potentially ongoing sounds from the gun, thus preventing them from continuing when the gun is swapped back to
		if "shoot_sfx" in equipped_gun && "reload_end_sfx" in equipped_gun:
			equipped_gun.shoot_sfx.stop()
			equipped_gun.reload_end_sfx.stop()
		else:
			push_error("Error: shoot_sfx or reload_sfx not found.")
		
		# disables the current gun
		equipped_gun.process_mode = Node.PROCESS_MODE_DISABLED
		equipped_gun.visible = false
	
	# selects the new gun
	equip_index = new_equip_index
	equip_index = wrap(equip_index, 0, inventory.size()) # allows for weapon wrapping upon scrolling and prevents out of bounds index values
	
	# enables the new gun
	equipped_gun = inventory[equip_index]
	equipped_gun.process_mode = Node.PROCESS_MODE_INHERIT
	equipped_gun.visible = true
	
	# skips updating the hud with the new gun's info if the _on_gun_swap method cannot be found
	if !hud.has_method("_on_gun_swap"):
		push_error("Error: Method _on_gun_swap not found.")
		return
	
	if multiple_guns: # prevents reloading HUD element from disappearing when trying to swap guns while reloading w/ just one gun
		hud._on_gun_swap() # updates the HUD to display the new gun's info

# set the player's knockback
func set_knockback(direction: Vector2, force: float, duration: float) -> void:
	# prevents getting an awkwardly low amount of vertical knockback that would trigger the landing animation despite it looking like the player never left the ground
	if direction.y < 0 && direction.y > -0.1:
		direction.y = -0.1
	
	# triggers the knockback
	knockback = direction * force
	knockback_timer = duration

# apply any active knockback
func apply_knockback(delta: float) -> void:
	velocity = knockback
	
	knockback_timer -= delta # ticks down the timer
	
	# ends the knockback when the timer finishes
	if knockback_timer <= 0:
		knockback = Vector2.ZERO

# handles dash input
func dash_handler() -> void:
	if Input.is_action_just_pressed("dash"):
		dash()
	
	# starts charging a dash if the player can still hold more and isn't already charging one
	if dashes != stats["max_dashes"]:
		if dash_recharge.is_stopped():
			dash_recharge.start()
		
		# displays the charge progress on the hud
		if hud.has_method("update_dash_recharge_bar"):
			hud.update_dash_recharge_bar()

# the actual act of dashing
func dash() -> void:
	if dashes > 0:
		var direction := Vector2.ZERO
	
		# calculates the direction of the dash based on which way the player's facing
		if sprite_2d.flip_h: # left
			direction.x = -1
		else: # right
			direction.x = 1
		
		set_knockback(direction, 750, 0.1) # uses knockback to create a dash effect
		dash_sfx.play()
		dashes -= 1
		
		hud._on_dash_count_change()

# recharges a dash after enough time has passed
func _on_dash_recharge_timeout() -> void:
	dashes += 1
	
	hud._on_dash_count_change()

# increases the player's health
func heal(healing_amount: float) -> void:
	health += healing_amount
	health = min(health, stats["max_health"]) # prevents health from going over max_health
	
	# skips updating the hud's health info if the _on_health_change method cannot be found
	if !hud.has_method("_on_health_change"):
		push_error("Error: Method _on_health_change not found.")
		return
	
	hud._on_health_change()

# decreases the player's health and grants an invulnerability window
func take_damage(damage: float) -> void:
	if i_frames.is_stopped():
		health -= damage
		hit_sfx.play() # doesn't play if the damage is enough to kill the player
		
		i_frames.start()
		sprite_2d.material.set_shader_parameter("flash_modifier", 0.4) # makes the player partly white to give a visual indicator of i-frames
		
		# skips updating the hud's health info if the _on_health_change method cannot be found
		if !hud.has_method("_on_health_change"):
			push_error("Error: Method _on_health_change not found.")
			return
		
		if health <= 0:
			health = 0
			death_handler()
		
		hud._on_health_change()

# handles what happens when the player's health hits 0
func death_handler() -> void:
	# revive the player with 25% max health if they have a revive
	if stats["revives"] > 0:
		heal(stats["max_health"] / 4)
		stats["revives"] -= 1
		revive_sfx.play()
	# if no revive remains, kill the player
	else:
		# displays a game over screen
		var menu_instance = MENU.instantiate()
		if "label_text" in menu_instance && "town_button_text" in menu_instance:
			menu_instance.label_text = "GAME OVER!"
			menu_instance.town_button_text = "Return to Town"
		else:
			push_error("Error: Variable label_text or town_button_text not found.")
		menu_instance.global_position = camera_2d.get_screen_center_position()
		get_tree().current_scene.add_child(menu_instance)
		
		_on_i_frames_timeout() # prevents the i frames visual from remaining upon respawn
		
		# disables the player
		process_mode = Node.PROCESS_MODE_DISABLED
		visible = false

# allows the player to interact with objects in range that have an interact method and a bool interactable variable
func interact() -> void:
	var collider = interact_raycast.get_collider()
	
	if collider != null: # interact raycast hitting something
		if collider.has_method("interact") && "interactable" in collider: # collider was ever interactable
			# displays the collider's menu if it has one to display
			if collider.has_method("enable_menu"):
				collider.enable_menu()
			
			if collider.interactable == true: # collider is interactable
				if hud.has_method("set_interact_prompt_visibility"):
					hud.set_interact_prompt_visibility(true)
				
				 # calls upon the object's interact functionality
				if Input.is_action_just_pressed("interact"):
					collider.interact()
			else: # collider is not interactable
				if hud.has_method("set_interact_prompt_visibility"):
					hud.set_interact_prompt_visibility(false)
	else: # interact raycast hitting nothing
		if hud.has_method("set_interact_prompt_visibility"):
			hud.set_interact_prompt_visibility(false)
		
		# disables the collider's menu if one was active
		if last_interact_raycast_collider != null && last_interact_raycast_collider.has_method("disable_menu"):
			last_interact_raycast_collider.disable_menu()
	
	last_interact_raycast_collider = collider

# makes the player's sprite and interact raycast flip to an intended horizontal direction
func flip(facing_left: bool) -> void:
	sprite_2d.flip_h = facing_left
	
	if facing_left:
		interact_raycast.scale.x = -abs(interact_raycast.scale.x)
	else:
		interact_raycast.scale.x = abs(interact_raycast.scale.x)

# removes the i-frame visual indicator
func _on_i_frames_timeout() -> void:
	sprite_2d.material.set_shader_parameter("flash_modifier", 0)

# handles pause input
func pause_handler() -> void:
	if Input.is_action_just_released("pause"):
		pause()

# pauses the game and displays the pause menu
func pause() -> void:
	get_tree().paused = true
	var menu_instance = MENU.instantiate()
	if "label_text" in menu_instance && "town_button_text" in menu_instance:
		menu_instance.label_text = "PAUSED\n(esc to unpause)"
		menu_instance.town_button_text = "Return to Town"
	else:
		push_error("Error: Variable label_text or town_button_text not found.")
	menu_instance.global_position = camera_2d.get_screen_center_position()
	get_tree().current_scene.add_child(menu_instance)

# dev function for testing (changes frequently)
func dev_stuff() -> void:
	if Input.is_action_just_pressed("ui_focus_next"): # tab to skip to next level
		 # this causes some unexpected behavior that is not caused by doors
		if LevelManager.has_method("next_level"):
			position = Vector2(16, -16)
			LevelManager.next_level()
		else:
			push_error("Error: Method next_level not found.")
