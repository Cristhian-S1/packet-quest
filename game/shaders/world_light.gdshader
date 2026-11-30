// Iluminación del mundo: se dibuja entre el juego (capa 0) y el HUD (capa 10).
// Los colores neón (brillantes) se tratan como emisivos y no se oscurecen; las
// superficies apagadas reciben luz ambiente, la luz de Byte y el reflejo de color
// de los neones cercanos. Añade viñeta y una aberración cromática leve en los bordes.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 light_pos = vec2(0.5, 0.5);
uniform float light_strength = 0.0;
uniform vec3 light_color : source_color = vec3(0.62, 0.95, 1.0);
uniform float light_radius = 0.55;
uniform float ambient = 1.0;
uniform float spill = 1.2;
uniform float vignette = 0.36;
uniform float aberration = 0.55;
uniform float aspect = 1.7777778;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - 0.5;
	float edge = dot(centered, centered) * 2.0;
	vec2 shift = centered * SCREEN_PIXEL_SIZE * aberration * edge * 8.0;
	vec3 col = vec3(texture(screen_tex, uv + shift).r, texture(screen_tex, uv).g,
		texture(screen_tex, uv - shift).b);
	// Mismo radio de desenfoque en pantalla con independencia de la resolución.
	float base_lod = max(0.0, log2(1.0 / (SCREEN_PIXEL_SIZE.y * 360.0)));
	vec3 neon = textureLod(screen_tex, uv, base_lod + 3.0).rgb * 0.45
		+ textureLod(screen_tex, uv, base_lod + 4.5).rgb * 0.55;
	vec2 to_light = (uv - light_pos) * vec2(aspect, 1.0);
	float falloff = clamp(1.0 - length(to_light) / light_radius, 0.0, 1.0);
	vec3 light = vec3(ambient) + light_color * light_strength * falloff * falloff + neon * spill;
	float bright = max(max(col.r, col.g), col.b);
	float emissive = smoothstep(0.58, 0.9, bright);
	col = mix(col * light, col, emissive);
	col *= 1.0 - vignette * smoothstep(0.15, 0.9, edge);
	COLOR = vec4(col, 1.0);
}
