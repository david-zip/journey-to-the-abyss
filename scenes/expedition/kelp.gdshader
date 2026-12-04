shader_type spatial;
// Soft growth that sways slowly. The sway is drawn only.
render_mode ambient_light_disabled, cull_disabled;

uniform vec3 base_color : source_color = vec3(0.13, 0.24, 0.12);
uniform vec3 tip_color : source_color = vec3(0.33, 0.42, 0.16);

// World to sub space. Growth has no collision, so it is cut away inside the hull.
uniform mat4 to_sub;
uniform bool clip_to_sub = false;

varying float height;
varying vec3 in_sub;

void vertex() {
	height = VERTEX.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lean = height * height;
	VERTEX.x += sin(TIME * 0.5 + world.z * 0.17 + world.x * 0.11) * lean * 1.1;
	VERTEX.z += cos(TIME * 0.37 + world.x * 0.13) * lean * 0.7;
	in_sub = (to_sub * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	if (clip_to_sub && all(lessThan(abs(in_sub), vec3(1.55, 1.45, 3.0)))) {
		discard;
	}
	ALBEDO = mix(base_color, tip_color, height);
	ROUGHNESS = 0.9;
	// A little light through the blade keeps its far side from going flat black.
	BACKLIGHT = ALBEDO * 0.4;
}
