// Pasada final sobre toda la imagen (juego y HUD): bloom de neón y grano fino.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float bloom = 0.85;
uniform float threshold = 0.28;
uniform float grain = 0.022;
uniform float grain_speed = 1.0;

vec3 bright_pass(vec3 c) {
	float peak = max(max(c.r, c.g), c.b);
	float saturation = peak > 0.0 ? (peak - min(min(c.r, c.g), c.b)) / peak : 0.0;
	return c * smoothstep(threshold, 0.9, peak) * mix(0.45, 1.0, saturation);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	float base_lod = max(0.0, log2(1.0 / (SCREEN_PIXEL_SIZE.y * 360.0)));
	vec3 glow = bright_pass(textureLod(screen_tex, uv, base_lod + 0.5).rgb) * 0.45
		+ bright_pass(textureLod(screen_tex, uv, base_lod + 1.5).rgb) * 0.6
		+ bright_pass(textureLod(screen_tex, uv, base_lod + 2.5).rgb) * 0.7
		+ bright_pass(textureLod(screen_tex, uv, base_lod + 3.5).rgb) * 0.55;
	col += glow * bloom;
	vec2 cell = floor(uv / SCREEN_PIXEL_SIZE * 0.5);
	float seed = floor(TIME * 24.0 * grain_speed);
	float noise = fract(sin(dot(cell + seed * vec2(17.13, 31.71), vec2(12.9898, 78.233))) * 43758.5453);
	col += (noise - 0.5) * grain;
	COLOR = vec4(col, 1.0);
}
