extends Node3D
## Playable route review for chapter 00. This scene is independent of TestGround.
const Region = preload("res://world/regions/prologue/region.gd")
var region := Region.new()
var courier := Courier.new()
var pivot := Node3D.new()
var arm := SpringArm3D.new()
var camera := Camera3D.new()
var status := Label.new()
var yaw := 0.0
var mouse_captured := true
var balance_help := false
var checkpoint := Vector3.ZERO

func _ready() -> void:
	add_child(region)
	add_child(courier)
	courier.build(OS.get_cmdline_user_args().has("cat"))
	checkpoint = region.location(Region.START, 0.08)
	courier.stand_at(checkpoint)
	add_child(pivot)
	pivot.position = courier.position + Vector3.UP * 1.35
	pivot.add_child(arm)
	arm.rotation.x = -0.21
	arm.spring_length = 4.5
	arm.collision_mask = 1
	arm.add_child(camera)
	camera.fov = 68
	camera.current = true
	camera.far = 600
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(status)
	status.position = Vector2(24, 20)
	status.add_theme_font_size_override("font_size", 19)
	status.add_theme_color_override("font_shadow_color", Color(0.06, 0.08, 0.07, 0.9))
	status.add_theme_constant_override("shadow_outline_size", 5)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				mouse_captured = not mouse_captured
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE
			KEY_SPACE:
				if mouse_captured: courier.jump = true
			KEY_F2:
				courier.stand_at(checkpoint)
			KEY_F3:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().change_scene_to_file("res://TestGround.tscn")
	if event is InputEventMouseMotion and mouse_captured:
		yaw -= event.relative.x * 0.003
		arm.rotation.x = clampf(arm.rotation.x - event.relative.y * 0.003, -1.05, 0.45)

func key(code: Key) -> int:
	return int(mouse_captured and Input.is_physical_key_pressed(code))

func _physics_process(dt: float) -> void:
	courier.move = Vector2(key(KEY_D) - key(KEY_A), key(KEY_S) - key(KEY_W)).limit_length()
	courier.flags = key(KEY_SHIFT) + 2 * key(KEY_CTRL) + int(balance_help) * Courier.ASSIST
	if mouse_captured:
		courier.flags |= 4 * int(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		courier.flags |= 8 * int(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	courier.yaw = yaw
	courier.step(dt, region)
	courier.animate(dt)
	region.update_water_visuals(dt, [courier], [], null)
	if courier.is_on_floor() and absf(courier.position.z + 20) > 16 and region.road_distance(courier.position.x, courier.position.z) < 3 and absf(courier.position.z) < 340:
		checkpoint = courier.position
	if absf(courier.position.x) > 177 or absf(courier.position.z) > 357:
		courier.stand_at(checkpoint)
	pivot.position = pivot.position.lerp(courier.position + Vector3.UP * 1.35, minf(dt * 12.0, 1.0))
	pivot.rotation.y = lerp_angle(pivot.rotation.y, yaw, minf(dt * 15.0, 1.0))
	var post := region.location(Region.POST)
	var towards := Vector2(post.x - courier.position.x, post.z - courier.position.z)
	status.text = "ЛЕСНОЕ  /  ПОЧТА № 17\n%.0f м   ·   %s\n\nWASD  •  Shift  •  Пробел\nF3 — полигон" % [towards.length(), region.surface(courier.position)]
