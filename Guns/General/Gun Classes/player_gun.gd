class_name PlayerGun extends Gun

var reloading := false
var max_stock: int # max bullets the gun can have in reserve
var current_stock: int # bullets the gun currently has in reserve
var current_mag: int # current number of bullets the gun can fire before a reload
var full_auto: bool # determines if the gun can repeatedly be shot by holding down the fire button
var infinite_ammo: bool # still has to reload but stock never decreases
var can_shoot := true

# set the stream property for each to an AudioStream resource (audio file)
var reload_start_sfx := AudioStreamPlayer.new()
var reload_end_sfx := AudioStreamPlayer.new()

# signals used to update the HUD
signal shot_fired
signal reload_started
signal reload_ended
signal stock_refilled

# constructor (default values are that of the pistol)
func _init() -> void:
	bullet = {
		"sprite": "uid://dvjjtlv0udd34",
		"size_multiplier": 1.5,
		"speed": 500.0,
		"damage": 10.0,
		"despawn_time": 2.0,
		"group": "friendly_bullet"
	}
	max_spread = 2.5
	max_mag = 12
	reload_time = 1.5
	firing_delay = 0.1
	full_auto = false
	infinite_ammo = true
	ready_dependent_variables(5)
	
	shoot_sfx_stream = "uid://boocl6ruqfi1t"

func _ready() -> void:
	super()
	
	# sounds
	if ReusableMethods.has_method("ready_sound"):
		ReusableMethods.ready_sound(reload_start_sfx, "uid://cekpu47xjaugr")
		ReusableMethods.ready_sound(reload_end_sfx, "uid://blblxet0l3ixl")
	else:
		push_error("Error: Method ready_sound not found.")
	
	z_index = 20 # prevents the gun from going behind stuff

# initializes any variables that are dependent on other gun stats already being initialized
func ready_dependent_variables(num_of_mags) -> void:
	max_stock = max_mag * num_of_mags
	current_stock = max_stock
	current_mag = max_mag

func _physics_process(_delta: float) -> void:
	# ensures the gun is always oriented properly (facing the mouse and right side up) and the player faces the same horizontal direction as the gun
	rotate_gun(get_global_mouse_position()) # gun aims toward the mouse

# shoots the gun
func shoot() -> void:
	can_shoot = current_mag > 0 && reloading == false && firing_delay_timer.is_stopped()
	
	# if the gun has bullets in the mag, is not reloading, and is ready to fire, shoot a bullet from the gun's muzzle
	if can_shoot:
		super()
		
		# removes a bullet from the mag
		# prevents the mag from going below 0 to prevent the gun's stock from ever losing more bullets than fired after a reload
		current_mag = max(0, current_mag - 1)
		
		shot_fired.emit() # updates the mag ammo count on the HUD

# starts a reload
func reload() -> void:
	if reloading == false && current_stock > 0 && current_mag != max_mag: # can't already be reloading and needs bullet(s) in stock to put into the mag
		reload_timer.start()
		reload_start_sfx.play()
		reload_started.emit() # updates the mag ammo count on the HUD to let the player know they can't shoot
		reloading = true

# finishes the reload/puts bullets in the mag
func _on_reload_timer_timeout() -> void:
	var bullets_fired = abs(current_mag - max_mag)
	
	# refills entire mag if there are enough bullets in stock to do so
	if current_stock >= max_mag:
		current_mag = max_mag
	# if not enough bullets in stock for a full reload, refill mag with what is left in stock
	else:
		current_mag = current_stock
	
	# lowers gun's bullet stock by number of shots fired (if the gun doesn't have infinite ammo)
	# prevents the stock from going below 0 to prevent the player needing to make up for negative ammo when refilling their stock
	if infinite_ammo == false:
		current_stock = max(0, current_stock - bullets_fired)
	
	reload_end_sfx.play()
	reload_ended.emit() # updates the mag and stock ammo counts on the HUD to match their new values
	reloading = false

# prevents a reload from finishing
func cancel_reload() -> void:
	reload_timer.stop()
	reload_start_sfx.stop()
	reloading = false

# refills the player's stock by a given amount w/o breaking the gun's set stock limit
func refill_stock(amount: int) -> void:
	current_stock = min(current_stock + amount, max_stock)
	stock_refilled.emit()
