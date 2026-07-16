extends Enemy

var offset: float = 50 # number of pixels that the drone's movement target (the player's position) will be offset by

var acceleration := 0.0
var target_acceleration := 1.0

func _ready() -> void:
	super()
	
	# set stats
	speed = 1
	health = 125
	coins_on_kill = 15
	contact_damage = 15
	if "player" in GlobalVars && GlobalVars.player != null:
		determine_direction()
	else:
		push_error("Error: Variable player not found.")

func _physics_process(delta: float) -> void:
	if "player" in GlobalVars && GlobalVars.player != null:
		# determines the direction of the movement offset if the player is further from the drone than the offset
		if abs(position.x - GlobalVars.player.position.x) > offset:
			determine_direction()
		
		# movement
		var next_x_position = lerp(position.x, GlobalVars.player.position.x + offset * direction, speed * delta)
		velocity.x = (next_x_position - global_position.x) / delta # calculates and sets the velocity needed to move to next_x_position in 1 frame
		
		move_and_slide()

# makes the drone's offset direction match the relative direction to the player
func determine_direction() -> void:
	if position.x - GlobalVars.player.position.x > 0: # player to the left
		direction = -1
	else: # player to the right
		direction = 1
