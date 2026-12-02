class_name MarineSnow
extends CPUParticles3D
## Sparse motes that hang in the water ahead of the glass. Only light shows them,
## and they slide upward as the sub sinks past.


func _init() -> void:
	name = "MarineSnow"
	amount = 130
	lifetime = 7.0
	preprocess = 7.0
	local_coords = false
	position = Vector3(0.0, -2.0, -10.0)
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(3.5, 5.0, 6.0)
	direction = Vector3.UP
	spread = 180.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.02
	initial_velocity_max = 0.07
	scale_amount_min = 0.5
	scale_amount_max = 1.4
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.74, 0.82, 0.78)
	material.disable_ambient_light = true
	# Additive, so a mote with no light on it adds nothing and never shows as a dark speck.
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Motes the hull runs into must not appear inside the unlit side of the cabin.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 3.0
	material.distance_fade_max_distance = 4.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.042, 0.042)
	quad.material = material
	mesh = quad
