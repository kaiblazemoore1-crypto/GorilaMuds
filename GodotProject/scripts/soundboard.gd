extends Node3D

const SCREEN_SIZE := Vector2(0.50, 0.68)
const VIEW_SIZE := Vector2i(600, 816)
const PACKAGE_ID := "com.gorilamuds.game"

var audio_player: AudioStreamPlayer
var panel_viewport: SubViewport
var screen_body: StaticBody3D
var sound_list: VBoxContainer
var search_field: LineEdit
var status_label: Label
var loop_toggle: CheckButton
var volume_slider: HSlider
var sound_directory: String = ""
var loop_enabled: bool = false
var current_sound_path: String = ""

func _ready() -> void:
	_build_screen()
	_prepare_sound_directory()
	if audio_player and not audio_player.finished.is_connected(_on_audio_finished):
		audio_player.finished.connect(_on_audio_finished)
	reload_sounds()

func _build_screen() -> void:
	panel_viewport = SubViewport.new()
	panel_viewport.name = "SoundBoardViewport"
	panel_viewport.size = VIEW_SIZE
	panel_viewport.transparent_bg = false
	panel_viewport.disable_3d = true
	panel_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(panel_viewport)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_viewport.add_child(root)

	var background := ColorRect.new()
	background.color = Color(0.025, 0.045, 0.065, 0.98)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 20)
	margins.add_theme_constant_override("margin_right", 20)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_bottom", 18)
	root.add_child(margins)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margins.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "GORILAMUDS  /  SOUNDBOARD"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 25)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "HIDE"
	close_button.pressed.connect(func() -> void: visible = false)
	header.add_child(close_button)

	search_field = LineEdit.new()
	search_field.placeholder_text = "Search sounds..."
	search_field.clear_button_enabled = true
	search_field.text_changed.connect(_on_search_changed)
	column.add_child(search_field)

	var controls := HBoxContainer.new()
	column.add_child(controls)
	var stop_button := Button.new()
	stop_button.text = "STOP"
	stop_button.pressed.connect(_stop_audio)
	controls.add_child(stop_button)
	var reload_button := Button.new()
	reload_button.text = "RELOAD SOUNDS"
	reload_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reload_button.pressed.connect(reload_sounds)
	controls.add_child(reload_button)

	loop_toggle = CheckButton.new()
	loop_toggle.text = "LOOP"
	loop_toggle.toggled.connect(_on_loop_toggled)
	column.add_child(loop_toggle)

	var volume_row := HBoxContainer.new()
	column.add_child(volume_row)
	var volume_label := Label.new()
	volume_label.text = "VOLUME"
	volume_row.add_child(volume_label)
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.value = 1.0
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.value_changed.connect(_on_volume_changed)
	volume_row.add_child(volume_slider)

	status_label = Label.new()
	status_label.text = "Add .mp3 files, then press RELOAD SOUNDS."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	sound_list = VBoxContainer.new()
	sound_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sound_list)

	screen_body = StaticBody3D.new()
	screen_body.name = "SoundBoardTouchSurface"
	add_child(screen_body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(SCREEN_SIZE.x, SCREEN_SIZE.y, 0.035)
	collision.shape = shape
	screen_body.add_child(collision)

	var screen_mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = SCREEN_SIZE
	screen_mesh.mesh = quad
	screen_mesh.position.z = 0.022
	var screen_material := StandardMaterial3D.new()
	screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	screen_material.albedo_texture = panel_viewport.get_texture()
	screen_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	screen_mesh.material_override = screen_material
	add_child(screen_mesh)

func _prepare_sound_directory() -> void:
	if OS.get_name() == "Android":
		var external_path := "/storage/emulated/0/Android/data/" + PACKAGE_ID + "/files/SoundBoard/Sounds"
		var error := DirAccess.make_dir_recursive_absolute(external_path)
		if error == OK:
			sound_directory = external_path
	if sound_directory.is_empty():
		sound_directory = OS.get_user_data_dir().path_join("SoundBoard").path_join("Sounds")
		DirAccess.make_dir_recursive_absolute(sound_directory)
	if status_label:
		status_label.text = "Sounds folder: " + sound_directory

func reload_sounds() -> void:
	if sound_list == null:
		return
	for child in sound_list.get_children():
		child.queue_free()
	var files: Array[String] = []
	var directory := DirAccess.open(sound_directory)
	if directory:
		for filename in directory.get_files():
			if filename.get_extension().to_lower() == "mp3":
				files.append(filename)
	files.sort()
	var filter := ""
	if is_instance_valid(search_field):
		filter = search_field.text.strip_edges().to_lower()
	var shown := 0
	for filename in files:
		if not filter.is_empty() and not filename.to_lower().contains(filter):
			continue
		var sound_path := sound_directory.path_join(filename)
		var play_button := Button.new()
		play_button.text = filename.get_basename()
		play_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		play_button.custom_minimum_size.y = 48
		play_button.pressed.connect(_play_sound.bind(sound_path, filename))
		sound_list.add_child(play_button)
		shown += 1
	if files.is_empty():
		status_label.text = "No MP3 files found. Copy MP3 files into the Sounds folder, then press RELOAD SOUNDS."
	elif shown == 0:
		status_label.text = "No sounds match your search."
	else:
		status_label.text = str(shown) + " sound(s) found. Select a sound to play."

func _play_sound(path: String, display_name: String) -> void:
	if not FileAccess.file_exists(path):
		status_label.text = "File not found. Press RELOAD SOUNDS."
		return
	var data := FileAccess.get_file_as_bytes(path)
	if data.is_empty():
		status_label.text = "Could not read " + display_name
		return
	var stream := AudioStreamMP3.new()
	stream.data = data
	if audio_player == null:
		status_label.text = "Audio player is unavailable."
		return
	audio_player.stream = stream
	audio_player.play()
	current_sound_path = path
	status_label.text = "Playing: " + display_name

func _stop_audio() -> void:
	if audio_player:
		audio_player.stop()
	status_label.text = "Playback stopped."

func _on_loop_toggled(enabled: bool) -> void:
	loop_enabled = enabled

func _on_volume_changed(value: float) -> void:
	if audio_player:
		audio_player.volume_db = linear_to_db(maxf(value, 0.0001))

func _on_search_changed(_text: String) -> void:
	reload_sounds()

func _on_audio_finished() -> void:
	if loop_enabled and audio_player and audio_player.stream:
		audio_player.play()

func handle_pointer_hit(world_point: Vector3, click: bool) -> void:
	if panel_viewport == null or screen_body == null:
		return
	var local_point := screen_body.to_local(world_point)
	var pos := Vector2(
		clampf((local_point.x / SCREEN_SIZE.x + 0.5) * float(VIEW_SIZE.x), 0.0, float(VIEW_SIZE.x)),
		clampf((0.5 - local_point.y / SCREEN_SIZE.y) * float(VIEW_SIZE.y), 0.0, float(VIEW_SIZE.y))
	)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	panel_viewport.push_input(motion)
	if click:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = MOUSE_BUTTON_LEFT
		mouse_event.position = pos
		mouse_event.pressed = true
		panel_viewport.push_input(mouse_event)
		var release_event := InputEventMouseButton.new()
		release_event.button_index = MOUSE_BUTTON_LEFT
		release_event.position = pos
		release_event.pressed = false
		panel_viewport.push_input(release_event)
