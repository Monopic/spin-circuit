extends Node3D

# Small timing-based prototype. Units are metres; player is on +Z.
var player: Node3D
var opponent: Node3D
var ball: MeshInstance3D
var status: Label
var scoreboard: Label
var player_score := 0
var cpu_score := 0
var state := "ready"
var segment_from := Vector3.ZERO
var segment_to := Vector3.ZERO
var segment_time := 0.0
var segment_duration := 1.0
var arc := 0.0
var queued_hit := 0.0
var aim := 0.0
var rng := RandomNumberGenerator.new()

func material(color: Color, roughness: float = 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func block(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	instance.mesh = shape
	instance.material_override = material(color)
	parent.add_child(instance)
	instance.position = pos
	return instance

func sphere(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 20
	shape.rings = 10
	instance.mesh = shape
	instance.material_override = material(color)
	parent.add_child(instance)
	instance.position = pos
	return instance

func athlete(pos: Vector3, shirt: Color, direction: float) -> Node3D:
	var person := Node3D.new()
	add_child(person)
	person.position = pos
	var skin := Color("ba8c71")
	var shorts := Color("202634")
	var shoe := Color("dce2ed")
	block(person, Vector3(0, 1.17, 0), Vector3(0.42, 0.49, 0.25), shirt)
	sphere(person, Vector3(0, 1.56, 0), 0.13, skin)
	block(person, Vector3(0, 0.85, 0), Vector3(0.35, 0.20, 0.24), shorts)
	for side in [-1, 1]:
		block(person, Vector3(side * 0.13, 0.48, 0), Vector3(0.13, 0.65, 0.14), skin)
		block(person, Vector3(side * 0.13, 0.09, direction * 0.07), Vector3(0.17, 0.15, 0.30), shoe)
	block(person, Vector3(-0.26, 1.12, 0), Vector3(0.13, 0.34, 0.14), skin)
	block(person, Vector3(0.29, 1.06, direction * 0.15), Vector3(0.14, 0.13, 0.42), skin)
	var bat := block(person, Vector3(0.35, 1.09, direction * 0.40), Vector3(0.24, 0.25, 0.045), Color("e84d55"))
	bat.rotation.y = 0.2
	return person

func _ready() -> void:
	rng.randomize()
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101320")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b6c7ee")
	env.ambient_light_energy = 0.65
	environment.environment = env
	add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-55, -25, 0)
	key.light_energy = 1.4
	key.shadow_enabled = true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.light_color = Color("849fff")
	fill.light_energy = 0.45
	add_child(fill)
	block(self, Vector3(0, -0.10, 0), Vector3(14, 0.2, 18), Color("242b41"))
	block(self, Vector3(0, 0.005, 0), Vector3(5.5, 0.01, 8.0), Color("394968"))
	for side in [-1, 1]:
		block(self, Vector3(side * 3.0, 0.35, 0), Vector3(0.10, 0.70, 8.0), Color("24203e"))
		block(self, Vector3(side * 3.0, 0.71, 0), Vector3(0.12, 0.035, 8.0), Color("8061e1"))
		block(self, Vector3(0, 0.35, side * 4.2), Vector3(6.1, 0.70, 0.10), Color("24203e"))
		for x in [-0.54, 0.54]:
			block(self, Vector3(x, 0.36, side * 0.92), Vector3(0.10, 0.72, 0.10), Color("252b38"))
	block(self, Vector3(0, 0.73, 0), Vector3(1.525, 0.06, 2.74), Color("164e79"))
	for side in [-1, 1]:
		block(self, Vector3(side * 0.75, 0.762, 0), Vector3(0.025, 0.003, 2.74), Color.WHITE)
		block(self, Vector3(0, 0.762, side * 1.355), Vector3(1.525, 0.003, 0.025), Color.WHITE)
		block(self, Vector3(side * 0.82, 0.84, 0), Vector3(0.035, 0.17, 0.035), Color("b6c2d3"))
	block(self, Vector3(0, 0.836, 0), Vector3(1.64, 0.15, 0.014), Color("263345"))
	block(self, Vector3(0, 0.913, 0), Vector3(1.64, 0.014, 0.02), Color.WHITE)
	player = athlete(Vector3(0, 0, 2.05), Color("2d81de"), -1.0)
	opponent = athlete(Vector3(0, 0, -2.05), Color("d94264"), 1.0)
	ball = sphere(self, Vector3(0, 1.1, 1.6), 0.035, Color("fff4cf"))
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(3.0, 3.4, 6.0)
	camera.look_at(Vector3(0, 0.55, 0))
	camera.fov = 48.0
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := MarginContainer.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		ui.add_theme_constant_override("margin_" + edge, 28)
	var column := VBoxContainer.new()
	ui.add_child(column)
	var title := Label.new()
	title.text = "SPIN CIRCUIT  /  TRAINING COURT"
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	scoreboard = Label.new()
	scoreboard.add_theme_font_size_override("font_size", 38)
	column.add_child(scoreboard)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 27)
	column.add_child(status)
	var help := Label.new()
	help.text = "MOVE: A/D or left stick     HIT/SERVE: Space or bottom face button"
	help.add_theme_font_size_override("font_size", 18)
	column.add_child(help)
	update_score()
	status.text = "Press HIT to serve. Time your return as the ball reaches you."

func update_score() -> void:
	scoreboard.text = "YOU  %02d   :   %02d  CPU" % [player_score, cpu_score]

func start_segment(next_state: String, target: Vector3, duration: float, height: float) -> void:
	state = next_state
	segment_from = ball.position
	segment_to = target
	segment_duration = duration
	segment_time = 0.0
	arc = height

func serve() -> void:
	queued_hit = 0.0
	ball.position = Vector3(player.position.x + 0.35, 1.15, 1.65)
	status.text = "Rally in progress"
	start_segment("serve_bounce", Vector3(clampf(player.position.x, -0.65, 0.65), 0.80, 0.76), 0.25, 0.10)

func hit_to_cpu() -> void:
	queued_hit = 0.0
	var target_x := clampf(-aim * 0.50 + rng.randf_range(-0.18, 0.18), -0.68, 0.68)
	start_segment("cpu_bounce", Vector3(target_x, 0.80, -0.85), 0.45, 0.38)
	status.text = "Good return!"

func point(to_player: bool) -> void:
	if to_player:
		player_score += 1
		status.text = "Your point! Press HIT to serve."
	else:
		cpu_score += 1
		status.text = "CPU point. Press HIT to try again."
	update_score()
	queued_hit = 0.0
	state = "ready"
	if maxi(player_score, cpu_score) >= 11 and absi(player_score - cpu_score) >= 2:
		state = "finished"
		status.text = ("You win!" if player_score > cpu_score else "CPU wins.") + " Press HIT for a new match."

func _physics_process(delta: float) -> void:
	aim = 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		aim -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		aim += 1.0
	var hit := Input.is_physical_key_pressed(KEY_SPACE)
	var devices := Input.get_connected_joypads()
	if not devices.is_empty():
		var stick := Input.get_joy_axis(devices[0], JOY_AXIS_LEFT_X)
		if absf(stick) > 0.2:
			aim = stick
		hit = hit or Input.is_joy_button_pressed(devices[0], JOY_BUTTON_A)
	player.position.x = clampf(player.position.x + aim * 2.6 * delta, -1.0, 1.0)
	var pressed := hit and not previous_hit
	previous_hit = hit
	queued_hit = maxf(0.0, queued_hit - delta)
	if pressed:
		if state == "finished":
			player_score = 0
			cpu_score = 0
			update_score()
			serve()
		elif state == "ready":
			serve()
		elif state == "player_contact":
			queued_hit = 0.28
	if state == "ready" or state == "finished":
		ball.position = Vector3(player.position.x + 0.35, 1.15, 1.65)
		return
	if state == "cpu_bounce" or state == "cpu_contact":
		opponent.position.x = move_toward(opponent.position.x, segment_to.x - 0.35, delta * 2.2)
	segment_time += delta
	var t := clampf(segment_time / segment_duration, 0.0, 1.0)
	ball.position = segment_from.lerp(segment_to, t) + Vector3.UP * (4.0 * arc * t * (1.0 - t))
	if t < 1.0:
		return
	match state:
		"serve_bounce":
			start_segment("cpu_bounce", Vector3(rng.randf_range(-0.6, 0.6), 0.80, -0.85), 0.48, 0.40)
		"cpu_bounce":
			start_segment("cpu_contact", Vector3(segment_to.x, 1.10, -1.65), 0.28, 0.10)
		"cpu_contact":
			if rng.randf() < 0.10:
				point(true)
			else:
				start_segment("player_bounce", Vector3(rng.randf_range(-0.67, 0.67), 0.80, 0.84), 0.55, 0.40)
				status.text = "Get into position!"
		"player_bounce":
			start_segment("player_contact", Vector3(segment_to.x, 1.10, 1.65), 0.42, 0.12)
			status.text = "HIT NOW — line up your paddle"
		"player_contact":
			if queued_hit > 0.0 and absf((player.position.x + 0.35) - ball.position.x) < 0.53:
				hit_to_cpu()
			else:
				point(false)

var previous_hit := false
