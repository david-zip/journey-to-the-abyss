shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float fade_depth = 180.0;
uniform vec4 water_color : source_color = vec4(0.024, 0.064, 0.094, 1.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	p += vec2(sin(p.y * 0.31 + TIME * 0.40), sin(p.x * 0.29 - TIME * 0.27)) * 1.15;
	float swell = sin(dot(p, vec2(1.1, 0.74)) + TIME * 0.72);
	float chop = sin(dot(p, vec2(-1.8, 2.3)) - TIME * 1.04 + swell * 1.1);
	float ripple = sin(dot(p, vec2(3.8, -2.8)) + TIME * 0.95 + chop * 0.8);
	float glint = pow(max(0.0, (swell + 0.55 * chop + 0.28 * ripple) / 1.83), 2.6);
	float depth_fade = 1.0 - smoothstep(8.0, fade_depth, world_position.y - CAMERA_POSITION_WORLD.y);
	float distance_fade = exp(-length(world_position - CAMERA_POSITION_WORLD) * 0.016);
	vec3 moonlight = vec3(0.070, 0.129, 0.178) + glint * vec3(0.27, 0.40, 0.50);
	ALBEDO = mix(water_color.rgb, moonlight, depth_fade * distance_fade);
}
