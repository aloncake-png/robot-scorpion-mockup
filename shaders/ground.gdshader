// The ground. Flat floors in their own colour, slopes as stone steps.
shader_type spatial;
varying vec3 v_at; varying float v_flat;
void vertex() { v_at = VERTEX; v_flat = NORMAL.y; }
void fragment() {
	vec3 c = COLOR.rgb;
	float n = fract(sin(dot(floor(v_at.xz * 0.5), vec2(12.99, 78.23))) * 43758.5);
	if (v_flat < 0.97 && v_at.y > -1.0) c = mix(vec3(0.17, 0.155, 0.13), vec3(0.08, 0.075, 0.07), step(0.62, fract(v_at.y / 1.5)));
	ALBEDO = c * (0.88 + 0.24 * n); ROUGHNESS = 1.0;
}
