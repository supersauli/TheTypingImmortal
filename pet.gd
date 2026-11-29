class_name DesktopPet
extends Control

signal expand_requested
signal quit_requested

var hp := 120
var max_hp := 120
var mana := 20
var max_mana := 100
var realm_name := "炼气"
var enemy_name := "野兔妖"
var enemy_hp_ratio := 1.0
var time := 0.0
var wave_time := 0.0
var dragging := false
var drag_start_screen := Vector2.ZERO
var drag_start_window := Vector2i.ZERO
var menu: PopupMenu


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "拖动移动 · 双击展开 · 右键菜单"
	menu = PopupMenu.new()
	menu.add_item("展开战斗", 0)
	menu.add_separator()
	menu.add_item("退出游戏", 1)
	menu.id_pressed.connect(_on_menu_id)
	add_child(menu)


func _process(delta: float) -> void:
	time += delta
	wave_time = maxf(0.0, wave_time - delta)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				expand_requested.emit()
			elif event.pressed:
				dragging = true
				wave_time = 0.8
				drag_start_screen = event.screen_position
				drag_start_window = DisplayServer.window_get_position()
			else:
				dragging = false
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			menu.position = Vector2i(event.global_position)
			menu.popup()
	elif event is InputEventMouseMotion and dragging:
		var offset := Vector2i(event.screen_position - drag_start_screen)
		DisplayServer.window_set_position(drag_start_window + offset)


func set_status(current_hp: int, maximum_hp: int, current_mana: int, maximum_mana: int, target_name: String, target_hp_ratio: float) -> void:
	hp = current_hp
	max_hp = maximum_hp
	mana = current_mana
	max_mana = maximum_mana
	enemy_name = target_name
	enemy_hp_ratio = target_hp_ratio
	queue_redraw()


func _on_menu_id(id: int) -> void:
	if id == 0:
		expand_requested.emit()
	elif id == 1:
		quit_requested.emit()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var font := get_theme_default_font()
	var jade := Color("#62d7ad")
	var gold := Color("#ffd166")
	var red := Color("#ff7b86")
	var blue := Color("#73a7ff")
	draw_circle(Vector2(100, 137), 62, Color(0.25, 0.65, 0.52, 0.08))
	draw_rect(Rect2(22, 16, 156, 7), Color("#1a2638"))
	draw_rect(Rect2(22, 16, 156 * float(hp) / maxf(1.0, max_hp), 7), jade)
	draw_rect(Rect2(22, 29, 156, 5), Color("#1a2638"))
	draw_rect(Rect2(22, 29, 156 * float(mana) / maxf(1.0, max_mana), 5), blue)
	_draw_centered(font, "键仙 · %s" % realm_name, 54, 13, Color("#dce8f8"))
	_draw_centered(font, "自动战斗：%s" % enemy_name, 71, 11, Color("#8e9bb3"))
	draw_rect(Rect2(58, 78, 84, 3), Color("#26334a"))
	draw_rect(Rect2(58, 78, 84 * clampf(enemy_hp_ratio, 0.0, 1.0), 3), red)
	var bob := sin(time * 2.8) * 3.0
	var p := Vector2(100, 181 + bob)
	draw_circle(p + Vector2(0, 4), 31, Color(0.0, 0.0, 0.0, 0.22))
	var robe := jade
	draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -50), p + Vector2(20, -50), p + Vector2(32, -3), p + Vector2(-32, -3)]), robe)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-32, -3), p + Vector2(32, -3), p + Vector2(25, 2), p + Vector2(-25, 2)]), Color("#173d3a"))
	draw_line(p + Vector2(-18, -48), p + Vector2(16, -18), Color("#d7fff0"), 3.0)
	draw_circle(p + Vector2(0, -70), 23.0, Color("#f4cfaa"))
	draw_arc(p + Vector2(0, -73), 24.0, PI, TAU, 20, Color("#173d3a"), 8.0)
	draw_circle(p + Vector2(0, -87), 10.0, Color("#173d3a"))
	draw_line(p + Vector2(0, -94), p + Vector2(8, -110), gold, 3.0)
	draw_circle(p + Vector2(-8, -69), 2.0, Color("#173d3a"))
	draw_circle(p + Vector2(8, -69), 2.0, Color("#173d3a"))
	draw_line(p + Vector2(-4, -59), p + Vector2(4, -59), Color("#b77668"), 1.5)
	var sword_angle := -0.9 + sin(time * 8.0) * wave_time * 0.35
	var sword_start := p + Vector2(20, -43)
	var sword_end := sword_start + Vector2(cos(sword_angle), sin(sword_angle)) * 34.0
	draw_line(sword_start, sword_end, Color("#d9fff2"), 5.0)
	draw_line(sword_end, sword_end + Vector2(5, 8), gold, 4.0)
	_draw_centered(font, "拖动 · 双击展开 · 右键菜单", 211, 10, Color("#8e9bb3"))


func _draw_centered(font: Font, text: String, y: float, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
