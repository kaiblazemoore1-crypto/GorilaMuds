extends Node3D

const WorldButtonScript = preload("res://scripts/world_button.gd")
const SoundBoardScript = preload("res://scripts/soundboard.gd")

var xr_origin: XROrigin3D
var xr_camera: XRCamera3D
var left_controller: XRController3D
var right_controller: XRController3D
var right_ray: RayCast3D
var soundboard: Variant
var audio_player: AudioStreamPlayer
var xr_active := false
var mods_open := false
var trigger_was_down := false
var previous_left_hand := Vector3.ZERO
var previous_right_hand := Vector3.ZERO
var have_previous_hands := false
var desktop_move_speed := 3.2
var info_label: Label3D

func _ready() -> void:
	_setup_openxr()
	_build_world()
	_build_player()
	_build_computer()
	_build_soundboard()

func _setup_openxr() -> void:
	var openxr := XRServer.find_interface("OpenXR")
	if openxr:
		if not openxr.is_initialized():
			xr_active = openxr.initialize()
		else:
			xr_active = true
	if xr_active:
		get_viewport().use_xr = true
		XRServer.world_scale = 1.0
	else:
		print("OpenXR is unavailable; starting desktop preview mode.")

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.48, 0.75)
	sky_material.sky_horizon_color = Color(0.70, 0.84, 0.91)
	sky_material.ground_bottom_color = Color(0.10, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.48, 0.59, 0.44)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.82)
	env.ambient_light_energy = 0.65
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "PlayAreaFloor"
	floor_body.position = Vector3(0, -0.12, 0)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(24, 0.24, 24)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	var floor_mesh := MeshInstance3D.new()
	var floor_box_mesh := BoxMesh.new()
	floor_box_mesh.size = floor_box.size
	floor_mesh.mesh = floor_box_mesh
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.23, 0.43, 0.25)
	grass.roughness = 1.0
	floor_mesh.material_override = grass
	floor_body.add_child(floor_mesh)
	add_child(floor_body)

	# Original low-poly test arena props.
	for tree_pos in [Vector3(-4, 0, -4), Vector3(4, 0, -5), Vector3(-5, 0, 3), Vector3(5, 0, 4)]:
		_create_tree(tree_pos)
	for rock_pos in [Vector3(-2.6, 0.22, -1.8), Vector3(2.7, 0.18, -2.2), Vector3(0, 0.18, -5.2)]:
		_create_rock(rock_pos)

func _create_tree(at: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.18
	cylinder.bottom_radius = 0.28
	cylinder.height = 2.2
	trunk.mesh = cylinder
	trunk.position = at + Vector3(0, 1.1, 0)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.34, 0.22, 0.14)
	trunk.material_override = bark
	add_child(trunk)

	var leaves := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.3
	leaves.mesh = sphere
	leaves.position = at + Vector3(0, 2.65, 0)
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.16, 0.39, 0.20)
	leaves.material_override = leaf_material
	add_child(leaves)

func _create_rock(at: Vector3) -> void:
	var rock := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.38
	sphere.height = 0.58
	rock.mesh = sphere
	rock.position = at
	rock.scale = Vector3(1.2, 0.75, 1.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36, 0.39, 0.37)
	rock.material_override = material
	add_child(rock)

func _build_player() -> void:
	xr_origin = XROrigin3D.new()
	xr_origin.name = "XROrigin3D"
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
	xr_origin.add_child(left_controller)
	_add_hand_visual(left_controller, Color(0.24, 0.66, 0.92))

	right_controller = XRController3D.new()
	right_controller.name = "RightHand"
	right_controller.tracker = &"right_hand"
	right_controller.pose = &"aim_pose"
	xr_origin.add_child(right_controller)
	_add_hand_visual(right_controller, Color(0.95, 0.62, 0.22))

	right_ray = RayCast3D.new()
	right_ray.name = "RightHandPointer"
	right_ray.target_position = Vector3(0, 0, -8)
	right_ray.collision_mask = 1
	right_ray.enabled = true
	right_controller.add_child(right_ray)

func _add_hand_visual(controller: XRController3D, tint: Color) -> void:
	var hand := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.075
	mesh.height = 0.15
	hand.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.6
	hand.material_override = material
	controller.add_child(hand)

func _build_computer() -> void:
	var computer := Node3D.new()
	computer.name = "GameComputer"
	computer.position = Vector3(0, 1.38, -2.05)
	add_child(computer)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.55, 1.0, 0.13)
	body.mesh = box
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color(0.055, 0.075, 0.09)
	panel_material.metallic = 0.35
	panel_material.roughness = 0.55
	body.material_override = panel_material
	computer.add_child(body)

	var title := Label3D.new()
	title.text = "GORILAMUDS COMPUTER"
	title.font_size = 48
	title.pixel_size = 0.003
	title.position = Vector3(0, 0.36, 0.085)
	computer.add_child(title)

	_add_computer_button(computer, "MODS", Vector3(0, 0.08, 0.13))
	_add_computer_button(computer, "PUBLIC / PRIVATE ROOMS", Vector3(0, -0.18, 0.13))
	info_label = Label3D.new()
	info_label.text = "Point at MODS and press the right trigger"
	info_label.font_size = 22
	info_label.pixel_size = 0.003
	info_label.position = Vector3(0, -0.40, 0.085)
	computer.add_child(info_label)

func _add_computer_button(parent: Node3D, label: String, at: Vector3) -> void:
	var button = StaticBody3D.new()
	button.set_script(WorldButtonScript)
	button.name = label.replace("/", "_")
	button.set("button_text", label)
	button.set("button_size", Vector3(1.05, 0.18, 0.08))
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
			_add_computer_button(computer, "1 SOUNDBOARD", Vector3(0, -0.06, 0.15))
			info_label.text = "Select 1 SOUNDBOARD to enable the hand menu"
		else:
			mods_open = false
			var old_button := computer.get_node_or_null("1 SOUNDBOARD")
			if old_button:
				old_button.queue_free()
			info_label.text = "Mods closed"
	elif label == "1 SOUNDBOARD":
		if soundboard:
			soundboard.visible = true
		info_label.text = "SoundBoard enabled on your left hand"
	else:
		info_label.text = "Room networking is not connected in this prototype yet."

func _build_soundboard() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "LocalSoundBoardAudio"
	add_child(audio_player)

	var soundboard_node = Node3D.new()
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
	if right_ray == null:
		return
	right_ray.force_raycast_update()
	var trigger_down := right_controller.is_button_pressed("trigger_click") if xr_active else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var trigger_just_pressed := trigger_down and not trigger_was_down
	if right_ray.is_colliding():
		var collider := right_ray.get_collider()
		var point := right_ray.get_collision_point()
		if soundboard and soundboard.get("screen_body") == collider and soundboard.visible:
			soundboard.call("handle_pointer_hit", point, trigger_just_pressed)
		elif trigger_just_pressed and collider and collider.has_method("activate"):
			collider.call("activate")
	trigger_was_down = trigger_down

func _physics_process(_delta: float) -> void:
	if not xr_active:
		return
	var left_now := left_controller.global_position
	var right_now := right_controller.global_position
	if have_previous_hands:
		if left_now.y < 0.38:
			var left_motion := left_now - previous_left_hand
			if left_motion.length() < 0.22:
				xr_origin.global_position -= Vector3(left_motion.x, maxf(left_motion.y, 0.0) * 0.45, left_motion.z) * 1.25
		if right_now.y < 0.38:
			var right_motion := right_now - previous_right_hand
			if right_motion.length() < 0.22:
				xr_origin.global_position -= Vector3(right_motion.x, maxf(right_motion.y, 0.0) * 0.45, right_motion.z) * 1.25
	previous_left_hand = left_now
	previous_right_hand = right_now
	have_previous_hands = true

func _desktop_preview_movement(delta: float) -> void:
	var forward := Vector3(-sin(xr_camera.global_rotation.y), 0, -cos(xr_camera.global_rotation.y))
	var right := Vector3(forward.z, 0, -forward.x)
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move += forward
	if Input.is_key_pressed(KEY_S):
		move -= forward
	if Input.is_key_pressed(KEY_D):
		move += right
	if Input.is_key_pressed(KEY_A):
		move -= right
	if move.length_squared() > 0.0:
		xr_origin.global_position += move.normalized() * desktop_move_speed * delta
