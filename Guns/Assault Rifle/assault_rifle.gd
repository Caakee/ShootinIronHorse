extends PlayerGun

# initiates gun stats and sounds
func _init() -> void:
	bullet = {
		"sprite": "uid://c1c020urwlix3",
		"size_multiplier": 2.5,
		"speed": 700.0,
		"damage": 15.0,
		"despawn_time": 1.75,
		"group": "friendly_bullet"
	}
	max_spread = 5
	max_mag = 30
	reload_time = 2.5
	firing_delay = 0.25
	full_auto = true
	infinite_ammo = false
	ready_dependent_variables(5)

	shoot_sfx_stream = "uid://dw4uooo87ipx4"
