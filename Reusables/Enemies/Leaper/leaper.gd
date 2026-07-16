extends Enemy

@onready var floor_raycast: RayCast2D = $"Floor Raycast"
@onready var vision_raycast: RayCast2D = $"Vision Raycast"
@onready var leap_timer: Timer = $"Leap Timer"

const LEAP_Y_VELOCITY: float = -175
const LEAP_SPEED: float = 500

var default_speed: float
var default_contact_damage: float
var was_on_floor: bool

func _ready() -> void:
	super()
	
	default_speed = speed
	default_contact_damage = contact_damage

func _physics_process(delta) -> void:
	# applies gravity if in air
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# resets speed and damage upon landing from a leap attack
		if !was_on_floor:
			speed = default_speed
			contact_damage = default_contact_damage
	
	# determines if a leap should be initiated
	if velocity.y == 0 && vision_raycast.is_colliding(): # if the leaper is on the ground and sees something
		var collider = vision_raycast.get_collider()
		
		# if what the leaper sees is the player, pause movement and prepare a leap
		if collider != null && collider.is_in_group("player") && leap_timer.is_stopped():
			leap_timer.start()
			speed = 0
	
	# turn around upon hitting a wall or the end of a platform
	if is_on_wall() || (!floor_raycast.is_colliding() && is_on_floor()):
		direction *= -1 # flips the leaper's direction
		scale.x *= -1 # flips all of the leaper's components
	
	# horizontal movement
	velocity.x = direction * speed
	
	was_on_floor = is_on_floor() # determines the ground state from the prior frame
	
	move_and_slide() # updates is_on_floor() and applies velocity

# causes the leaper to leap in direction its facing, dealing double damage while in air
func _on_leap_timer_timeout() -> void:
	velocity.y = LEAP_Y_VELOCITY
	speed = LEAP_SPEED
	contact_damage *= 2
