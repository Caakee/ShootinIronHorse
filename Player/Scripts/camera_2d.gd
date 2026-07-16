extends Camera2D

var max_offset: int = 250 # how far the camera can move from the center
var smoothing_speed := 0.1 # used to smooth the camera movement

func _process(_delta: float) -> void:
	var mouse_offset: Vector2 = (get_viewport().get_mouse_position() - (get_viewport_rect().size / 2)) # how much the mouse is offset from middle of the viewport
	var camera_offset = mouse_offset.limit_length(max_offset) * smoothing_speed # the position the camera will shift to
	
	position = camera_offset # shifts the camera
