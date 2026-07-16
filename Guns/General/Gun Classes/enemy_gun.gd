class_name EnemyGun extends Gun

# constructor (default values are that of robbie's gun)
func _init() -> void:
	bullet = {
	"sprite": "uid://dppvoytruln0r",
	"size_multiplier": 1.5,
	"speed": 500.0,
	"damage": 15.0,
	"despawn_time": 2.0,
	"group": "enemy_bullet"
	}
	max_spread = 5
	max_mag = 5
	reload_time = 1.5
	firing_delay = 0.5
	
	shoot_sfx_stream = "uid://drpejy3v2ohor"
	shoot_sfx_db = -12

func _ready() -> void:
	super()
	
	reload_timer.start() # delays shooting upon spawning in
	z_index = 19 # prevents the gun from going behind everything but the player and their gun

func _physics_process(_delta: float) -> void:
	# ensures the gun is always oriented properly (facing the player and right side up)
	if "player" in GlobalVars && GlobalVars.player != null:
		rotate_gun(GlobalVars.player.position) # gun aims toward the player

# shoots all of the mag's bullets and then starts a reload
func gun_loop() -> void:
	for i in range(max_mag):
		shoot()
		
		firing_delay_timer.start()
		await(firing_delay_timer.timeout) # prevents the next loop iteration until the firing delay is over
	
	reload_timer.start()

# starts the gun loop again upon finishing a reload
func _on_reload_timer_timeout() -> void:
	gun_loop()
