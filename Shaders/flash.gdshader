shader_type canvas_item; // for 2D rendering

uniform vec4 flash_color: source_color = vec4(1.0); // export variable for the flash color
uniform float flash_modifier: hint_range(0.0, 1.0) = 0.0; // export variable for the flash weight

// called for every pixel the material is visible on (in this case, 100% of the sprite)
void fragment() {
	// changes the sprite texture's color
	vec4 color = texture(TEXTURE, UV); // ensures only the sprite texture is affected by the shader by grabbing its UV (essentially its coordinates)
	color.rgb = mix(color.rgb, flash_color.rgb, flash_modifier); // mixes the sprite texture color and flash color with a weight of flash modifier
	COLOR = color; // sets the shader's color
}
