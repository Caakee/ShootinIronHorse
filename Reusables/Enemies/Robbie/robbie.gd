extends Enemy

@onready var floor_raycast: RayCast2D = $"Floor Raycast"
@onready var turn_timer: Timer = $"Turn Timer"

# min and max amount of time it can take robbie to turn around
var min_turn_time: float = 1.5
var max_turn_time: float = 6

func _ready() -> void:
	super()
	
	# set stats
	speed = 75
	health = 100
	coins_on_kill = 10
	contact_damage = 15
	
	set_random_turn_time()

func _physics_process(delta: float) -> void:
	# applies gravity if in air
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	# horizontal movement
	velocity.x = direction * speed
	
	# stop upon hitting the end of a platform
	if !floor_raycast.is_colliding() && is_on_floor():
		velocity.x = 0
	
	move_and_slide()

# sets the turn timer to a random amount of time between the min and the max
func set_random_turn_time() -> void:
	var random_turn_time = randf_range(min_turn_time, max_turn_time)
	turn_timer.wait_time = random_turn_time

# when the turn timer runs out, flip robbie's direction and set a new random turn time
func _on_turn_timer_timeout() -> void:
	direction *= -1 # changes movement direction
	floor_raycast.position.x += direction * sprite_2d.texture.get_width() * sprite_2d.scale.x # flips the floor raycast to the other side of the sprite
	
	set_random_turn_time()
