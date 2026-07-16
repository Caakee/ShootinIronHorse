class_name Gun extends Node2D

@onready var gun_wielder = get_parent()

@export var muzzle: Marker2D # SEMI-IMPORTANT: needs to be manually created for each enemy gun, but can be ignored if bullets spawning at the gun's position is preferred
@export var bullet: Dictionary = {  # Bullet object parameters that dictate the bullet the gun will fire
	# the key-value pairs here are to make the export menu more convenient
	"sprite": "",
	"size_multiplier": 0.0,
	"speed": 0.0,
	"damage": 0.0,
	"despawn_time": 0.0,
	"group": ""
}
@export var max_spread: float # max degrees a bullet's rotation can differ from the gun's when fired, higher = less shot accuracy
@export var max_mag: int # max number of bullets the gun can fire before a reload
@export var reload_time: float
@export var firing_delay: float # number of seconds before a follow-up shot can be fired
@export var shoot_sfx_stream: String # uid of an AudioStream resource (audio file)
@export_range(-80, 24) var shoot_sfx_db: float = 0

var reload_timer: Timer
var firing_delay_timer: Timer
var shoot_sfx := AudioStreamPlayer.new()
var facing_left := false # if the gun is facing left
var was_facing_left := false # if the gun was facing left last frame

func _ready() -> void:
	# shoot sound
	if ReusableMethods.has_method("ready_sound"):
		ReusableMethods.ready_sound(shoot_sfx, shoot_sfx_stream)
		shoot_sfx.volume_db = shoot_sfx_db
	else:
		push_error("Error: Method ready_sound not found.")
	
	# timers
	ready_reload_timer()
	ready_firing_delay_timer()

# ensures the gun is always oriented properly (facing its target and right side up)
func rotate_gun(target_position: Vector2):
	look_at(target_position)
	
	rotation_degrees = wrap(rotation_degrees, 0, 360) # ensures the rotation value is always between 0 and 360
	facing_left = rotation_degrees >= 90 && rotation_degrees <= 270 # finds which way the gun is facing
	
	# flips the gun vertically when it starts facing a new horizontal direction so it's never upsidedown
	if facing_left != was_facing_left:
		scale.y *= -1
		was_facing_left = facing_left
		
		if gun_wielder.has_method("flip"):
			gun_wielder.flip(facing_left)

# shoots the gun
func shoot() -> void:
	if !ReusableMethods.has_method("spawn_bullet"):
		push_error("Error: Method spawn_bullet not found.")
		return
	
	var spread = randf_range(-max_spread, max_spread)
	ReusableMethods.spawn_bullet(self, bullet, muzzle, spread)
	shoot_sfx.play()
		
	firing_delay_timer.start() # ensures another shot cannot be fired until firing_delay seconds have passed

# creates the timer that handles reloads
func ready_reload_timer() -> void:
	reload_timer = Timer.new()
	reload_timer.one_shot = true # doesn't loop
	reload_timer.wait_time = reload_time
	reload_timer.timeout.connect(_on_reload_timer_timeout)
	add_child(reload_timer)

# creates the timer that handles the firing delay between shots
func ready_firing_delay_timer() -> void:
	firing_delay_timer = Timer.new()
	firing_delay_timer.one_shot = true # doesn't loop
	firing_delay_timer.wait_time = firing_delay
	add_child(firing_delay_timer)

# only exists here to prevent needing to repeatedly connect the reload timer timeout signal in other scripts
func _on_reload_timer_timeout() -> void:
	pass # replace with intended behavior upon finishing a reload
