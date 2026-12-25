shader_type spatial;
render_mode vertex_lighting, cull_back;
// THE VEIL - wind in the trees and the low plants. Same look as the original material (its albedo texture, per-vertex lighting, scissor alpha).
// Gusts travel over the land along `wind_way`, so a wood moves in waves. What a tree does with one, from big to small:
//   1. the whole tree leans with it and swings back, by its HEIGHT only: trunk, limbs and leaves at one height move together, so the crown never leaves the trunk
//   2. each limb nods on its own beat (COLOR.g), more towards its tip (COLOR.r); the leaves on it carry the value of the twig they sit on
//   3. the free edge of each leaf card trembles a little (COLOR.a)
// The weights come with the models (THE_VEIL_ASSETS_V2/02_Town/Source_Scripts/trees.py). Models without them (grass, weeds) only bend: `limbs` = 0.
// `veil_wind` (a global) is 1 on a normal evening and rises after the Veil comes. The same gusts run through the grass (grass.gdshader).
global uniform float veil_wind;
uniform sampler2D albedo_tex : source_color, FILTER_HINT, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform float height = 8.0;          // the model's height (m): what "the top" is
uniform float bend = 0.028;          // how far the top goes, as a fraction of the height, at wind 1
uniform float limbs = 1.0;           // 1: the model carries the weights described above
uniform bool scissor = false;

const vec2 wind_way = vec2(0.86, 0.51);

// 0 .. 1.4: how hard it blows at a place now
float gust_at(vec2 p) {
	float along = dot(p, wind_way);
	float across = dot(p, vec2(-wind_way.y, wind_way.x));
	float a = sin(along * 0.055 - TIME * 0.62 + sin(across * 0.031) * 1.4);
	float b = sin(along * 0.13 - TIME * 1.13 + across * 0.05);
	return 0.62 + 0.42 * a + 0.22 * b * (0.6 + 0.4 * a);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float ph = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;       // every tree its own
	float gust = gust_at(origin.xz);
	float w = veil_wind * clamp(MODEL_MATRIX[1].y / length(MODEL_MATRIX[1].xyz) * 1.6 - 0.5, 0.0, 1.0);    // (a tree that lies on the ground lies still)
	float up = clamp(VERTEX.y / height, 0.0, 1.2);
	float slow = 2.6 / sqrt(max(height, 0.6) * 0.32);                                          // a tall tree swings slower
	float swing = sin(TIME * slow + ph) * 0.42 + sin(TIME * slow * 1.73 + ph * 2.1) * 0.13;
	float reach = height * bend * w * pow(up, 1.7);
	vec2 lean = wind_way * reach * gust * (0.8 + swing) + vec2(-wind_way.y, wind_way.x) * reach * sin(TIME * slow * 0.83 + ph * 1.7) * 0.28 * gust;
	vec3 go = vec3(lean.x, -dot(lean, lean) * 0.5 / max(VERTEX.y, 0.5), lean.y);               // (it bends, it does not grow longer)
	if (limbs > 0.5) {
		float r = COLOR.r * COLOR.r;
		float beat = COLOR.g * 6.2831 + ph;
		float nod = sin(TIME * (1.55 + COLOR.g * 0.7) + beat) * 0.6 + sin(TIME * (2.9 + COLOR.g) + beat * 1.9) * 0.25;
		float far = height * 0.0105 * w * gust;
		go.y += r * far * nod;
		go.xz += wind_way * r * far * (0.55 + 0.75 * sin(TIME * (1.2 + COLOR.g * 0.5) + beat * 1.3));
		float edge = COLOR.a * 0.018 * (0.5 + gust) * min(w, 1.8);
		float own = dot(VERTEX, vec3(2.1, 1.3, 1.7)) + ph;
		go += vec3(sin(TIME * 5.3 + own), sin(TIME * 4.1 + own * 1.4) * 0.6, sin(TIME * 4.7 + own * 0.8)) * edge;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * go;                                                 // the wind blows one way, whichever way a tree is turned
	UV *= uv_scale;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	if (limbs > 0.5 && !FRONT_FACING) NORMAL = -NORMAL;       // a leaf card is lit by where it is in the crown, not by which side is seen
	if (scissor) {
		// far off, the small mip levels average the gaps away and the crown would thin out: what is left counts for more
		vec2 t = UV * vec2(textureSize(albedo_tex, 0));
		vec2 dx = dFdx(t);
		vec2 dy = dFdy(t);
		float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy)) + 0.0001));
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		ALPHA = c.a * (1.0 + lod * 0.32);
	}
}
