extends Enemy

@onready var attack_timer: Timer = $"Attack Timer"
@onready var shockwave_hitbox: CollisionShape2D = $"Area2D/Shockwave Hitbox"
@onready var electricity: Sprite2D = $"Area2D/Shockwave Hitbox/Electricity"
@onready var shooting_sfx: AudioStreamPlayer = $"Sounds/Shooting SFX"
@onready var earthquake_sfx: AudioStreamPlayer = $"Sounds/Earthquake SFX"
@onready var jumping_sfx: AudioStreamPlayer = $"Sounds/Jumping SFX"

const LEAP_Y_VELOCITY: float = -500
const LEAP_SPEED: float = 300
const MAX_JUMPS: int = 3
const EARTHQUAKE_Y_VELOCITY: float = -500
const WAVE_COUNT = 10 # waves of bullets shot
const ROTATION_INCREMENT = 15 # degrees the bullet spawn angle is increased each time one is shot

@export var muzzle: Marker2D

var default_speed: float
var default_contact_damage: float
var was_on_floor: bool
var attacks = ["jumping", "earthquake", "bullets"]
var current_attack: String = ""
var jump_count: int = 0
var bullet: Dictionary = {
	"sprite": "uid://d4dagwh28c8pt",
	"size_multiplier": 3.0,
	"speed": 300.0,
	"damage": 15.0,
	"despawn_time": 15.0,
	"group": "enemy_bullet"
}

func _ready() -> void:
	super()
	
	# prevents the boss from standing on one-way platforms
	set_collision_mask_value(3, false)
	
	default_speed = speed
	default_contact_damage = contact_damage
	
	health = 1000
	coins_on_kill = 150
	
	attack_timer.start()

func _physics_process(delta):
	# applies gravity if in air
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# resets speed upon landing
		if !was_on_floor:
			speed = default_speed
			
			match current_attack:
				"jumping":
					jumping_sfx.play()
					
					# keep jumping until max jump count is reached
					if jump_count < MAX_JUMPS:
						perform_jump()
					else:
						current_attack = ""
						jump_count = 0
						contact_damage = default_contact_damage
						attack_timer.start()
				"earthquake":
					apply_shockwave()
	
	# turn around upon hitting a wall
	if is_on_wall():
		direction *= -1 # flips the boss's direction
		scale.x *= -1 # flips all of the boss's components
	
	# horizontal movement
	velocity.x = direction * speed
	
	was_on_floor = is_on_floor() # determines the ground state from the prior frame
	
	move_and_slide() # updates is_on_floor() and applies velocity

# choose and perform a random attack at the end of attack timer
func _on_attack_timer_timeout() -> void:
	var random_attack = attacks[randi() % attacks.size()]
	
	match random_attack:
		"jumping":
			perform_jump()
		"earthquake":
			perform_shockwave()
		"bullets":
			perform_bullets()
	current_attack = random_attack

# causes the boss to leap in direction its facing
func perform_jump() -> void:
	jump_count += 1
	velocity.y = LEAP_Y_VELOCITY
	speed = LEAP_SPEED
	contact_damage = default_contact_damage * 2

# does a jump in place that signifies a shockwave is about to occur
func perform_shockwave() -> void:
	velocity.y = EARTHQUAKE_Y_VELOCITY
	speed = 0

# causes a ground shockwave that damages the player
func apply_shockwave() -> void:
	contact_damage *= 3
	shockwave_hitbox.disabled = false
	electricity.visible = true
	
	earthquake_sfx.play()
	
	await get_tree().create_timer(0.5).timeout
	
	contact_damage = default_contact_damage
	shockwave_hitbox.disabled = true
	electricity.visible = false
	current_attack = ""
	attack_timer.start()

# bullet vortex attack
func perform_bullets() -> void:
	speed = 0
	
	var current_rotation = 0
	for i in range(WAVE_COUNT):
		if !ReusableMethods.has_method("spawn_bullet"):
			push_error("Error: Method spawn_bullet not found.")
			break
		
		# fires 5 bullets in a set pattern
		for offset in [-144, -72, 0, 72, 144]:
			ReusableMethods.spawn_bullet(self, bullet, muzzle, current_rotation + offset)
		
		# increment rotation
		current_rotation += ROTATION_INCREMENT
		
		shooting_sfx.play()
		
		# pause between waves of bullets
		await get_tree().create_timer(0.2, false).timeout
	
	# finish attack and reset timer
	speed = default_speed
	current_attack = ""
	attack_timer.start()

# kills the player when the boss dies to signify the end of the demo
func death() -> void:
	GlobalVars.player.stats["revives"] = 0
	GlobalVars.player.death_handler()
	
	super()
