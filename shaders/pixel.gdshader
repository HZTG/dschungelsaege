// 3D-Pixelart: nimmt pro Block genau einen Bildpunkt (scharf) und reduziert die Farbstufen leicht.
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform float pixel_size = 3.0;
uniform float levels = 28.0;

void fragment() {
	vec2 cell = pixel_size * SCREEN_PIXEL_SIZE;
	vec2 uv = (floor(SCREEN_UV / cell) + 0.5) * cell;
	vec3 c = texture(scr, uv).rgb;
	c = floor(c * levels + 0.5) / levels;
	COLOR = vec4(c, 1.0);
}
