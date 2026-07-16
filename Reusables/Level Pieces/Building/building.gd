extends StaticBody2D

@onready var menu: Node2D = $Menu
@onready var powerup_icon: Sprite2D = $"Menu/Powerup Icon"
@onready var price_label: Label = $"Menu/Price Label"
@onready var success_sfx: AudioStreamPlayer = $"Success SFX"
@onready var failure_sfx: AudioStreamPlayer = $"Failure SFX"
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D

const ITEM_PRICE_INCREASE: int = 50 # how much item_price will increase by each time the building is upgraded

@export var texture: Texture
# indices of GlobalVars.powerups that will be added to the powerup pool as the building is upgraded
@export var item_1_index: int
@export var item_2_index: int
@export var item_3_index: int

var item_indices: Array[int] # this isn't exported because we can't set a fixed size for the array
var item_price: int = 50
var building_level: int = 1
var interactable: bool = true
var current_sensitivity: float # shader sensitivity
var sensitivity_decrease: float # how much the shader's sensitivity will decrase by each time the building is upgraded

func _ready() -> void:
	item_indices = [item_1_index, item_2_index, item_3_index]
	sprite_2d.texture = texture
	current_sensitivity = sprite_2d.material.get_shader_parameter("sensitivity")
	sensitivity_decrease = current_sensitivity / 3
	
	# determines what level the building should be at based on the current powerup pool
	if "powerups" in GlobalVars && "powerup_pool" in GlobalVars:
		for i in item_indices:
			if GlobalVars.powerups[i] in GlobalVars.powerup_pool:
				upgrade_level()
			else:
				break
	else:
		push_error("Error: Variable powerups or powerup_pool not found.")
	
	update_menu()

# upgrade the building
func interact() -> void:
	if "coins" in GlobalVars:
		if GlobalVars.coins >= item_price: # can afford upgrade
			# takes the player's coins and updates the hud
			GlobalVars.coins -= item_price
			if "coin_count_change" in GlobalVars:
				GlobalVars.coin_count_change.emit()
			else:
				push_error("Error: Signal coin_count_change not found.")
			
			# adds the appropriate item to the powerup pool and upgrades the building level
			if "powerups" in GlobalVars && "powerup_pool" in GlobalVars:
				var purchased_powerup_index: int = item_indices[building_level - 1]
				if purchased_powerup_index < GlobalVars.powerups.size():
					GlobalVars.powerup_pool.append(GlobalVars.powerups[purchased_powerup_index])
				else:
					push_error("Error: Variable purchased_powerup_index out of powerup's range.")
			else:
				push_error("Error: Variable powerups or powerup_pool not found.")
			upgrade_level()
			
			update_menu()
			success_sfx.play()
		else: # can't afford upgrade
			failure_sfx.play()
	else:
		push_error("Error: Variable coins not found.")

func upgrade_level() -> void:
	building_level += 1
	item_price += ITEM_PRICE_INCREASE
	
	current_sensitivity -= sensitivity_decrease
	sprite_2d.material.set_shader_parameter("sensitivity", current_sensitivity)

# updates the menu to show the item and price associated with the next upgrade
func update_menu() -> void:
	if building_level != 4: # not max level
		powerup_icon.texture = load(GlobalVars.powerups[item_indices[building_level - 1]][1])
		price_label.text = str(item_price) + " coins"
	else: # max level
		price_label.position.y = -13
		price_label.text = "MAX LEVEL"
		powerup_icon.texture = null
		
		interactable = false

# displays a menu featuring the icon of the powerup that will be unlocked w/ the next building upgrade and the cost of the upgrade
func enable_menu() -> void:
	menu.visible = true

# removes the menu featuring the icon of the powerup that will be unlocked w/ the next building upgrade and the cost of the upgrade
func disable_menu() -> void:
	menu.visible = false
