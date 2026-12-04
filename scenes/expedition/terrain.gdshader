shader_type spatial;
// Shared ground and rock surface for the expedition blockout. Like the other exterior
// materials it takes no ambient light, which belongs to the cabin.
render_mode ambient_light_disabled, cull_disabled;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Grain on the ground, or along the face of a wall.
	vec2 face = abs(world_normal.y) > 0.6 ? world_position.xz
		: vec2(world_position.x + world_position.z, world_position.y);
	float grain = noise(face * 1.7) * 0.5 + noise(face * 0.31) * 0.5;
	vec3 albedo = COLOR.rgb * (0.72 + 0.56 * grain);
	// Rock strata on steep faces.
	if (abs(world_normal.y) < 0.5) {
		albedo *= 0.85 + 0.3 * step(0.5, noise(vec2(world_position.y * 0.45, 0.0)));
	}
	// Sand ripples: crests about 3 m apart, bent by noise.
	float strength = COLOR.a * clamp(world_normal.y * 2.0 - 1.0, 0.0, 1.0);
	vec2 direction = vec2(0.82, 0.57);
	float phase = dot(world_position.xz, direction) * 2.1 + noise(world_position.xz * 0.12) * 7.0;
	vec3 normal = world_normal;
	normal.xz -= direction * cos(phase) * 0.55 * strength;
	// Cave walls and cliff sheets are single triangles, seen from either side.
	if (!FRONT_FACING) {
		normal = -normal;
	}
	albedo *= 1.0 + 0.2 * sin(phase) * strength;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normal), 0.0)).xyz);
	ALBEDO = albedo;
	ROUGHNESS = 0.96;
}
