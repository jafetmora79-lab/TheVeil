shader_type spatial;
render_mode cull_back;
// THE VEIL - the ground: lawn, worn grass, leaf litter and bare earth that run into each other with ragged edges, instead of one picture per square.
// Everything is laid out in world metres, so the strip along a pavement continues the lawn beside it. What is where: control.png (game/tools/make_ground_map.py).
// The same 128 px pictures as before, with hard pixels. Each is laid twice (turned and in another size) and swapped by a slow noise, so the repeat does not show.
uniform sampler2D grass_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D control : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 area = vec4(-160.0, -160.0, 560.0, 760.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 lay(sampler2D t, vec2 a, vec2 b, float k) {
	return mix(texture(t, a).rgb, texture(t, b).rgb, k);
}

void fragment() {
	vec2 p = at.xz;
	vec2 big = texture(noise, p / 61.0).rg;
	vec2 mid = texture(noise, p.yx / 17.0 + 0.31).rg;
	vec2 fine = texture(noise, p / 4.3).rg;
	vec3 c = texture(control, (p - area.xy) / area.zw).rgb;
	float ragged = (mid.r - 0.5) * 0.62 + (fine.g - 0.5) * 0.5;
	vec2 a = p * 0.5;
	vec2 b = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 0.37 + 0.4;
	float k = smoothstep(0.46, 0.54, mid.g * 0.6 + big.g * 0.4);

	vec3 lawn = lay(grass_tex, a, b, k);
	vec3 rough = lay(rough_tex, a, b, k);
	vec3 dry = lay(dry_tex, a, b, k);
	vec3 leaf = lay(leaf_tex, a, b, k);
	vec3 soil = lay(soil_tex, a, b, k);

	vec3 col = mix(lawn, rough, smoothstep(0.5, 0.62, big.r + ragged * 0.35 + c.r * 0.35));
	col = mix(col, dry, smoothstep(0.5, 0.6, c.g + ragged * 0.55 + (big.g - 0.5) * 0.3) * 0.85);
	col = mix(col, leaf, smoothstep(0.52, 0.64, c.r + ragged * 0.75));
	col = mix(col, soil, smoothstep(0.42, 0.52, c.b + ragged * 0.5));
	// worn spots and damp ones: no lawn is one green
	col *= 0.80 + 0.26 * big.r + 0.16 * mid.r;
	col = mix(col, col * vec3(1.10, 1.02, 0.82), smoothstep(0.45, 0.8, big.g) * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.97;
	SPECULAR = 0.2;
}
