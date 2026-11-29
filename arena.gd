class_name BattleArena
extends Control

var monster_index := 0
var monster_tint := Color("#78d6b0")
var time := 0.0
var player_hit := 0.0
var enemy_hit := 0.0
var shake := 0.0
var projectile_time := -1.0
var projectile_critical := false
var projectile_ultimate := false
var damage_numbers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	player_hit = maxf(0.0, player_hit - delta)
	enemy_hit = maxf(0.0, enemy_hit - delta)
	shake = maxf(0.0, shake - delta)
	if projectile_time >= 0.0:
		projectile_time += delta * 2.4
		if projectile_time >= 1.0:
			projectile_time = -1.0
			enemy_hit = 0.22
	for number in damage_numbers:
		number["life"] -= delta
		number["position"].y -= delta * 34.0
	damage_numbers = damage_numbers.filter(func(number: Dictionary) -> bool: return number["life"] > 0.0)
	queue_redraw()


func set_monster(index: int, tint: Color) -> void:
	monster_index = index
	monster_tint = tint
	projectile_time = -1.0
	damage_numbers.clear()
	queue_redraw()


func player_attack(critical: bool, ultimate: bool = false) -> void:
	projectile_time = 0.0
	projectile_critical = critical
	projectile_ultimate = ultimate
	shake = 0.35 if ultimate else 0.08
	queue_redraw()


func enemy_attack() -> void:
	player_hit = 0.28
	shake = maxf(shake, 0.12)
	queue_redraw()


func add_damage_number(target: String, amount: int, critical: bool) -> void:
	var anchor := _player_anchor() if target == "player" else _enemy_anchor()
	anchor += Vector2(rng_offset(), -105.0)
	damage_numbers.append({
		"position": anchor,
		"text": str(amount),
		"color": Color("#ffe08a") if critical else Color("#ffffff"),
		"critical": critical,
		"life": 0.9
	})
	queue_redraw()


func rng_offset() -> float:
	return sin(time * 91.0) * 12.0


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101827"))
	for index in range(7):
		var x := size.x * float(index) / 6.0
		draw_line(Vector2(x, 0.0), Vector2(x - 90.0, size.y), Color(0.16, 0.24, 0.31, 0.18), 1.0)
	for index in range(4):
		var y := size.y * float(index) / 3.0
		draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(0.16, 0.24, 0.31, 0.16), 1.0)
	draw_circle(Vector2(size.x * 0.5, size.y * 0.45), minf(size.x, size.y) * 0.32, Color(0.18, 0.38, 0.34, 0.12))
	draw_circle(Vector2(size.x * 0.5, size.y * 0.45), minf(size.x, size.y) * 0.22, Color(0.22, 0.48, 0.40, 0.10))
	var shake_offset := Vector2.ZERO
	if shake > 0.0:
		shake_offset = Vector2(sin(time * 87.0), cos(time * 71.0)) * shake * 18.0
	draw_set_transform(shake_offset)
	var player_pos := _player_anchor()
	var enemy_pos := _enemy_anchor()
	_draw_shadow(player_pos + Vector2(0.0, 4.0), 42.0)
	_draw_shadow(enemy_pos + Vector2(0.0, 4.0), 48.0)
	_draw_player(player_pos)
	_draw_monster(enemy_pos)
	if projectile_time >= 0.0:
		_draw_projectile()
	draw_set_transform(Vector2.ZERO)
	for number in damage_numbers:
		var font_size := 28 if number["critical"] else 22
		var text: String = number["text"]
		var position: Vector2 = number["position"]
		draw_string(ThemeDB.fallback_font, position + Vector2(1.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(0.0, 0.0, 0.0, 0.7))
		draw_string(ThemeDB.fallback_font, position, text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, number["color"])


func _player_anchor() -> Vector2:
	return Vector2(maxf(88.0, size.x * 0.19), size.y - 54.0)


func _enemy_anchor() -> Vector2:
	return Vector2(size.x - maxf(92.0, size.x * 0.19), size.y - 54.0)


func _draw_shadow(position: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(position + Vector2(cos(angle) * radius, sin(angle) * radius * 0.22))
	draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.3))


func _draw_player(position: Vector2) -> void:
	var bob := sin(time * 2.8) * 3.0
	var p := position + Vector2(0.0, bob)
	var hit := player_hit > 0.0
	var robe := Color("#ff9c9c") if hit else Color("#62d7ad")
	var dark := Color("#173d3a")
	draw_colored_polygon(PackedVector2Array([p + Vector2(-20.0, -50.0), p + Vector2(20.0, -50.0), p + Vector2(32.0, -3.0), p + Vector2(-32.0, -3.0)]), robe)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-32.0, -3.0), p + Vector2(32.0, -3.0), p + Vector2(25.0, 2.0), p + Vector2(-25.0, 2.0)]), dark)
	draw_line(p + Vector2(-18.0, -48.0), p + Vector2(16.0, -18.0), Color("#d7fff0"), 3.0)
	draw_circle(p + Vector2(0.0, -70.0), 23.0, Color("#f4cfaa"))
	draw_arc(p + Vector2(0.0, -73.0), 24.0, PI, TAU, 20, dark, 8.0)
	draw_circle(p + Vector2(0.0, -87.0), 10.0, dark)
	draw_line(p + Vector2(0.0, -94.0), p + Vector2(8.0, -110.0), Color("#ffd166"), 3.0)
	draw_circle(p + Vector2(-8.0, -69.0), 2.0, dark)
	draw_circle(p + Vector2(8.0, -69.0), 2.0, dark)
	draw_line(p + Vector2(-4.0, -59.0), p + Vector2(4.0, -59.0), Color("#b77668"), 1.5)
	draw_line(p + Vector2(20.0, -43.0), p + Vector2(48.0, -75.0), Color("#d9fff2"), 5.0)
	draw_line(p + Vector2(46.0, -77.0), p + Vector2(51.0, -67.0), Color("#ffd166"), 4.0)


func _draw_monster(position: Vector2) -> void:
	var bob := sin(time * 2.2 + 1.7) * 3.0
	var p := position + Vector2(0.0, bob)
	var color := Color("#ffb3b3") if enemy_hit > 0.0 else monster_tint
	match monster_index:
		0:
			_draw_rabbit(p, color)
		1:
			_draw_snake(p, color)
		_:
			_draw_wolf(p, color)


func _draw_rabbit(p: Vector2, color: Color) -> void:
	var dark := Color("#315d55")
	draw_circle(p + Vector2(0.0, -33.0), 31.0, color)
	draw_circle(p + Vector2(0.0, -67.0), 24.0, color)
	draw_circle(p + Vector2(-11.0, -98.0), 9.0, color)
	draw_circle(p + Vector2(11.0, -98.0), 9.0, color)
	draw_line(p + Vector2(-11.0, -94.0), p + Vector2(-10.0, -108.0), Color("#ffc8cb"), 4.0)
	draw_line(p + Vector2(11.0, -94.0), p + Vector2(10.0, -108.0), Color("#ffc8cb"), 4.0)
	draw_circle(p + Vector2(-9.0, -68.0), 3.0, dark)
	draw_circle(p + Vector2(9.0, -68.0), 3.0, dark)
	draw_circle(p + Vector2(0.0, -60.0), 3.0, Color("#d46d7d"))
	draw_circle(p + Vector2(30.0, -29.0), 10.0, Color("#ecf9f2"))


func _draw_snake(p: Vector2, color: Color) -> void:
	var dark := Color("#234c3e")
	var points := PackedVector2Array()
	for index in range(15):
		var progress := float(index) / 14.0
		points.append(p + Vector2(-45.0 + progress * 80.0, -5.0 - sin(progress * TAU) * 16.0))
	draw_polyline(points, dark, 20.0, true)
	draw_polyline(points, color, 14.0, true)
	draw_circle(p + Vector2(38.0, -43.0 + sin(time * 2.2 + 1.7) * 3.0), 20.0, color)
	draw_circle(p + Vector2(44.0, -48.0), 3.0, Color("#ffe08a"))
	draw_line(p + Vector2(57.0, -40.0), p + Vector2(72.0, -37.0), Color("#ef6f91"), 2.0)
	draw_line(p + Vector2(72.0, -37.0), p + Vector2(77.0, -42.0), Color("#ef6f91"), 2.0)


func _draw_wolf(p: Vector2, color: Color) -> void:
	var dark := Color("#38445f")
	draw_colored_polygon(PackedVector2Array([p + Vector2(-36.0, -52.0), p + Vector2(18.0, -52.0), p + Vector2(38.0, -8.0), p + Vector2(-40.0, -8.0)]), color)
	draw_line(p + Vector2(-30.0, -30.0), p + Vector2(-59.0, -56.0), color, 12.0, true)
	draw_circle(p + Vector2(24.0, -72.0), 29.0, color)
	draw_colored_polygon(PackedVector2Array([p + Vector2(3.0, -88.0), p + Vector2(3.0, -116.0), p + Vector2(22.0, -94.0)]), color)
	draw_colored_polygon(PackedVector2Array([p + Vector2(30.0, -95.0), p + Vector2(50.0, -114.0), p + Vector2(50.0, -86.0)]), color)
	draw_colored_polygon(PackedVector2Array([p + Vector2(2.0, -69.0), p + Vector2(44.0, -62.0), p + Vector2(28.0, -45.0)]), Color("#d9e3ea"))
	draw_circle(p + Vector2(15.0, -78.0), 3.0, Color("#ffe08a"))
	draw_circle(p + Vector2(37.0, -78.0), 3.0, Color("#ffe08a"))
	draw_circle(p + Vector2(34.0, -62.0), 4.0, dark)
	draw_line(p + Vector2(-18.0, -8.0), p + Vector2(-18.0, 2.0), dark, 6.0)
	draw_line(p + Vector2(20.0, -8.0), p + Vector2(20.0, 2.0), dark, 6.0)


func _draw_projectile() -> void:
	var start := _player_anchor() + Vector2(52.0, -72.0)
	var end := _enemy_anchor() + Vector2(-28.0, -60.0)
	var position := start.lerp(end, projectile_time)
	var color := Color("#ffe08a") if projectile_ultimate else Color("#9af4d0")
	if projectile_critical:
		color = Color("#ffd166")
	for index in range(5):
		var trail_position := start.lerp(position, maxf(0.0, projectile_time - float(index) * 0.06))
		draw_circle(trail_position, (11.0 if projectile_ultimate else 7.0) - index, Color(color.r, color.g, color.b, 0.16))
	draw_circle(position, 14.0 if projectile_ultimate else 9.0, Color(color.r, color.g, color.b, 0.22))
	draw_circle(position, 5.0 if projectile_ultimate else 3.5, color)
	if projectile_ultimate:
		draw_arc(position, 23.0, 0.0, TAU, 24, color, 2.0, true)
