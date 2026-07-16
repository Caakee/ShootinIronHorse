extends TextureRect

@export_multiline var text: String
@onready var hint_label: Label = $"Hint Label"

func _ready() -> void:
	hint_label.text = text

func _on_mouse_entered() -> void:
	hint_label.visible = true

func _on_mouse_exited() -> void:
	hint_label.visible = false
