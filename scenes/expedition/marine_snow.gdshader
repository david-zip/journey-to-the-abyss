shader_type spatial;
// Drifting specks that stay around the camera. Each vertex of a speck carries the same
// home point; UV is its corner. The headlight picks them out of the dark.
render_mode ambient_light_disabled, cull_disabled, world_vertex_coords, shadows_disabled;

uniform float box = 36.0;
uniform float presence = 0.0;
uniform mat4 to_sub;
uniform bool clip_to_sub = false;

varying vec3 in_sub;

void vertex() {
	vec3 home = VERTEX;
	home.y -= TIME * 0.11;
	home.x += sin(TIME * 0.21 + home.y * 1.7) * 0.25;
	vec3 centre = CAMERA_POSITION_WORLD + mod(home - CAMERA_POSITION_WORLD + box * 0.5, box) - box * 0.5;
	in_sub = (to_sub * vec4(centre, 1.0)).xyz;
	float size = 0.032 * step(UV2.x, presence);
	VERTEX = centre + (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * size;
	NORMAL = INV_VIEW_MATRIX[2].xyz;
}

void fragment() {
	if (dot(UV, UV) > 1.0 || (clip_to_sub && all(lessThan(abs(in_sub), vec3(1.7, 1.6, 3.2))))) {
		discard;
	}
	ALBEDO = vec3(0.62, 0.68, 0.55);
	EMISSION = vec3(0.07, 0.13, 0.10);
}
