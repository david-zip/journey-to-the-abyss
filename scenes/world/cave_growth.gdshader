shader_type spatial;
// Glowing cave life. Vertex alpha is how brightly a part glows; the instance colour is
// its hue. INSTANCE_CUSTOM.x is how strongly an artifact has hold of it, .y its phase,
// .z how freely it sways, .w is 1 for the half-living hybrids.
// The headlight still picks it out, and it fades into the water like the rock.
render_mode ambient_light_disabled, cull_disabled;

// World to sub space. Growth has no collision, so it is cut away inside the hull.
uniform mat4 to_sub;
uniform bool clip_to_sub = true;
// The rise and fall of the writing, from WorldRuins.
uniform float breath = 0.45;

varying vec3 in_sub;
varying float pulse;
varying float flesh;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float strength = INSTANCE_CUSTOM.x;
	float phase = INSTANCE_CUSTOM.y * 6.283;
	// Free life drifts gently on its own; what the stones hold moves as one.
	float own = 0.78 + 0.22 * sin(TIME * 0.6 + phase);
	pulse = mix(own, 0.1 + breath * 1.3, clamp(strength * 1.4, 0.0, 1.0));
	float lean = VERTEX.y * VERTEX.y * 0.03 * INSTANCE_CUSTOM.z;
	VERTEX.x += sin(TIME * 0.45 + phase + world.z * 0.2) * lean;
	VERTEX.z += cos(TIME * 0.33 + phase + world.x * 0.2) * lean;
	flesh = INSTANCE_CUSTOM.w;
	if (flesh > 0.5) {
		// A laboured, uneven breath, and now and then a spasm that goes nowhere.
		float breathing = sin(TIME * 0.9 + phase) * max(sin(TIME * 0.23 + phase * 3.0), 0.0);
		VERTEX.xz *= 1.0 + 0.07 * breathing * smoothstep(0.1, 0.7, VERTEX.y);
		float fit = smoothstep(0.75, 0.95, sin(TIME * 0.71 + phase * 5.0) * sin(TIME * 1.13 + phase));
		VERTEX.x += sin(TIME * 31.0 + VERTEX.y * 9.0) * 0.035 * fit * VERTEX.y;
		VERTEX.z += cos(TIME * 27.0 + VERTEX.x * 7.0) * 0.025 * fit * VERTEX.y;
		// The light in them fails and returns.
		pulse = 0.35 + 0.65 * max(sin(TIME * 0.5 + phase), 0.0) + fit * 0.8;
	}
	in_sub = (to_sub * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	if (clip_to_sub && all(lessThan(abs(in_sub), vec3(1.55, 1.45, 3.0)))) {
		discard;
	}
	ALBEDO = COLOR.rgb * mix(0.18, 0.5, flesh);
	// Skin has a faint sickly light of its own; only the eyes and sacs really shine.
	float glow = mix(COLOR.a, max(COLOR.a - 0.5, 0.0) * 2.0 + 0.09, flesh);
	EMISSION = COLOR.rgb * glow * pulse * 1.1;
	ROUGHNESS = 0.7;
}
