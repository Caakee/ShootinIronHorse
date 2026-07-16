extends CanvasLayer

@onready var mag_label: Label = $"Control/Ammo/Mag Label"
@onready var stock_label: Label = $"Control/Ammo/Stock Label"
@onready var health_bar: ProgressBar = $"Control/Health Bar"
@onready var health_label: Label = $"Control/Health Bar/Health Label"
@onready var dash_label: Label = $"Control/Dashes/Dash Label"
@onready var dash_recharge_bar: ProgressBar = $"Control/Dashes/Dash Recharge Bar"
@onready var interact_prompt: Label = $"Control/Interact Prompt"
@onready var dashes: Control = $Control/Dashes
@onready var coin_count_label: Label = $"Control/Coins/Coin Count Label"

var equipped_gun: PlayerGun
var health_text: String
var max_health_text: String

func _ready() -> void:
	dash_recharge_bar.value = dash_recharge_bar.max_value # initializes the dash recharge bar to be full instead of empty
	
	# coin count setup
	if "coin_count_change" in GlobalVars:
		GlobalVars.coin_count_change.connect(_on_coin_count_change)
	else:
		push_error("Error: Signal coin_count_change not found.")
	_on_coin_count_change()

# connects all gun signals needed to update the HUD
func connect_gun_signals() -> void:
	_on_gun_swap() # initializes equipped_gun so the signals can be connected and ensures mag/stock info displays immediately
	
	# skips connecting the gun signals if equipped_gun is null
	if equipped_gun == null:
		push_error("Error: Variable equipped_gun is null.")
		return
	
	equipped_gun.shot_fired.connect(_on_shot_fired)
	equipped_gun.reload_started.connect(_on_reload_started)
	equipped_gun.reload_ended.connect(_on_reload_ended)
	equipped_gun.stock_refilled.connect(_on_stock_refilled)

# obtains a stock value to display
func get_stock() -> String:
	# infinite stock
	if "infinite_ammo" in equipped_gun && equipped_gun.infinite_ammo == true:
		return "∞"
	# finite stock
	elif "current_stock" in equipped_gun:
		return str(equipped_gun.current_stock)
	else: # infinite_ammo or current_stock variable could not be found
		push_error("Error: Variable infinite_ammo or current_stock not found.")
		return "STOCK"

# when the player swaps guns, update the magazine and stock info to match the newly equipped gun
func _on_gun_swap() -> void:
	# skips updating the mag and stock info if the player or equipped_gun variable cannot be found
	if "player" not in GlobalVars || "equipped_gun" not in GlobalVars.player:
		push_error("Error: Variable player or equipped_gun not found.")
		return
	
	equipped_gun = GlobalVars.player.equipped_gun
	
	update_mag_and_stock()

# when a shot is fired, update the magazine info to account for the ammo lost
func _on_shot_fired() -> void:
	# skips updating the mag info if the current_mag variable cannot be found
	if "current_mag" not in equipped_gun:
		push_error("Error: Variable current_mag not found.")
		return
	
	mag_label.text = str(equipped_gun.current_mag)

# when a reload is initiated, replace the magazine text with a dash to indicate that the player can't shoot
func _on_reload_started() -> void:
	mag_label.text = "-"

# when a reload ends, update the magazine and stock info to match their new internal values
func _on_reload_ended() -> void:
	update_mag_and_stock()

# when a gun's ammo stock is refilled, update the stock info to show the new value
func _on_stock_refilled() -> void:
	# skips updating the stock info if the current_stock variable cannot be found
	if "current_stock" not in equipped_gun:
		push_error("Error: Variable current_stock not found.")
		return
	
	stock_label.text = str(equipped_gun.current_stock)

# updates the magazine and stock info
func update_mag_and_stock() -> void:
	# mag info
	if "current_mag" in equipped_gun:
		mag_label.text = str(equipped_gun.current_mag)
	else:
		push_error("Error: Variable current_mag not found.")
	
	# stock info
	stock_label.text = get_stock()

# when the player's max health changes, update the max value of the health bar and the max health text
func _on_max_health_change():
	# skips updating the max health info if any of these conditions are true
	if "player" not in GlobalVars: # player variable cannot be found
		push_error("Error: Variable player not found.")
		return
	if "stats" not in GlobalVars.player: # stats variable cannot be found
		push_error("Error: Variable stats not found.")
		return
	if GlobalVars.player.stats is not Dictionary: # stats variable is not a dictionary
		push_error("Error: Variable stats is not a dictionary.")
		return
	if !GlobalVars.player.stats.has("max_health"): # max_health cannot be found in the stats dictionary
		push_error("Error: Key max_health not found in the stats dictionary.")
		return
	if GlobalVars.player.stats["max_health"] is not float:
		push_error("Error: max_health's value is not the right type.")
		return
	
	health_bar.max_value = GlobalVars.player.stats["max_health"]
	max_health_text = "%.0f" % ceil(GlobalVars.player.stats["max_health"]) # player max health rounded up to nearest whole number w/ no decimal
	update_health_label()

# when the player's health changes, update how filled the health bar is and the current health text
func _on_health_change() -> void:
	# skips updating the health info if the player or health variable cannot be found
	if "player" not in GlobalVars || "health" not in GlobalVars.player:
		push_error("Error: Variable player or health not found.")
		return
	if GlobalVars.player.health is not float:
		push_error("Error: Variable health is not the right type.")
		return
	
	health_bar.value = GlobalVars.player.health
	health_text = "%.0f" % ceil(GlobalVars.player.health) # player health rounded up to nearest whole number w/ no decimal
	update_health_label()

# updates the health label to display the player's current and max health
func update_health_label() -> void:
	health_label.text = health_text + "/" + max_health_text

# when the player uses or recharges a dash, update the dash count
func _on_dash_count_change() -> void:
	# skips updating the dash count if the player or dashes variable cannot be found
	if "player" not in GlobalVars || "dashes" not in GlobalVars.player:
		push_error("Error: Variable player or dashes not found.")
		return
	
	dash_label.text = str(GlobalVars.player.dashes)

# updates the dash recharge bar to display how far along a dash recharge is
func update_dash_recharge_bar() -> void:
	if "player" in GlobalVars && "dash_recharge" in GlobalVars.player && GlobalVars.player.dash_recharge is Timer:
		var dash_recharge_percentage = (GlobalVars.player.dash_recharge.wait_time - GlobalVars.player.dash_recharge.time_left) / GlobalVars.player.dash_recharge.wait_time * 100
		dash_recharge_bar.value = dash_recharge_percentage

# sets the visibility of the interact prompt to a desired result
func set_interact_prompt_visibility(desired_visibility: bool) -> void:
	if interact_prompt.visible != desired_visibility:
		interact_prompt.visible = desired_visibility

func _on_coin_count_change() -> void:
	if "coins" in GlobalVars:
		coin_count_label.text = str(GlobalVars.coins)
	else:
		push_error("Error: Variable coins not found.")
