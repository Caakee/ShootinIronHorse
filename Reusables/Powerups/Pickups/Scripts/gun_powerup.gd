class_name GunPowerup extends Powerup

const gp_script = preload("uid://dmjcuflookqu1")

var gun_to_give: String # uid of the gun to give to the player upon touching the powerup

# standard constructor to set gun powerup default values
func _init() -> void:
	super()
	gun_to_give = "uid://d0kfy0h53uwsc"

# custom constructor to manually set the gun powerup values
static func create_gp(p_icon_sprite: String, p_gun_to_give: String) -> GunPowerup:
	var powerup_instance = POWERUP.instantiate()
	
	powerup_instance.set_script(gp_script)
	powerup_instance.custom_init(p_icon_sprite)
	powerup_instance.gun_to_give = p_gun_to_give
	
	return powerup_instance

# if the player touches the powerup, give them the appropriate gun
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# disables picking up the powerup if any of these conditions are true
		if !body.has_method("add_to_inventory"):
			push_error("Error: Method add_to_inventory not found.")
			return
		
		body.add_to_inventory(gun_to_give)
		super(body)
