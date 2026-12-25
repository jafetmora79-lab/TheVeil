shader_type spatial;
// THE VEIL - a face that moves: the front of the person's own head once more, a hair in front of it, showing their own face (make_face_maps.py: seen flat from ahead) bent by the lids and the mouth, with
// eyebrows painted anew that lie on it and move as one piece.
// Where nothing is moved nothing is drawn: there one sees the model as it is. The same sums stand in the tool's preview. UV: the place in the picture (y down), UV2.x: how far back it lies.
render_mode cull_back, depth_draw_opaque;
uniform sampler2D face_map : source_color, filter_nearest, repeat_disable;
uniform sampler2D brow_map : filter_linear, repeat_disable;     // r: the eyebrows, g: their light and dark, b: 0.5 the model's own brow stood here (skin is drawn over it), 1 hair hangs in front
uniform vec3 brow_l_colour : source_color; uniform vec3 brow_r_colour : source_color;
uniform vec4 eye_l; uniform vec4 eye_r;         // x, y, half width, half height
uniform vec4 brow_l; uniform vec4 brow_r;
uniform vec3 mouth;                             // x, y, half width
uniform float brow = 0.0;                       // up +, down -
uniform float inner = 0.0;                      // the inner ends up + (fear, sorrow), down - (anger)
uniform float lid = 0.0;                        // 0 open .. 1 shut
uniform float open = 0.0;                       // the mouth
uniform float corner = 0.0;                     // its corners up + / down -

// an eyebrow, as one piece: how much of it covers this spot, and how light it is there
vec2 stroke(vec2 p, vec4 b, float side) {
	float t = inner * 0.24 * side;
	vec2 d = p - b.xy - vec2(0.0, -brow * 0.015);
	vec2 q = b.xy + vec2(cos(t) * d.x - sin(t) * d.y, sin(t) * d.x + cos(t) * d.y);
	if (abs(q.x - b.x) > b.z * 1.5 || abs(q.y - b.y) > b.w * 3.0) return vec2(0.0);
	return texture(brow_map, q).rg;
}

// the lid: 0 nothing, 1 skin, 2 the lashes; `s`: how far down the lid
float lids(vec2 p, vec4 e, out float s) {
	float gx = e.z * 1.12;
	float q = (p.x - e.x) / gx;
	float top = e.y - e.w * (1.35 - 0.55 * q * q);
	float line = top + (e.y + e.w * (1.40 - 0.30 * q * q) - top) * lid;
	s = clamp((p.y - top) / max(line - top, 0.0001), 0.0, 1.0);
	if (lid <= 0.01 || abs(q) >= 1.0 || p.y <= top || p.y >= line) return 0.0;
	return p.y > line - 0.0065 ? 2.0 : 1.0;
}

// the skin a lid is made of: their own, from right under the eye
vec3 under(vec2 p, vec4 e) {
	float x = e.x + clamp(p.x - e.x, -e.z * 0.7, e.z * 0.7);
	float y = e.y + e.w * 2.3;
	return (texture(face_map, vec2(x, y)).rgb + texture(face_map, vec2(x, y + 0.006)).rgb + texture(face_map, vec2(e.x, y + 0.003)).rgb) / 3.0;
}

void fragment() {
	vec2 p = UV;
	float here = texture(face_map, p).a;
	if (here < 0.004 || UV2.x < here - 0.035) discard;            // behind what is seen from ahead (skin under a lock of hair): left alone
	float was = texture(brow_map, p).b;
	if (was > 0.75) discard;
	float sy = p.y;
	vec2 bl = stroke(p, brow_l, 1.0);
	vec2 br = stroke(p, brow_r, -1.0);
	float hairs = max(bl.x, br.x);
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
	vec4 e = eye_l;
	if (l == 0.0) { l = lids(p, eye_r, s); e = eye_r; }
	vec3 skin = l > 0.0 ? under(p, e) : vec3(0.0);
	if (within) {
		float v = (d + up) / max(up + h, 0.0001);
		col = (v < 0.27 && h > 0.008) ? vec3(0.62, 0.57, 0.48) : (v > 0.72 ? vec3(0.137, 0.023, 0.021) : vec3(0.019, 0.004, 0.004));
	} else if (l > 1.5) {
		col = skin * 0.07;
	} else if (l > 0.5) {
		col = skin * (0.74 + 0.20 * s);
	} else {
		if (abs(sy - p.y) < 0.0008 && was < 0.12 && hairs < 0.05) discard;
		vec4 c = texture(face_map, vec2(p.x, sy));
		if (c.a < 0.004) discard;
		col = c.rgb;
	}
	if (!within) col = mix(col, (bl.x > br.x ? brow_l_colour * bl.y : brow_r_colour * br.y) * 1.75, smoothstep(0.15, 0.75, hairs));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
