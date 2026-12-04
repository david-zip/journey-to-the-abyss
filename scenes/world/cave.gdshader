shader_type spatial;
// Cavern rock. Like the other exterior materials it takes no ambient light.
// Vertex alpha marks ceilings, so the overview can lift the roof off.
render_mode ambient_light_disabled, cull_disabled;

uniform bool roof_off = false;

varying vec3 world_position;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x), mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x), mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (roof_off && COLOR.a > 0.5) {
		discard;
	}
	float grain = noise(world_position * 1.4) * 0.5 + noise(world_position * 0.35) * 0.5;
	ALBEDO = COLOR.rgb * (0.65 + 0.7 * grain);
	ROUGHNESS = 0.9;
}
