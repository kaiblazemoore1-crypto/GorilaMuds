extends Node3D

const WorldButtonScript = preload("res://scripts/world_button.gd")
const SoundBoardScript = preload("res://scripts/soundboard.gd")

const WORLD_MASK := 1
const HAND_CONTACT_RADIUS := 0.145
const MAX_HAND_PUSH_PER_TICK := 0.18
const MAX_PLAYER_SPEED := 8.5
const GRAVITY := 9.8
const THUMBSTICK_SPEED := 3.8

var xr_origin: XROrigin3D
var xr_camera: XRCamera3D
var left_controller: XRController3D
var right_controller: XRController3D
var right_ray: RayCast3D
var soundboard: Node3D
var audio_player: AudioStreamPlayer
var xr_active := false
var mods_open := false
var trigger_was_down := false
var info_label: Label3D

# Arm-swing movement state. Hand history is stored in world space and corrected
# by the exact amount the rig moves each physics frame to prevent jitter.
var hand_contact_shape: SphereShape3D
var previous_hand_world: Dictionary = {"left": Vector3.ZERO, "right": Vector3.ZERO}
var hand_history_valid: Dictionary = {"left": false, "right": false}
var hand_touching: Dictionary = {"left": false, "right": false}
var locomotion_velocity := Vector3.ZERO

# First-person avatar visuals: torso, shoulders, long arms and tracked palms.
var avatar_torso: MeshInstance3D
var avatar_chest: MeshInstance3D
var avatar_left_shoulder: MeshInstance3D
var avatar_right_shoulder: MeshInstance3D
var avatar_left_arm: MeshInstance3D
var avatar_right_arm: MeshInstance3D

var desktop_move_speed := 3.8

func _ready() -> void:
	_setup_openxr()
	_build_world()
	_build_player()
	_build_computer()
	_build_soundboard()

func _setup_openxr() -> void:
	var openxr = XRServer.find_interface("OpenXR")
	if openxr:
		if not openxr.is_initialized():
			xr_active = openxr.initialize()
		else:
			xr_active = true
	if xr_active:
		get_viewport().use_xr = true
		XRServer.world_scale = 1.0
		print("GORILAMUDS: OpenXR initialized.")
	else:
		print("GORILAMUDS: OpenXR unavailable; desktop preview mode is active.")

func _make_material(color: Color, roughness: float = 0.92) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.39, 0.70)
	sky_material.sky_horizon_color = Color(0.63, 0.80, 0.89)
	sky_material.ground_bottom_color = Color(0.10, 0.15, 0.12)
	sky_material.ground_horizon_color = Color(0.36, 0.50, 0.34)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.82)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	_build_forest_arena()

func _build_forest_arena() -> void:
	var grass_material := _make_material(Color(0.20, 0.39, 0.22))
	var ground := StaticBody3D.new()
	ground.name = "ForestGround"
	ground.position = Vector3(0, -0.25, 0)
	var ground_mesh := MeshInstance3D.new()
	var ground_box := BoxMesh.new()
	ground_box.size = Vector3(54.0, 0.5, 54.0)
	ground_mesh.mesh = ground_box
	ground_mesh.material_override = grass_material
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = ground_box.size
	ground_collision.shape = ground_shape
	ground.add_child(ground_collision)
	add_child(ground)

	# Rolling grass banks around the outer ring make the arena feel enclosed.
	_create_mound(Vector3(-20.0, -0.35, -12.0), Vector3(6.5, 1.25, 7.0), Color(0.17, 0.34, 0.19))
	_create_mound(Vector3(20.0, -0.35, -11.0), Vector3(6.2, 1.35, 7.2), Color(0.17, 0.34, 0.19))
	_create_mound(Vector3(-19.0, -0.35, 14.0), Vector3(7.0, 1.3, 6.5), Color(0.18, 0.36, 0.20))
	_create_mound(Vector3(19.0, -0.35, 14.0), Vector3(6.7, 1.25, 7.0), Color(0.18, 0.36, 0.20))

	# Original low-poly forest perimeter. These trees are decorative/climbable
	# originals; no meshes or textures are copied from Gorilla Tag.
	var perimeter := [
		Vector3(-15, 0, -18), Vector3(-6, 0, -21), Vector3(6, 0, -21), Vector3(15, 0, -17),
		Vector3(-21, 0, -5), Vector3(21, 0, -3), Vector3(-20, 0, 12), Vector3(20, 0, 12),
		Vector3(-12, 0, 19), Vector3(0, 0, 21), Vector3(12, 0, 19)
	]
	for tree_position in perimeter:
		_create_tree(tree_position, 4.8, 0.95, false)

	# Main climbing grove: thick trunks, reachable branches and a suspended log.
	_create_tree(Vector3(-6.0, 0.0, -8.0), 6.2, 1.12, true)
	_create_tree(Vector3(6.2, 0.0, -9.2), 5.7, 1.02, true)
	_create_tree(Vector3(0.7, 0.0, -13.2), 5.3, 0.95, true)
	_create_log_between(Vector3(-4.5, 3.9, -8.0), Vector3(4.5, 4.0, -9.0), 0.19, Color(0.38, 0.24, 0.14))
	_create_log_between(Vector3(-5.5, 4.1, -7.8), Vector3(-1.8, 4.8, -12.0), 0.16, Color(0.42, 0.27, 0.15))
	_create_log_between(Vector3(5.6, 3.6, -9.0), Vector3(1.4, 4.4, -12.6), 0.16, Color(0.42, 0.27, 0.15))
	_create_log_between(Vector3(0.8, 3.7, -12.8), Vector3(0.0, 2.8, -6.2), 0.17, Color(0.40, 0.25, 0.14))

	# Boulder garden and stepping stones provide reachable hand-contact surfaces.
	_create_rock(Vector3(-4.2, 0.45, -2.8), Vector3(1.8, 1.0, 1.5), Color(0.43, 0.47, 0.46))
	_create_rock(Vector3(-2.6, 0.36, -4.0), Vector3(1.1, 0.78, 1.0), Color(0.38, 0.42, 0.42))
	_create_rock(Vector3(3.3, 0.48, -3.8), Vector3(1.7, 1.0, 1.35), Color(0.46, 0.48, 0.45))
	_create_rock(Vector3(5.0, 0.65, -5.2), Vector3(1.25, 1.3, 1.1), Color(0.39, 0.43, 0.42))
	_create_rock(Vector3(-9.0, 0.55, -10.0), Vector3(1.9, 1.15, 1.55), Color(0.42, 0.45, 0.44))
	_create_rock(Vector3(10.0, 0.58, -12.0), Vector3(2.0, 1.2, 1.65), Color(0.42, 0.45, 0.44))
	_create_rock(Vector3(-11.0, 0.32, 1.8), Vector3(1.25, 0.7, 1.0), Color(0.42, 0.45, 0.44))
	_create_rock(Vector3(12.0, 0.35, 2.0), Vector3(1.4, 0.75, 1.2), Color(0.42, 0.45, 0.44))

	# Low wooden platforms and rails make a second route through the trees.
	_create_box_prop("LowClimbingPlatform", Vector3(-8.2, 1.05, 3.0), Vector3(2.6, 0.35, 1.6), Color(0.40, 0.26, 0.15))
	_create_box_prop("RaisedClimbingPlatform", Vector3(-8.2, 2.05, 3.0), Vector3(1.8, 0.28, 1.2), Color(0.45, 0.29, 0.16))
	_create_log_between(Vector3(-9.0, 1.2, 3.0), Vector3(-11.0, 2.7, 5.0), 0.14, Color(0.38, 0.24, 0.14))
	_create_log_between(Vector3(-8.0, 2.15, 3.0), Vector3(-5.0, 3.0, 4.4), 0.14, Color(0.38, 0.24, 0.14))
	_create_tree(Vector3(10.0, 0.0, 5.5), 5.4, 0.95, true)
	_create_log_between(Vector3(10.0, 3.1, 5.5), Vector3(13.4, 3.7, 7.5), 0.16, Color(0.39, 0.25, 0.14))

	# A few small grass tufts add scale without expensive foliage meshes.
	for tuft_position in [Vector3(-2.0, 0.0, 5.0), Vector3(2.5, 0.0, 6.0), Vector3(-12.0, 0.0, -5.0), Vector3(13.0, 0.0, -5.0), Vector3(1.0, 0.0, -17.0)]:
		_create_grass_tuft(tuft_position)

func _create_tree(at: Vector3, height: float, crown_scale: float, climbable: bool) -> void:
	var trunk_body := StaticBody3D.new()
	trunk_body.name = "ClimbableTreeTrunk" if climbable else "ForestTreeTrunk"
	trunk_body.position = at + Vector3(0, height * 0.5, 0)
	var bark_material := _make_material(Color(0.31, 0.19, 0.11))
	var trunk_mesh := MeshInstance3D.new()
	var trunk_cylinder := CylinderMesh.new()
	trunk_cylinder.top_radius = 0.22 * crown_scale
	trunk_cylinder.bottom_radius = 0.34 * crown_scale
	trunk_cylinder.height = height
	trunk_cylinder.radial_segments = 9
	trunk_mesh.mesh = trunk_cylinder
	trunk_mesh.material_override = bark_material
	trunk_body.add_child(trunk_mesh)
	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.30 * crown_scale
	trunk_shape.height = height
	trunk_collision.shape = trunk_shape
	trunk_body.add_child(trunk_collision)
	add_child(trunk_body)

	var leaf_material := _make_material(Color(0.12, 0.34, 0.17))
	var leaf_highlight := _make_material(Color(0.18, 0.43, 0.22))
	for tier in range(3):
		var crown := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.radius = 1.55 * crown_scale * (1.0 - float(tier) * 0.12)
		cone.height = 1.75 * crown_scale
		cone.radial_segments = 8
		cone.rings = 2
		crown.mesh = cone
		crown.material_override = leaf_material if tier != 1 else leaf_highlight
		crown.position = at + Vector3(0, height - 0.05 + float(tier) * 0.68 * crown_scale, 0)
		add_child(crown)

	if climbable:
		_create_log_between(at + Vector3(0, height * 0.62, 0), at + Vector3(1.9 * crown_scale, height * 0.66, 0.45), 0.16, Color(0.37, 0.23, 0.13))
		_create_log_between(at + Vector3(0, height * 0.79, 0), at + Vector3(-1.6 * crown_scale, height * 0.82, -0.7), 0.15, Color(0.37, 0.23, 0.13))

func _create_log_between(start: Vector3, finish: Vector3, radius: float, color: Color) -> void:
	var direction := finish - start
	var length := direction.length()
	if length < 0.05:
		return
	var body := StaticBody3D.new()
	body.name = "ClimbableBranchOrLog"
	body.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction.normalized())), (start + finish) * 0.5)
	var material := _make_material(color)
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius * 0.88
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 9
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = length
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_rock(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "ClimbableBoulder"
	body.position = at
	body.scale = size
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mesh_instance.mesh = sphere
	mesh_instance.material_override = _make_material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_mound(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "GrassBank"
	body.position = at
	body.scale = size
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 5
	mesh_instance.mesh = sphere
	mesh_instance.material_override = _make_material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_box_prop(node_name: String, at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _make_material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_grass_tuft(at: Vector3) -> void:
	var material := _make_material(Color(0.26, 0.49, 0.25))
	for blade in range(3):
		var mesh_instance := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.055, 0.42, 0.055)
		mesh_instance.mesh = blade_mesh
		mesh_instance.material_override = material
		mesh_instance.position = at + Vector3((float(blade) - 1.0) * 0.08, 0.21, 0)
		mesh_instance.rotation_degrees.z = float(blade - 1) * 18.0
		add_child(mesh_instance)

func _build_player() -> void:
	xr_origin = XROrigin3D.new()
	xr_origin.name = "XROrigin3D"
	if xr_active:
		xr_origin.position = Vector3(0, 0, 4.5)
	add_child(xr_origin)

	xr_camera = XRCamera3D.new()
	xr_camera.name = "XRCamera3D"
	xr_camera.current = true
	if not xr_active:
		xr_camera.position = Vector3(0, 1.6, 4.5)
	xr_origin.add_child(xr_camera)

	left_controller = XRController3D.new()
	left_controller.name = "LeftHand"
	left_controller.tracker = &"left_hand"
	left_controller.pose = &"aim_pose"
	left_controller.show_when_tracked = true
	xr_origin.add_child(left_controller)
	_add_hand_visual(left_controller, Color(0.18, 0.72, 0.69), true)

	right_controller = XRController3D.new()
	right_controller.name = "RightHand"
	right_controller.tracker = &"right_hand"
	right_controller.pose = &"aim_pose"
	right_controller.show_when_tracked = true
	xr_origin.add_child(right_controller)
	_add_hand_visual(right_controller, Color(0.18, 0.72, 0.69), false)

	if not xr_active:
		left_controller.position = Vector3(-0.42, 1.25, -0.45)
		right_controller.position = Vector3(0.42, 1.25, -0.45)

	right_ray = RayCast3D.new()
	right_ray.name = "RightHandPointer"
	right_ray.target_position = Vector3(0, 0, -9)
	right_ray.collision_mask = WORLD_MASK
	right_ray.enabled = true
	right_controller.add_child(right_ray)

	hand_contact_shape = SphereShape3D.new()
	hand_contact_shape.radius = HAND_CONTACT_RADIUS
	_build_player_avatar()

func _add_hand_visual(controller: XRController3D, tint: Color, is_left: bool) -> void:
	var palm := MeshInstance3D.new()
	var palm_mesh := SphereMesh.new()
	palm_mesh.radius = 0.115
	palm_mesh.height = 0.15
	palm_mesh.radial_segments = 12
	palm_mesh.rings = 6
	palm.mesh = palm_mesh
	palm.scale = Vector3(1.0, 0.72, 1.35)
	palm.position = Vector3(0, -0.015, -0.045)
	palm.material_override = _make_material(tint, 0.65)
	controller.add_child(palm)

	var thumb := MeshInstance3D.new()
	var thumb_mesh := SphereMesh.new()
	thumb_mesh.radius = 0.058
	thumb_mesh.height = 0.12
	thumb.mesh = thumb_mesh
	thumb.position = Vector3(-0.105 if is_left else 0.105, -0.015, -0.08)
	thumb.material_override = _make_material(tint.lightened(0.08), 0.65)
	controller.add_child(thumb)

	var wrist := MeshInstance3D.new()
	var wrist_mesh := CylinderMesh.new()
	wrist_mesh.top_radius = 0.085
	wrist_mesh.bottom_radius = 0.10
	wrist_mesh.height = 0.075
	wrist.mesh = wrist_mesh
	wrist.position = Vector3(0, 0, 0.09)
	wrist.material_override = _make_material(Color(0.08, 0.17, 0.19))
	controller.add_child(wrist)

func _build_player_avatar() -> void:
	var avatar_root := Node3D.new()
	avatar_root.name = "LocalGorillaStyleAvatar"
	xr_origin.add_child(avatar_root)

	var body_material := _make_material(Color(0.10, 0.42, 0.42), 0.82)
	var accent_material := _make_material(Color(0.65, 0.87, 0.69), 0.8)

	avatar_torso = MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.27
	torso_mesh.height = 0.82
	torso_mesh.radial_segments = 12
	torso_mesh.rings = 6
	avatar_torso.mesh = torso_mesh
	avatar_torso.material_override = body_material
	avatar_torso.scale = Vector3(1.0, 1.0, 0.82)
	avatar_root.add_child(avatar_torso)

	avatar_chest = MeshInstance3D.new()
	var chest_mesh := SphereMesh.new()
	chest_mesh.radius = 0.16
	chest_mesh.height = 0.22
	chest_mesh.radial_segments = 12
	chest_mesh.rings = 6
	avatar_chest.mesh = chest_mesh
	avatar_chest.material_override = accent_material
	avatar_chest.scale = Vector3(1.0, 0.8, 0.45)
	avatar_root.add_child(avatar_chest)

	avatar_left_shoulder = _create_avatar_joint(avatar_root, body_material)
	avatar_right_shoulder = _create_avatar_joint(avatar_root, body_material)
	avatar_left_arm = _create_avatar_arm(avatar_root, body_material)
	avatar_right_arm = _create_avatar_arm(avatar_root, body_material)

func _create_avatar_joint(parent: Node3D, material: Material) -> MeshInstance3D:
	var joint := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.145
	sphere.height = 0.29
	sphere.radial_segments = 12
	sphere.rings = 6
	joint.mesh = sphere
	joint.material_override = material
	parent.add_child(joint)
	return joint

func _create_avatar_arm(parent: Node3D, material: Material) -> MeshInstance3D:
	var arm := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.095
	cylinder.bottom_radius = 0.135
	cylinder.height = 1.0
	cylinder.radial_segments = 10
	arm.mesh = cylinder
	arm.material_override = material
	parent.add_child(arm)
	return arm

func _aim_arm(arm: MeshInstance3D, shoulder: Vector3, hand: Vector3) -> void:
	var direction := hand - shoulder
	var length := direction.length()
	if length < 0.04:
		arm.visible = false
		return
	arm.visible = true
	arm.global_position = (shoulder + hand) * 0.5
	arm.global_basis = Basis(Quaternion(Vector3.UP, direction / length))
	arm.scale = Vector3(1.0, length, 1.0)

func _update_player_avatar() -> void:
	if not is_instance_valid(xr_camera) or not is_instance_valid(avatar_torso):
		return
	var camera_position := xr_camera.global_position
	var yaw_basis := Basis(Vector3.UP, xr_camera.global_rotation.y)
	var left_shoulder := camera_position + yaw_basis * Vector3(-0.29, -0.40, 0.06)
	var right_shoulder := camera_position + yaw_basis * Vector3(0.29, -0.40, 0.06)
	avatar_torso.global_position = camera_position + yaw_basis * Vector3(0.0, -0.78, 0.13)
	avatar_torso.global_basis = yaw_basis
	avatar_chest.global_position = camera_position + yaw_basis * Vector3(0.0, -0.68, -0.10)
	avatar_chest.global_basis = yaw_basis
	avatar_left_shoulder.global_position = left_shoulder
	avatar_right_shoulder.global_position = right_shoulder
	if xr_active and not left_controller.get_is_active():
		avatar_left_arm.visible = false
	else:
		_aim_arm(avatar_left_arm, left_shoulder, left_controller.global_position)
	if xr_active and not right_controller.get_is_active():
		avatar_right_arm.visible = false
	else:
		_aim_arm(avatar_right_arm, right_shoulder, right_controller.global_position)

func _build_computer() -> void:
	var computer := Node3D.new()
	computer.name = "GameComputer"
	computer.position = Vector3(0, 1.42, 0.35)
	add_child(computer)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.7, 1.05, 0.14)
	body.mesh = box
	var panel_material := _make_material(Color(0.035, 0.065, 0.075), 0.52)
	panel_material.metallic = 0.2
	body.material_override = panel_material
	computer.add_child(body)

	var title := Label3D.new()
	title.text = "GORILAMUDS COMPUTER"
	title.font_size = 48
	title.pixel_size = 0.003
	title.position = Vector3(0, 0.37, 0.085)
	computer.add_child(title)

	_add_computer_button(computer, "MODS", Vector3(0, 0.08, 0.13))
	_add_computer_button(computer, "PUBLIC / PRIVATE ROOMS", Vector3(0, -0.19, 0.13))
	info_label = Label3D.new()
	info_label.text = "Push your palms against the ground, rocks or logs to move."
	info_label.font_size = 20
	info_label.pixel_size = 0.003
	info_label.position = Vector3(0, -0.42, 0.085)
	computer.add_child(info_label)

func _add_computer_button(parent: Node3D, label: String, at: Vector3) -> void:
	var button := StaticBody3D.new()
	button.set_script(WorldButtonScript)
	button.name = label.replace("/", "_")
	button.set("button_text", label)
	button.set("button_size", Vector3(1.12, 0.17, 0.08))
	button.position = at
	parent.add_child(button)
	button.connect("activated", _on_computer_button.bind(label))

func _on_computer_button(label: String) -> void:
	if label == "MODS":
		var computer := get_node_or_null("GameComputer") as Node3D
		if computer == null:
			return
		if not mods_open:
			mods_open = true
			var room_button := computer.get_node_or_null("PUBLIC _ PRIVATE ROOMS") as Node3D
			if room_button:
				room_button.visible = false
			_add_computer_button(computer, "1 SOUNDBOARD", Vector3(0, -0.18, 0.15))
			info_label.text = "Select 1 SOUNDBOARD to enable the wrist menu"
		else:
			mods_open = false
			var old_button := computer.get_node_or_null("1 SOUNDBOARD")
			if old_button:
				old_button.queue_free()
			var room_button := computer.get_node_or_null("PUBLIC _ PRIVATE ROOMS") as Node3D
			if room_button:
				room_button.visible = true
			info_label.text = "Mods closed"
	elif label == "1 SOUNDBOARD":
		if soundboard:
			soundboard.visible = true
		info_label.text = "SoundBoard enabled on your left wrist"
	else:
		info_label.text = "Online room service is not connected in this prototype."

func _build_soundboard() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "LocalSoundBoardAudio"
	add_child(audio_player)

	var soundboard_node := Node3D.new()
	soundboard_node.name = "HandSoundBoard"
	soundboard_node.set_script(SoundBoardScript)
	soundboard_node.set("audio_player", audio_player)
	soundboard_node.visible = false
	left_controller.add_child(soundboard_node)
	soundboard_node.position = Vector3(0.28, -0.10, -0.28)
	soundboard_node.rotation_degrees = Vector3(-8, -12, 0)
	soundboard = soundboard_node

func _process(delta: float) -> void:
	if not xr_active:
		_desktop_preview_movement(delta)
	_update_player_avatar()
	if right_ray == null:
		return
	right_ray.force_raycast_update()
	var trigger_down := false
	if xr_active and right_controller.get_is_active():
		trigger_down = right_controller.is_button_pressed("trigger_click")
	else:
		trigger_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var trigger_just_pressed := trigger_down and not trigger_was_down
	if right_ray.is_colliding():
		var collider = right_ray.get_collider()
		var point: Vector3 = right_ray.get_collision_point()
		if soundboard and soundboard.get("screen_body") == collider and soundboard.visible:
			soundboard.call("handle_pointer_hit", point, trigger_just_pressed)
		elif trigger_just_pressed and collider and collider.has_method("activate"):
			collider.call("activate")
	trigger_was_down = trigger_down

func _hand_is_touching_world(hand_position: Vector3) -> bool:
	if hand_contact_shape == null:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = hand_contact_shape
	query.transform = Transform3D(Basis.IDENTITY, hand_position)
	query.collision_mask = WORLD_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 8)
	return not hits.is_empty()

func _physics_process(delta: float) -> void:
	if not xr_active or xr_origin == null:
		return

	var pre_move_positions: Dictionary = {}
	var push_sum := Vector3.ZERO
	var push_count := 0
	var any_hand_touching := false

	# Optional left-stick safety movement is available as a backup. The primary
	# control remains arm-swing locomotion through physical hand contacts.
	var stick_used := false
	var root_delta := Vector3.ZERO
	if left_controller.get_is_active():
		var stick_axis := left_controller.get_vector2("thumbstick")
		if stick_axis.length() > 0.20:
			stick_used = true
			var yaw := Basis(Vector3.UP, xr_camera.global_rotation.y)
			var wish_direction := (yaw * Vector3(stick_axis.x, 0.0, -stick_axis.y)).normalized()
			locomotion_velocity.x = wish_direction.x * THUMBSTICK_SPEED
			locomotion_velocity.z = wish_direction.z * THUMBSTICK_SPEED

	if not stick_used:
		var controllers := {"left": left_controller, "right": right_controller}
		for hand_key in ["left", "right"]:
			var controller: XRController3D = controllers[hand_key]
			if not controller.get_is_active() or not controller.get_has_tracking_data():
				hand_history_valid[hand_key] = false
				hand_touching[hand_key] = false
				continue

			var current_hand := controller.global_position
			pre_move_positions[hand_key] = current_hand
			var touching := _hand_is_touching_world(current_hand)
			any_hand_touching = any_hand_touching or touching
			if touching and not bool(hand_touching[hand_key]):
				controller.trigger_haptic_pulse("haptic", 0.65, 0.18, 0.055, 0.0)
			hand_touching[hand_key] = touching

			if not bool(hand_history_valid[hand_key]):
				previous_hand_world[hand_key] = current_hand
				hand_history_valid[hand_key] = true
				continue

			if touching:
				var hand_delta: Vector3 = previous_hand_world[hand_key] - current_hand
				if hand_delta.length() < 0.42:
					push_sum += hand_delta
					push_count += 1
	else:
		# Stick movement suppresses hand push for this tick, avoiding two controls
		# fighting each other while a player is testing movement.
		for hand_key in ["left", "right"]:
			var controller: XRController3D = left_controller if hand_key == "left" else right_controller
			if controller.get_is_active() and controller.get_has_tracking_data():
				pre_move_positions[hand_key] = controller.global_position
				hand_history_valid[hand_key] = true
				hand_touching[hand_key] = _hand_is_touching_world(controller.global_position)

	if stick_used:
		locomotion_velocity.y -= GRAVITY * delta
		root_delta = locomotion_velocity * delta
	elif any_hand_touching:
		if push_count > 0:
			root_delta = (push_sum / float(push_count)).limit_length(MAX_HAND_PUSH_PER_TICK)
			locomotion_velocity = (root_delta / maxf(delta, 0.0001)).limit_length(MAX_PLAYER_SPEED)
		else:
			locomotion_velocity = Vector3.ZERO
			root_delta = Vector3.ZERO
	else:
		locomotion_velocity.y -= GRAVITY * delta
		var horizontal := Vector3(locomotion_velocity.x, 0.0, locomotion_velocity.z)
		var friction := 8.0 if xr_origin.global_position.y <= 0.015 else 1.5
		horizontal = horizontal.move_toward(Vector3.ZERO, friction * delta)
		locomotion_velocity.x = horizontal.x
		locomotion_velocity.z = horizontal.z
		locomotion_velocity = locomotion_velocity.limit_length(MAX_PLAYER_SPEED)
		root_delta = locomotion_velocity * delta

	# Keep the rig above the forest floor; jumping upward remains possible through
	# a downward hand push against the ground.
	var next_floor_height := xr_origin.global_position.y + root_delta.y
	if next_floor_height < 0.0:
		root_delta.y -= next_floor_height
		if locomotion_velocity.y < 0.0:
			locomotion_velocity.y = 0.0

	xr_origin.global_position += root_delta

	# Rebase hand history after the rig translation. This is the critical fix
	# that stops the old implementation from undoing its own movement next tick.
	for hand_key in pre_move_positions.keys():
		previous_hand_world[hand_key] = pre_move_positions[hand_key] + root_delta

func _desktop_preview_movement(delta: float) -> void:
	if xr_camera == null:
		return
	var forward := Vector3(-sin(xr_camera.global_rotation.y), 0, -cos(xr_camera.global_rotation.y))
	var right := Vector3(forward.z, 0, -forward.x)
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move += forward
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move -= forward
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move += right
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move -= right
	if move.length_squared() > 0.0:
		xr_origin.global_position += move.normalized() * desktop_move_speed * delta
