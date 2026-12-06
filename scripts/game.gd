extends Node2D

# First playable prototype. Art is intentionally drawn in code until the
# approved motorcycle/rider reference sheets are imported as separate sprites.

const VIEW_W := 1280.0
const VIEW_H := 720.0
const GRAVITY := 1500.0
const DRIVE := 1050.0
const BRAKE := 1500.0
const MAX_SPEED := 850.0
const WHEELBASE := 190.0

var bike_pos := Vector2(260, 490)
var bike_vel := Vector2.ZERO
var bike_angle := 0.0
var angular_velocity := 0.0
var on_ground := true
var throttle := false
var braking := false
var lean_left := false
var lean_right := false
var selected_map := 0
var camera_x := 0.0
var touch_controls: Dictionary = {}
var buttons := {
	"brake": Rect2(40, 570, 170, 105),
	"lean_left": Rect2(230, 590, 135, 85),
	"lean_right": Rect2(375, 590, 135, 85),
	"gas": Rect2(1060, 555, 180, 120),
	"map": Rect2(1080, 25, 150, 55)
}
var map_names := ["ПРОМЗОНА", "МОТОТРАССА", "ЛЕСНАЯ ДОРОГА"]

func _ready() -> void:
	_setup_touch_controls()
	set_process(true)
	queue_redraw()

func _setup_touch_controls() -> void:
	# Touch zones are handled in _input; the same controls also support keyboard.
	pass

func _physics_process(delta: float) -> void:
	var gas := throttle or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var brake := braking or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var left := lean_left or Input.is_key_pressed(KEY_Q)
	var right := lean_right or Input.is_key_pressed(KEY_E)

	if gas:
		bike_vel.x += DRIVE * delta
	if brake:
		bike_vel.x = move_toward(bike_vel.x, 0.0, BRAKE * delta)
	bike_vel.x = clampf(bike_vel.x, -180.0, MAX_SPEED)

	bike_vel.y += GRAVITY * delta
	if not on_ground:
		if left:
			angular_velocity -= 2.8 * delta
		if right:
			angular_velocity += 2.8 * delta
	angular_velocity = clampf(angular_velocity, -2.7, 2.7)
	bike_angle += angular_velocity * delta
	bike_pos += bike_vel * delta

	var ground_y := _ground_height(bike_pos.x)
	if bike_pos.y >= ground_y:
		bike_pos.y = ground_y
		bike_vel.y = 0.0
		on_ground = true
		angular_velocity = move_toward(angular_velocity, 0.0, 4.0 * delta)
		bike_angle = lerp_angle(bike_angle, 0.0, 5.0 * delta)
	else:
		on_ground = false

	if bike_pos.x < camera_x + 180.0:
		bike_pos.x = camera_x + 180.0
	camera_x = maxf(0.0, bike_pos.x - 360.0)
	queue_redraw()

func _ground_height(world_x: float) -> float:
	# Map 1 keeps the container section as a straight road; no ramp is placed there.
	if selected_map == 0:
		return 505.0
	if selected_map == 1:
		return 510.0 + sin(world_x * 0.004) * 22.0
	return 510.0 + sin(world_x * 0.0025) * 12.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_set_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_set_touch(event.index, event.position, true)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_M:
		selected_map = (selected_map + 1) % map_names.size()

func _set_touch(index: int, screen_pos: Vector2, pressed: bool) -> void:
	if not pressed:
		touch_controls.erase(index)
	else:
		touch_controls[index] = screen_pos
	_update_touch_states()

func _update_touch_states() -> void:
	throttle = false
	braking = false
	lean_left = false
	lean_right = false
	for point in touch_controls.values():
		if buttons.gas.has_point(point):
			throttle = true
		elif buttons.brake.has_point(point):
			braking = true
		elif buttons.lean_left.has_point(point):
			lean_left = true
		elif buttons.lean_right.has_point(point):
			lean_right = true
		elif buttons.map.has_point(point):
			selected_map = (selected_map + 1) % map_names.size()
			touch_controls.clear()
			break

func _draw() -> void:
	_draw_background()
	_draw_map()
	_draw_bike()
	_draw_hud()

func _draw_background() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color("#aab8c0"))
	draw_rect(Rect2(0, 0, VIEW_W, 390), Color("#c7d0d2"))
	draw_rect(Rect2(0, 390, VIEW_W, 130), Color("#89969a"))
	for i in range(9):
		var x := float(i * 190) - fposmod(camera_x * 0.35, 190.0)
		draw_rect(Rect2(x, 300, 90, 90), Color("#77858b"))
		draw_rect(Rect2(x + 12, 315, 66, 60), Color("#9eaaad"))

func _draw_map() -> void:
	if selected_map == 0:
		# Industrial/container road: straight section, containers remain, no ramp.
		for i in range(6):
			var x := float(i * 245) - fposmod(camera_x, 245.0)
			var col := Color("#526b78") if i % 2 == 0 else Color("#6d7478")
			draw_rect(Rect2(x, 355, 210, 145), col)
			draw_rect(Rect2(x + 8, 363, 194, 129), Color(1, 1, 1, 0.06), false, 2)
			for seam in range(1, 5):
				draw_line(Vector2(x + seam * 40, 365), Vector2(x + seam * 40, 490), Color(0.12, 0.18, 0.22, 0.35), 2)
	elif selected_map == 1:
		for i in range(8):
			var x := float(i * 210) - fposmod(camera_x * 0.8, 210.0)
			draw_rect(Rect2(x, 400, 150, 95), Color("#66744d"))
			draw_circle(Vector2(x + 65, 390), 42, Color("#536d45"))
			draw_circle(Vector2(x + 105, 380), 35, Color("#607d4c"))
	else:
		for i in range(10):
			var x := float(i * 180) - fposmod(camera_x * 0.45, 180.0)
			draw_rect(Rect2(x + 25, 260, 24, 245), Color("#455d49"))
			draw_circle(Vector2(x + 37, 245), 75, Color("#46634b"))
			draw_circle(Vector2(x + 4, 275), 48, Color("#52704f"))

	var road_y := 505.0 if selected_map == 0 else 510.0
	draw_rect(Rect2(0, road_y, VIEW_W, VIEW_H - road_y), Color("#34383b"))
	draw_line(Vector2(0, road_y), Vector2(VIEW_W, road_y), Color("#d0d0c8"), 5)
	for i in range(12):
		var x := float(i * 150) - fposmod(camera_x, 150.0)
		draw_rect(Rect2(x, road_y + 68, 75, 5), Color("#d5d0b9"))

func _draw_bike() -> void:
	var p := bike_pos - Vector2(camera_x, 0)
	var transform := Transform2D(bike_angle, p)
	var rear := transform * Vector2(-WHEELBASE * 0.5, 0)
	var front := transform * Vector2(WHEELBASE * 0.5, 0)
	draw_circle(rear, 39, Color("#15191c"))
	draw_circle(front, 39, Color("#15191c"))
	draw_circle(rear, 25, Color("#aab0b3"))
	draw_circle(front, 25, Color("#aab0b3"))
	draw_circle(rear, 8, Color("#343b40"))
	draw_circle(front, 8, Color("#343b40"))
	var frame := PackedVector2Array([
		transform * Vector2(-82, -5),
		transform * Vector2(-35, -65),
		transform * Vector2(55, -62),
		transform * Vector2(83, -5),
		transform * Vector2(-82, -5)
	])
	draw_colored_polygon(frame, Color("#bd292d"))
	draw_line(transform * Vector2(-35, -65), transform * Vector2(15, -5), Color("#20272b"), 13)
	draw_line(transform * Vector2(15, -5), transform * Vector2(55, -62), Color("#20272b"), 12)
	draw_line(transform * Vector2(55, -62), transform * Vector2(85, -5), Color("#bfc5c7"), 8)
	draw_line(transform * Vector2(-30, -73), transform * Vector2(20, -73), Color("#171b1e"), 9)
	# Rider silhouette and motocross-style helmet placeholder.
	draw_line(transform * Vector2(-10, -70), transform * Vector2(-5, -132), Color("#20272c"), 23)
	draw_line(transform * Vector2(-5, -132), transform * Vector2(38, -92), Color("#20272c"), 18)
	draw_line(transform * Vector2(-5, -132), transform * Vector2(-45, -90), Color("#20272c"), 18)
	draw_circle(transform * Vector2(-8, -153), 24, Color("#d6d9d8"))
	draw_colored_polygon(PackedVector2Array([
		transform * Vector2(-32, -164), transform * Vector2(-7, -183),
		transform * Vector2(18, -164), transform * Vector2(31, -157),
		transform * Vector2(-5, -154)
	]), Color("#252c31"))

func _draw_hud() -> void:
	draw_rect(Rect2(28, 24, 270, 72), Color(0.04, 0.06, 0.08, 0.78), true, 12)
	draw_string(ThemeDB.fallback_font, Vector2(48, 54), "MOTO STUNT 2D", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(48, 80), "СКОРОСТЬ  %03d" % int(absf(bike_vel.x) * 0.22), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d5dadd"))
	draw_rect(buttons.map, Color(0.04, 0.06, 0.08, 0.78), true, 12)
	draw_string(ThemeDB.fallback_font, Vector2(1100, 60), "КАРТА  >", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	_draw_button(buttons.brake, "ТОРМОЗ")
	_draw_button(buttons.lean_left, "НАКЛОН  ◀")
	_draw_button(buttons.lean_right, "НАКЛОН  ▶")
	_draw_button(buttons.gas, "ГАЗ")

func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color(0.04, 0.06, 0.08, 0.72), true, 16)
	draw_rect(rect, Color(0.8, 0.84, 0.85, 0.65), false, 2, true)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, rect.size.y * 0.58), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
