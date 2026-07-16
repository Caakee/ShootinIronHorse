extends PlayerGun

# initiates gun stats and sounds
func _init() -> void:
	bullet = {
		"sprite": "uid://c1c020urwlix3",
		"size_multiplier": 2.0,
		"speed": 1000.0,
		"damage": 75.0,
		"despawn_time": 1.0,
		"group": "friendly_bullet"
	}
	max_spread = 0
	max_mag = 1
	reload_time = 4
	firing_delay = 0.01
	full_auto = false
	infinite_ammo = false
	ready_dependent_variables(10)

	shoot_sfx_stream = "uid://dkmcsn6da6yg5"
