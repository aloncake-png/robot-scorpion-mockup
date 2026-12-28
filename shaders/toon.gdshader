// The scorpion's look, after the spider tank: three flat tones, one highlight, a cool rim. Its own key light, so it reads at night.
shader_type spatial;
render_mode unshaded;
uniform vec3 paint : source_color = vec3(0.8);
uniform float glow = 0.0;
varying vec3 wn;
varying vec3 wp;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(wn);
	vec3 key = normalize(vec3(-0.45, 0.8, 0.42));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float l = dot(n, key);
	vec3 tone = l > 0.42 ? vec3(1.0) : (l > 0.02 ? vec3(0.60, 0.60, 0.70) : vec3(0.27, 0.29, 0.44));
	float spec = step(0.988, dot(n, normalize(key + v))) * 0.22;
	float rim = step(0.74, 1.0 - max(dot(n, v), 0.0)) * step(-0.2, n.y);
	vec3 c = paint * tone + spec + rim * vec3(0.10, 0.17, 0.34);
	ALBEDO = mix(c, paint * 3.2, glow);
}
