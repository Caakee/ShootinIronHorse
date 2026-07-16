extends Node

# player reference
@onready var player: CharacterBody2D

# save file storage location
var save_path: String = "user://save_file.save"

# coins
var coins: int = 50 # used to upgrade town buildings
signal coin_count_change # used, just not in this class

# all available powerups in the game
var powerups: Array[Array] = [ # index 0 of each array should always be a Powerup type
	# gun powerups
	["GunPowerup", "uid://w4g1qsb0emd4", "uid://6k0wy13g6ams"], # assault rifle
	["GunPowerup", "uid://bkr074oxkn4hl", "uid://dx4jfd5o2u0ii"], # shotgun
	["GunPowerup", "uid://btiv2dbtn0jf8", "uid://dwd3h6up5gfe"], # sniper
	
	# stat powerups
	["StatPowerup", "uid://gsdet5dqqfc7", "speed", 50.0], # movement speed
	["StatPowerup", "uid://coak3gjvua6go", "jump_velocity", -50.0], # jump height and speed
	["StatPowerup", "uid://bim6un141pom3", "max_dashes", 1.0], # dash
	["StatPowerup", "uid://bj2tj8ts0125d", "max_health", 10.0], # max health
	["StatPowerup", "uid://drnamm5nio5t7", "medkit_effectiveness", 0.2], # medkit effectiveness
	["StatPowerup", "uid://bej162snjtw2w", "revives", 1.0], # revive
]

# powerup loot pool for chests
var powerup_pool: Array[Array] = [
]
var removed_powerups: int = 0 # how many powerups have been removed from the loot pool

# music
var music_player := AudioStreamPlayer.new()
var town_music_stream: String = "uid://bdy0ftsi4jywy"
var train_music_stream: String = "uid://biphsr3lf2f3k"

func _ready() -> void:
	load_game()
	
	if ReusableMethods.has_method("ready_sound"):
		ReusableMethods.ready_sound(music_player, town_music_stream)
		music_player.play()
	else:
		push_error("Error: Method ready_sound not found.")

# saves the player's progress across game instances
# IMPORTANT: if this ever needs to save more than coins and powerup_pool, load_game will need an update
func save_game() -> void:
	var save_data: Dictionary = {
		"coins": coins,
		"powerup_pool": powerup_pool
	}
	
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)
	if save_file:
		save_file.store_string(JSON.stringify(save_data))
		save_file.close()
	else:
		push_error("Error: An issue occurred while trying to save.")

# loads the player's progress across game instances
# not modular AT ALL, but coins and powerup_pool is all we should ever need to save so it should be fine
func load_game() -> void:
	# skips loading if a save file doesn't exist
	if not FileAccess.file_exists(save_path):
		return
	
	var save_file = FileAccess.open(save_path, FileAccess.READ)
	var content = save_file.get_as_text()
	save_file.close()
	var save_data = JSON.parse_string(content)
	
	# change below if the game ever needs to save more than coins and powerup_pool
	coins = save_data["coins"]
	for powerup in save_data["powerup_pool"]:
		powerup_pool.append(powerup)

# saves the game when it is closed
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
