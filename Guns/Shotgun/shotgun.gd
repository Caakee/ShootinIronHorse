extends PlayerGun

# initiates gun stats and sounds
func _init() -> void:
	bullet = {
		"sprite": "uid://d2y02hrjn6qyf",
		"size_multiplier": 2.0,
		"speed": 400.0,
		"damage": 15.0,
		"despawn_time": 0.3,
		"group": "friendly_bullet"
	}
	max_spread = 0
	max_mag = 6
	reload_time = 2
	firing_delay = 0.6
	full_auto = false
	infinite_ammo = false
	ready_dependent_variables(4)
	
	shoot_sfx_stream = "uid://bhv0ee4rf5o6e"

# shoots a 3 bullet spread and applies recoil to the player
# could be updated to make the spread work more dynamically if need be, but works fine for now
func shoot() -> void:
	super() # shoots a standard first shot (middle shot of the spread)
	
	if can_shoot:
		# creates the 2 outer bullets of the spread
		var spread_angle: float = 10
		if ReusableMethods.has_method("spawn_bullet"):
			ReusableMethods.spawn_bullet(self, bullet, muzzle, spread_angle)
			ReusableMethods.spawn_bullet(self, bullet, muzzle, -spread_angle)
		else:
			push_error("Error: Method spawn_bullet not found.")
		
		# skips applying recoil if the set_knockback function cannot be found
		if !gun_wielder.has_method("set_knockback"):
			push_error("Error: Method set_knockback not found.")
			return
		
		# apply recoil
		var knockback_direction = -(get_global_mouse_position() - gun_wielder.position).normalized() # opposite direction of the mouse relative to the player
		gun_wielder.set_knockback(knockback_direction, 300, 0.12)
