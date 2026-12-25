shader_type spatial;
render_mode cull_disabled;
// THE VEIL - blades of grass (game/world/grass_field.gd). They bend in the gusts that go through the trees (tree_sway.gdshader: keep gust_at the same),
// lean away from whoever walks through them, and shrink into the ground towards the edge of the field, so none comes or goes.
global uniform float veil_wind;
uniform vec3 walker = vec3(0.0, -100.0, 0.0);
uniform float reach = 30.0;
varying float up;
const vec2 wind_way = vec2(0.86, 0.51);

float gust_at(vec2 p) {
	float along = dot(p, wind_way);
	float across = dot(p, vec2(-wind_way.y, wind_way.x));
	float a = sin(along * 0.055 - TIME * 0.62 + sin(across * 0.031) * 1.4);
	float b = sin(along * 0.13 - TIME * 1.13 + across * 0.05);
	return 0.62 + 0.42 * a + 0.22 * b * (0.6 + 0.4 * a);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	up = UV.y;
	float near = 1.0 - smoothstep(reach * 0.62, reach, distance(o.xz, CAMERA_POSITION_WORLD.xz));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tall = (w.y - o.y);
	float ph = dot(o.xz, vec2(1.7, 2.3));
	float g = gust_at(o.xz);
	float lean = tall * min(veil_wind, 2.4) * (0.22 * g + 0.13 * g * sin(TIME * 3.4 + ph + dot(o.xz, wind_way) * 0.8));
	w.xz += wind_way * lean;
	vec2 off = w.xz - walker.xz;
	float d = length(off);
	float push = (1.0 - smoothstep(0.12, 0.6, d)) * step(abs(walker.y - o.y), 1.2);
	w.xz += off / max(d, 0.05) * push * tall * 0.9;
	w.y -= push * tall * 0.55 + lean * lean * 0.5 / max(tall, 0.03);
	w = mix(o, w, near);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(0.45, 1.12, up);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
