// One tiny person. INSTANCE_CUSTOM = speed x, speed z, start time, squashed. COLOR.rgb = shirt, COLOR.a = hair number.
shader_type spatial;
render_mode world_vertex_coords;
global uniform float game_time;
varying float v_h;
varying flat vec4 v_col;
varying flat float v_flat;
varying flat float v_seed;
void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	vec3 p = VERTEX - org;
	v_h = p.y; v_col = COLOR; v_flat = step(abs(INSTANCE_CUSTOM.w - 1.0), 0.01); float climb = INSTANCE_CUSTOM.w > 50.0 ? INSTANCE_CUSTOM.w - 100.0 : 0.0;
	v_seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	if (v_flat > 0.5) {
		p.y = p.y * 0.05 + 0.06; p.xz *= 2.1;
	} else {
		float t = clamp(game_time - INSTANCE_CUSTOM.z, 0.0, 2.0);
		vec2 v = INSTANCE_CUSTOM.xy;
		float pace = length(v);
		float beat = game_time * (5.0 + pace * 0.9) + v_seed * 20.0;
		p.xz += normalize(v + vec2(0.0001)) * p.y * clamp(pace * 0.03, 0.0, 0.35);
		p += vec3(v.x, climb, v.y) * t;
		p.y += abs(sin(beat)) * clamp(pace * 0.06, 0.0, 0.7);
	}
	VERTEX = org + p;
}
void fragment() {
	vec3 hairs[5] = vec3[](vec3(0.05,0.03,0.02), vec3(0.8,0.55,0.15), vec3(0.45,0.12,0.03), vec3(0.25,0.12,0.05), vec3(0.9,0.2,0.5));
	vec3 pants[4] = vec3[](vec3(0.06,0.1,0.3), vec3(0.03), vec3(0.35,0.28,0.18), vec3(0.2));
	vec3 c = pow(v_col.rgb, vec3(2.2));
	if (v_h > 2.05) c = hairs[int(v_col.a * 4.99)];
	else if (v_h > 1.6) c = mix(vec3(0.85,0.55,0.38), vec3(0.28,0.14,0.08), step(0.65, v_seed));
	else if (v_h < 0.8) c = pants[int(fract(v_seed * 9.7) * 3.99)];
	if (v_flat > 0.5) c = mix(c, vec3(0.5, 0.02, 0.02), 0.55);
	ALBEDO = c; EMISSION = c * 0.45; ROUGHNESS = 0.8;
}
