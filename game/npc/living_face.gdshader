shader_type spatial;
// THE VEIL - a face that moves: the front of the person's own head once more, a hair in front of it, showing their own face (make_face_maps.py: seen flat from ahead) bent by the brows, the lids and the mouth.
// Where nothing is moved nothing is drawn: there one sees the model as it is. The same sums stand in the tool's preview. UV: the place in the picture (y down), UV2.x: how far back it lies.
render_mode cull_back, depth_draw_opaque;
uniform sampler2D face_map : source_color, filter_nearest, repeat_disable;
uniform vec4 eye_l; uniform vec4 eye_r;         // x, y, half width, half height
uniform vec4 brow_l; uniform vec4 brow_r;
uniform vec3 mouth;                             // x, y, half width
uniform vec3 lid_l; uniform vec3 lid_r;         // the colour of the skin under each eye (linear)
uniform float brow = 0.0;                       // up +, down -
uniform float inner = 0.0;                      // the inner ends up + (fear, sorrow), down - (anger)
uniform float lid = 0.0;                        // 0 open .. 1 shut
uniform float open = 0.0;                       // the mouth
uniform float corner = 0.0;                     // its corners up + / down -

float seg(float y, float a, float b, float sa, float sb) { return sa + (sb - sa) * (y - a) / max(b - a, 0.00001); }

float brow_shift(float x, float y, vec4 e, vec4 b, float side) {
	float dx = x - b.x;
	if (abs(dx) >= b.z * 1.35) return y;
	float t = clamp(dx / b.z * side, -1.2, 1.2);
	float off = -(brow * 0.016 + inner * 0.013 * t) * (1.0 - smoothstep(b.z, b.z * 1.35, abs(dx)));
	float top = b.y - b.w * 1.1;
	float bot = min(b.y + b.w * 1.1, e.y - e.w * 0.75);
	float fa = top - 0.045;
	float fb = e.y + e.w * 0.2;
	float lo = min(bot + off, fb - 0.004);
	if (y <= fa || y >= fb) return y;
	if (y < top + off) return seg(y, fa, top + off, fa, top);
	if (y < lo) return seg(y, top + off, lo, top, bot);
	return seg(y, lo, fb, bot, fb);
}

// the lid: 0 nothing, 1 skin, 2 the lashes; `s`: how far down the lid
float lids(vec2 p, vec4 e, out float s) {
	float gx = e.z * 1.12;
	float top = e.y - e.w * 1.25;
	float q = (p.x - e.x) / gx;
	float line = top + (e.w * 2.65 - e.w * 0.30 * q * q) * lid;
	s = clamp((p.y - top) / max(line - top, 0.0001), 0.0, 1.0);
	if (lid <= 0.01 || abs(q) >= 1.0 || p.y <= top || p.y >= line) return 0.0;
	return p.y > line - 0.0065 ? 2.0 : 1.0;
}

void fragment() {
	vec2 p = UV;
	float here = texture(face_map, p).a;
	if (here < 0.004 || UV2.x < here - 0.035) discard;            // behind what is seen from ahead (skin under a lock of hair): left alone
	float sy = brow_shift(p.x, p.y, eye_l, brow_l, 1.0);
	sy = brow_shift(p.x, sy, eye_r, brow_r, -1.0);
	// the mouth: the line of the lips parts, the chin gives way below it
	float mu = (p.x - mouth.x) / mouth.z;
	float h = open * 0.034 * sqrt(max(1.0 - mu * mu, 0.0));
	float up = h * 0.42;
	float cy = mouth.y - corner * 0.016 * pow(min(abs(mu), 1.3), 2.0) * (1.0 - smoothstep(1.0, 1.7, abs(mu)));
	float d = p.y - cy;
	float bend = mouth.y - cy;
	bool within = h > 0.0015 && d > -up && d < h;
	if (abs(mu) < 1.75) {
		float f = 0.075; float g = 0.045;
		if (d >= h && d < f - bend * -1.0) sy = mouth.y + (d - h) / (f + bend - h) * f;
		else if (d < -up && d > -g + bend) sy = mouth.y - (-d - up) / (g - bend - up) * g;
	}
	vec3 col;
	float s;
	float l = lids(p, eye_l, s);
	vec3 skin = lid_l;
	if (l == 0.0) { l = lids(p, eye_r, s); skin = lid_r; }
	if (within) {
		float v = (d + up) / max(up + h, 0.0001);
		col = (v < 0.27 && h > 0.008) ? vec3(0.62, 0.57, 0.48) : (v > 0.72 ? vec3(0.137, 0.023, 0.021) : vec3(0.019, 0.004, 0.004));
	} else if (l > 1.5) {
		col = skin * 0.07;
	} else if (l > 0.5) {
		col = skin * (0.80 + 0.13 * s);
	} else {
		if (abs(sy - p.y) < 0.0008) discard;
		vec4 c = texture(face_map, vec2(p.x, sy));
		if (c.a < 0.004) discard;
		col = c.rgb;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
