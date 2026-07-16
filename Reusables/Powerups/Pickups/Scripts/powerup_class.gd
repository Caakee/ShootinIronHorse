class_name Powerup extends Area2D

@onready var icon: Sprite2D = $Icon
@onready var powerup_pickup_sfx: AudioStreamPlayer = $"Powerup Pickup SFX"
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D

const POWERUP = preload("uid://khop2b62f5ec")

var speed: float = 15
var direction = 1 # starts by going up
var movement_limit: float = 10 # max number of pixels the powerup can move vertically before changing direction
var start_y: float
var icon_sprite: String # sprite uid

# standard constructor to set powerup default values
func _init() -> void:
	icon_sprite = "uid://dx5bk4xm12o05"

# custom constructor to manually set powerup values
func custom_init(p_icon_sprite) -> void:
	icon_sprite = p_icon_sprite

func _ready() -> void:
	icon.texture = load(icon_sprite)
	start_y = position.y # grabs the starting y position so we can calculate how far the powerup moves vertically

func _process(delta: float) -> void:
	position.y -= speed * direction * delta
	
	# reverses the powerup's movement direction after moving [movement_limit] pixels
	if abs(start_y - position.y) > movement_limit:
		direction *= -1

# plays a sound and despawns the powerup when the player touches it
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# despawns the powerup and plays a pickup sound
		if ReusableMethods.has_method("remove_node_with_sfx"):
			ReusableMethods.remove_node_with_sfx(self, powerup_pickup_sfx)
		else:
			push_error("Error: Method remove_node_with_sfx not found.")
