class_name StatPowerup extends Powerup

const sp_script = preload("uid://f1ogw53u3ulv")

var stat_to_buff: String # a key from the player's stat dictionary that should have its value buffed when the player touches the powerup
var buff_amount: float

# standard constructor to set gun powerup default values
func _init() -> void:
	super()
	stat_to_buff = "speed"
	buff_amount = 0

# custom constructor to manually set the gun powerup values
static func create_sp(p_icon_sprite: String, p_stat_to_buff: String, p_buff_amount: float) -> StatPowerup:
	var powerup_instance = POWERUP.instantiate()
	
	powerup_instance.set_script(sp_script)
	powerup_instance.custom_init(p_icon_sprite)
	powerup_instance.stat_to_buff = p_stat_to_buff
	powerup_instance.buff_amount = p_buff_amount
	
	return powerup_instance

# if the player touches the powerup, buff the appropriate stat
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# disables picking up the powerup if any of these conditions are true
		if "stats" not in body: # stats variable cannot be found
			push_error("Error: Variable stats not found.")
			return
		if body.stats is not Dictionary: # stats variable is not a dictionary
			push_error("Error: Variable stats is not a dictionary.")
			return
		if !body.stats.has(stat_to_buff): # stat_to_buff cannot be found in the stats dictionary
			push_error("Error: " + stat_to_buff + " not found in the stats dictionary.")
			return
		
		body.stats[stat_to_buff] += buff_amount
		super(body)
		
		# skips updating relevant hud info if the hud variable cannot be found
		if "hud" not in body:
			push_error("Error: Variable hud not found.")
			return
		
		# if the powerup was to buff the player's max health, update the hud's max health info
		if stat_to_buff == "max_health":
			# skips updating the hud's max health info if the _on_max_health_change method cannot be found
			if !body.hud.has_method("_on_max_health_change"):
				push_error("Error: Method _on_max_health_change not found.")
				return
			
			body.hud._on_max_health_change()
		# if the powerup was to buff the player's max dashes, and the player previously had no dashes, enable the dash hud
		elif stat_to_buff == "max_dashes" && body.stats[stat_to_buff] - buff_amount == 0:
			# skips enabling the hud's dash info if the dashes variable cannot be found
			if "dashes" not in body.hud:
				push_error("Error: Variable dashes not found.")
				return
			
			body.hud.dashes.visible = true
