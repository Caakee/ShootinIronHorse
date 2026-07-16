extends CharacterBody2D

@onready var ammo_box_pickup_sfx: AudioStreamPlayer = $"Ammo Box Pickup SFX"
@onready var collision_shape_2d: CollisionShape2D = $Area2D/CollisionShape2D

var stock_refill_percent: float = 0.5 # set to a value between 0 and 1

func _physics_process(delta: float) -> void:
	# applies gravity if in air
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	move_and_slide()

# gives the player ammo upon making contact with it
func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# disables picking up the ammo box if any of these conditions are true
		if "equipped_gun" not in body: # equipped_gun variable cannot be found
			push_error("Error: Variable equipped_gun not found.")
			return
		var equipped_gun = body.equipped_gun # just to simplify typing this out and improve readability
		if "current_stock" not in equipped_gun || "max_stock" not in equipped_gun: # current_stock or max_stock variable cannot be found
			push_error("Error: Variable current_stock or max_stock not found.")
			return
		if equipped_gun.current_stock is not int || equipped_gun.max_stock is not int:
			push_error("Error: Variable current_stock or max_stock is not the right type.")
			return
		if !equipped_gun.has_method("refill_stock"): # refill_stock method cannot be found
			push_error("Error: Method refill_stock not found.")
			return
		
		if equipped_gun.current_stock != equipped_gun.max_stock: # prevents the player from picking up the ammo box if already at max ammo for the gun
			equipped_gun.refill_stock(equipped_gun.max_stock * stock_refill_percent)
			
			# despawns the ammo box and plays a pickup sound
			if ReusableMethods.has_method("remove_node_with_sfx"):
				ReusableMethods.remove_node_with_sfx(self, ammo_box_pickup_sfx)
			else:
				push_error("Error: Method remove_node_with_sfx not found.")
