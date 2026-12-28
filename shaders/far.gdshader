// A whole building as one box, seen from far away. COLOR.r = share of lit windows.
shader_type spatial;
render_mode world_vertex_coords;
varying vec3 v_l; varying vec3 v_s; varying flat float v_seed; varying flat float v_lit;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 r = VERTEX - o;
	v_s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); v_l = r + v_s * 0.5;
	v_seed = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453); v_lit = COLOR.r;
}
void fragment() {
	vec3 a = abs(v_l / v_s - 0.5); vec3 c = vec3(0.38, 0.38, 0.40); vec3 glow = vec3(0.0);
	if (a.y < 0.499) {
		vec2 p = vec2(a.x > a.z ? v_l.z : v_l.x, v_l.y) / vec2(2.0, 3.5); vec2 w = abs(fract(p) - vec2(0.5, 0.54));
		float h = fract(sin(dot(floor(p) + v_seed * 91.0 + (a.x > a.z ? 7.0 : 0.0), vec2(12.99, 78.23))) * 43758.5);
		if (w.x < 0.27 && w.y < 0.24) { c = vec3(0.03, 0.04, 0.06); if (h < v_lit) glow = mix(vec3(1.0, 0.62, 0.26), vec3(0.85, 0.9, 1.0), step(0.8, fract(h * 17.0))) * 1.35; }
	} else c = vec3(0.14);
	ALBEDO = c; EMISSION = glow; ROUGHNESS = 0.9;
}
