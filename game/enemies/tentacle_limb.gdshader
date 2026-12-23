// THE VEIL - the long tentacle: its own dark skin, wet: a hard cold sheen where the light grazes it, a faint edge of its own so it reads in a dark room.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float brightness = 0.85;
uniform vec3 edge : source_color = vec3(0.32, 0.10, 0.10);

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * brightness;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = c;
	ROUGHNESS = clamp(0.42 - 0.25 * lum, 0.15, 0.6);                  // slime lies in the light parts
	SPECULAR = 0.8;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = edge * rim * 0.16 + c * 0.05;
}
