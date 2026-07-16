extends CharacterBody2D

@onready var medkit_pickup_sfx: AudioStreamPlayer = $"Medkit Pickup SFX"
@onready var collision_shape_2d: CollisionShape2D = $Area2D/CollisionShape2D

var healing_amount: float = 20

func _physics_process(delta: float) -> void:
	# applies gravity if in air
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	move_and_slide()

# heals the player upon making contact with it
func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# disables picking up the medkit if any of these conditions are true
		if "health" not in body || "stats" not in body: # health or stats variable cannot be found
			push_error("Error: Variable health or stats not found.")
			return
		if body.stats is not Dictionary: # stats variable is not a dictionary
			push_error("Error: Variable stats is not a dictionary.")
			return
		if !body.stats.has_all(["max_health", "medkit_effectiveness"]): # max_health or medkit_effectiveness cannot be found in the stats dictionary
			push_error("Error: max_health or medkit_effectiveness not found in the stats dictionary.")
			return
		if !body.has_method("heal"): # heal method cannot be found
			push_error("Error: Method heal not found.")
			return
		
		if body.health != body.stats["max_health"]: # prevents the player from picking up the medkit if already at max health
			body.heal(healing_amount * body.stats["medkit_effectiveness"])
			
			# despawns the medkit and plays a pickup sound
			if ReusableMethods.has_method("remove_node_with_sfx"):
				ReusableMethods.remove_node_with_sfx(self, medkit_pickup_sfx)
			else:
				push_error("Error: Method remove_node_with_sfx not found.")
