shader_type spatial;
// Soft placeholder growth: kelp, coral, grass. Colour is vertex tint times instance
// colour. UV.x is how far up the plant a vertex is, which sets how much it sways.
render_mode ambient_light_disabled, cull_disabled;

// World to sub space. Growth has no collision, so it is cut away inside the hull.
uniform mat4 to_sub;
uniform bool clip_to_sub = false;

varying vec3 in_sub;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lean = UV.x * UV.x * UV.y;
	VERTEX.x += sin(TIME * 0.5 + world.z * 0.17 + world.x * 0.11) * lean;
	VERTEX.z += cos(TIME * 0.37 + world.x * 0.13) * lean * 0.7;
	in_sub = (to_sub * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	if (clip_to_sub && all(lessThan(abs(in_sub), vec3(1.55, 1.45, 3.0)))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	BACKLIGHT = COLOR.rgb * 0.4;
}
