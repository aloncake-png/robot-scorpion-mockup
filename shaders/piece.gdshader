// Every box in the city. Standing until its start time comes, then it flies by formula and lies still.
// INSTANCE_CUSTOM = start speed xyz, start time (0 = standing). COLOR.rgb = colour, COLOR.a = kind + landing height / 10.
// kinds: 7 painted wall (landmarks), 0 plain, 1 wall, 2 wall with lit window, 3 wall with dark window, 4 floor, 5 roof, 6 glowing
shader_type spatial;
render_mode world_vertex_coords, cull_back;
global uniform float game_time;
instance uniform float ground = 0.0; // height of the block it falls on
global uniform vec3 hero_pos;
global uniform vec3 eye_pos;
varying vec3 v_local;
varying vec3 v_size;
varying flat vec4 v_col;
varying flat float v_seed;
varying flat float v_fallen;
varying vec3 v_world;
const float G = 22.0;

mat3 turn(vec3 a, float r) {
	float s = sin(r); float c = cos(r); float o = 1.0 - c;
	return mat3(vec3(o*a.x*a.x+c, o*a.x*a.y+a.z*s, o*a.z*a.x-a.y*s),
		vec3(o*a.x*a.y-a.z*s, o*a.y*a.y+c, o*a.y*a.z+a.x*s),
		vec3(o*a.z*a.x+a.y*s, o*a.y*a.z-a.x*s, o*a.z*a.z+c));
}
void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	v_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 rel = VERTEX - org;
	v_local = vec3(dot(rel, MODEL_MATRIX[0].xyz), dot(rel, MODEL_MATRIX[1].xyz), dot(rel, MODEL_MATRIX[2].xyz)) / max(v_size * v_size, vec3(0.000001));
	v_col = COLOR;
	v_seed = fract(sin(COLOR.a * 1234.5 + COLOR.r * 78.233) * 43758.5453);
	v_fallen = 0.0;
	float start = INSTANCE_CUSTOM.w;
	if (start > 0.0 && game_time > start) {
		float t = game_time - start;
		vec3 v = INSTANCE_CUSTOM.xyz;
		float land = fract(COLOR.a) * 10.0;
		float h = max(org.y - ground - land, 0.0);
		float tl = (v.y + sqrt(max(v.y * v.y + 2.0 * G * h, 0.0))) / G;
		float tt = min(t, tl);
		vec3 move = v * tt - vec3(0.0, 0.5 * G * tt * tt, 0.0);
		move.xz += v.xz * 0.18 * (1.0 - exp(-max(t - tl, 0.0) * 5.0));
		vec3 axis = normalize(vec3(v_seed - 0.5, 0.25, fract(v_seed * 7.3) - 0.5));
		mat3 r = turn(axis, tt * mix(1.0, 4.5, fract(v_seed * 13.1)));
		float shrink = mix(1.0, 0.72, clamp((t - tl) * 2.0, 0.0, 1.0));
		VERTEX = org + move + r * (VERTEX - org) * shrink;
		NORMAL = r * NORMAL;
		v_fallen = clamp(t * 1.5, 0.0, 1.0);
	}
	v_world = VERTEX;
}
void fragment() {
	/*SEE*/ // see through whatever stands between the camera and the scorpion
	vec3 line = hero_pos - eye_pos;
	float along = dot(v_world - eye_pos, line) / dot(line, line);
	if (along < 0.86) {
		float off = distance(v_world, eye_pos + line * along);
		float keep = smoothstep(7.0, 15.0, off);
		if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > keep) discard;
	}
	/*END*/ vec3 a = abs(v_local);
	int kind = int(floor(v_col.a + 0.0001));
	vec3 inside = pow(v_col.rgb, vec3(2.2));
	float shade = 0.34 + 0.12 * v_seed;
	vec3 gray = vec3(shade, shade * 1.0, shade * 1.05);
	vec3 brick = vec3(0.30, 0.105, 0.06) * (0.8 + 0.4 * v_seed);
	vec3 c = inside; vec3 glow = vec3(0.0);
	bool face_z = a.z > a.x && a.z > a.y;
	bool face_y = a.y > 0.497;
	if (kind >= 1 && kind <= 3) {
		if (!face_z) c = brick;
		else {
			bool outer = v_local.z > 0.0;
			c = outer ? gray : inside;
			if (kind >= 2 && a.x < 0.27 && v_local.y > -0.2 && v_local.y < 0.28) {
				c = vec3(0.03, 0.04, 0.06);
				bool bar = abs(v_local.x) < 0.02 || abs(v_local.y - 0.04) < 0.015;
				if (kind == 2 && !bar) glow = mix(vec3(1.0, 0.62, 0.26), vec3(0.85, 0.9, 1.0), step(0.8, v_seed)) * (outer ? 1.5 : 0.5) * (1.0 - v_fallen);
				if (bar) c = vec3(0.5);
			}
		}
	} else if (kind == 4) {
		c = (a.y > 0.49 && v_local.y > 0.0) ? inside : gray * 0.8;
	} else if (kind == 5) {
		float row = step(0.5, fract(v_local.z * v_size.z * 0.9));
		c = inside * (0.75 + 0.25 * row);
	} else if (kind == 7) {
		c = face_z ? inside : inside * 0.5; glow = c * (v_local.z > 0.0 ? 0.30 : 0.12) * (1.0 - v_fallen);
	} else if (kind == 6) {
		glow = inside * 2.2 * (1.0 - v_fallen);
	}
	// rooms glow a little by themselves, so an opened building reads from far away
	if (kind == 0 || kind == 4 || (kind >= 1 && kind <= 3 && v_local.z < 0.0)) glow += c * 0.32 * (1.0 - v_fallen * 0.85);
	ALBEDO = c; ROUGHNESS = 0.9; EMISSION = glow;
}
