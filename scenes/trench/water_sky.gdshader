shader_type sky;

// Open water around the sub. dive.gd drives the colours with depth.
uniform vec3 up_color : source_color = vec3(0.045, 0.095, 0.132);
uniform vec3 level_color : source_color = vec3(0.024, 0.054, 0.078);
uniform vec3 down_color : source_color = vec3(0.007, 0.017, 0.026);

void sky() {
	vec3 water = mix(level_color, up_color, smoothstep(0.0, 0.7, EYEDIR.y));
	COLOR = mix(water, down_color, smoothstep(0.0, 0.35, -EYEDIR.y));
}
