shader_type spatial;
// Kelp, undergrowth and plume growth on the upper shelf. Vertex colour is the tint.
// UV.x runs across a blade (-1 to 1) and UV.y along it; solid parts leave both at 0.
render_mode ambient_light_disabled, cull_disabled;

uniform float sway = 1.0;
uniform float self_light = 0.0;
// World to sub space. Growth has no collision, so it is cut away inside the hull.
uniform mat4 to_sub;
uniform bool clip_to_sub = false;

varying vec3 in_sub;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lean = pow(max(VERTEX.y, 0.0) / 24.0, 1.6) * sway;
	VERTEX.x += sin(TIME * 0.45 + world.z * 0.15 + world.y * 0.19) * lean * 1.3;
	VERTEX.z += cos(TIME * 0.33 + world.x * 0.13 + world.y * 0.11) * lean * 0.9;
	in_sub = (to_sub * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	if (clip_to_sub && all(lessThan(abs(in_sub), vec3(1.55, 1.45, 3.0)))) {
		discard;
	}
	vec3 albedo = COLOR.rgb;
	if (abs(UV.x) > 0.001) {
		// Ragged edges and the odd hole, with a pale midrib and darker blotches.
		vec2 spot = vec2(UV.x * 3.0, UV.y * 11.0);
		float grain = hash(floor(spot));
		float hole = length(fract(spot) - 0.5);
		if ((grain > 0.9 && hole < 0.36) || abs(UV.x) > 0.84 + 0.16 * sin(UV.y * 37.0)) {
			discard;
		}
		albedo *= 0.8 + 0.3 * hash(floor(spot * 2.3));
		albedo *= 1.0 + 0.45 * smoothstep(0.16, 0.0, abs(UV.x));
	}
	ALBEDO = albedo;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	BACKLIGHT = albedo * 0.5;
	EMISSION = albedo * self_light;
}
