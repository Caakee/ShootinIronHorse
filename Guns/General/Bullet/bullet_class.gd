class_name Bullet extends Area2D

@onready var sprite_2d = $Sprite2D

var sprite: String # input a sprite uid
var size_multiplier: float # scales both x and y
var speed: float
var damage: float
var despawn_time: float
var despawn_timer: Timer
var group: String # friendly_bullet or enemy_bullet to determine if it hurts the player or enemies

# constructor
static func create(p_sprite: String, p_size_multiplier: float, p_speed: float, p_damage: float, p_despawn_time: float, p_group: String) -> Bullet:
	const BULLET = preload("uid://bjm0m85w1f2a3")
	var bullet_instance = BULLET.instantiate()
	
	bullet_instance.sprite = p_sprite
	bullet_instance.size_multiplier = p_size_multiplier
	bullet_instance.speed = p_speed
	bullet_instance.damage = p_damage
	bullet_instance.despawn_time = p_despawn_time
	bullet_instance.group = p_group
	
	return bullet_instance

func _ready():
	ready_despawn_timer()
	transform *= size_multiplier
	sprite_2d.texture = load(sprite)
	body_entered.connect(_on_body_entered) # allows for behavior upon colliding with other bodies
	add_to_group(group)
	
	# sets up collision so the bullet can hit players and walls
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	
	z_index = 100 # prevents the bullet from going behind stuff
	
func _process(delta: float) -> void:
	movement(delta)

# creates and starts the timer that despawns the bullet
func ready_despawn_timer():
	despawn_timer = Timer.new()
	despawn_timer.wait_time = despawn_time
	despawn_timer.one_shot = true # doesn't loop
	despawn_timer.autostart = true
	despawn_timer.timeout.connect(_on_despawn_timer_timeout)
	add_child(despawn_timer)

# sends the bullet in the direction it was fired from
func movement(delta) -> void:
	position += transform.x.normalized() * speed * delta

# despawns the bullet after despawn_time seconds have passed
func _on_despawn_timer_timeout() -> void:
	queue_free()

func _on_body_entered(body: Node2D):
	# despawns the bullet upon hitting a wall
	if body.is_in_group("walls") || body is TileMapLayer:
		queue_free()

	# deals damage and despawns the bullet when it hits a member of the opposing team
	if (body.is_in_group("enemies") && is_in_group("friendly_bullet")) || (body.is_in_group("player") && is_in_group("enemy_bullet")):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		else:
			push_error("Error: Method take_damage not found.")
			
		queue_free()
