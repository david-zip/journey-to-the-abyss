shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float fade_depth = 180.0;
// Match water_sky.gdshader above the horizon so the faded plane has no edge.
uniform vec3 up_color : source_color = vec3(0.045, 0.095, 0.132);
uniform vec3 level_color : source_color = vec3(0.024, 0.054, 0.078);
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
	vec3 to_surface = world_position - CAMERA_POSITION_WORLD;
	float distance_to = length(to_surface);
	float rise = to_surface.y / max(distance_to, 0.001);
	// Brightness follows depth, so the front window can still find it at a low angle.
	float depth_fade = pow(1.0 - clamp((to_surface.y - 8.0) / (fade_depth - 8.0), 0.0, 1.0), 1.6);
	float horizon_fade = smoothstep(0.02, 0.30, rise);
	vec3 water = mix(level_color, up_color, smoothstep(0.0, 0.7, rise));
	// Ripple detail dies with distance before the broad glow does.
	vec3 moonlight = vec3(0.070, 0.129, 0.178) + glint * exp(-distance_to * 0.012) * vec3(0.27, 0.40, 0.50);
	ALBEDO = mix(water, moonlight, depth_fade * horizon_fade);
}
