extends Control

const BattleScript = preload("res://battle.gd")
const ArenaScript = preload("res://arena.gd")
const PetScript = preload("res://pet.gd")

const PET_SIZE := Vector2i(200, 220)
const GAME_SIZE := Vector2i(1280, 720)

const TEXT_COLOR := Color("#eaf2ff")
const MUTED_COLOR := Color("#8e9bb3")
const JADE := Color("#62d7ad")
const GOLD := Color("#ffd166")
const RED := Color("#ff7b86")
const PANEL := Color("#172235")
const PANEL_DARK := Color("#111a2a")
const BORDER := Color("#2b3a52")
const MONSTER_COLORS: Array[Color] = [Color("#8bd6b3"), Color("#75c896"), Color("#9baee8")]

var battle: BattleScript = BattleScript.new()
var arena: ArenaScript = ArenaScript.new()
var pet_ui: PetScript
var game_background: ColorRect
var game_margin: MarginContainer
var pet_mode := true
var pet_position := Vector2i(-1, -1)
var input: LineEdit
var target_label: Label
var typed_label: Label
var mode_label: Label
var enemy_name_label: Label
var enemy_hp_bar: ProgressBar
var player_hp_bar: ProgressBar
var mana_bar: ProgressBar
var combo_label: Label
var difficulty_label: Label
var words_label: Label
var damage_label: Label
var log_label: Label
var header_status: Label
var victory_panel: PanelContainer
var victory_title: Label
var victory_summary: Label
var next_button: Button
var syncing_input := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	_setup_theme()
	_build_ui()
	_connect_battle()
	start_battle(0)
	enter_pet_mode()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if pet_mode:
			get_tree().quit()
		else:
			enter_pet_mode()


func _process(_delta: float) -> void:
	battle.tick(_delta)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 and not pet_mode:
			enter_pet_mode()
		elif event.keycode == KEY_F2:
			start_battle(battle.monster_index)


func start_battle(index: int) -> void:
	syncing_input = true
	input.clear()
	syncing_input = false
	battle.start_battle(index)


func enter_pet_mode() -> void:
	if not pet_mode:
		pet_position = DisplayServer.window_get_position()
	pet_mode = true
	input.release_focus()
	game_background.hide()
	game_margin.hide()
	victory_panel.hide()
	pet_ui.show()
	get_window().content_scale_size = PET_SIZE
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, true)
	DisplayServer.window_set_size(PET_SIZE)
	if pet_position.x < 0 or pet_position.y < 0:
		var screen := DisplayServer.get_primary_screen()
		pet_position = DisplayServer.screen_get_position(screen) + DisplayServer.screen_get_size(screen) - PET_SIZE - Vector2i(36, 72)
	DisplayServer.window_set_position(pet_position)
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array([
		Vector2.ZERO,
		Vector2(PET_SIZE.x, 0),
		Vector2(PET_SIZE),
		Vector2(0, PET_SIZE.y)
	]))
	_refresh_pet_status()


func expand_game() -> void:
	if not pet_mode:
		return
	pet_position = DisplayServer.window_get_position()
	pet_mode = false
	pet_ui.hide()
	game_background.show()
	game_margin.show()
	get_window().content_scale_size = GAME_SIZE
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
	DisplayServer.window_set_size(GAME_SIZE)
	var screen := DisplayServer.window_get_current_screen()
	var screen_position := DisplayServer.screen_get_position(screen)
	var screen_size := DisplayServer.screen_get_size(screen)
	DisplayServer.window_set_position(screen_position + (screen_size - GAME_SIZE) / 2)
	DisplayServer.window_set_mouse_passthrough([])
	input.grab_focus()


func _refresh_pet_status() -> void:
	var ratio := float(battle.enemy_hp) / maxf(1.0, battle.enemy_max_hp)
	pet_ui.set_status(battle.player_hp, battle.player_max_hp, battle.mana, battle.mana_max, battle.enemy_name, ratio)


func _setup_theme() -> void:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "Arial"])
	var game_theme := Theme.new()
	game_theme.default_font = system_font
	game_theme.default_font_size = 16
	theme = game_theme


func _build_ui() -> void:
	game_background = ColorRect.new()
	game_background.color = Color("#0b111c")
	game_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(game_background)
	game_margin = MarginContainer.new()
	game_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_margin.add_theme_constant_override("margin_left", 24)
	game_margin.add_theme_constant_override("margin_right", 24)
	game_margin.add_theme_constant_override("margin_top", 20)
	game_margin.add_theme_constant_override("margin_bottom", 20)
	add_child(game_margin)
	var root := _vbox(14)
	game_margin.add_child(root)
	root.add_child(_build_header())
	var body := _hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_monster_panel())
	body.add_child(_build_battle_panel())
	body.add_child(_build_status_panel())
	root.add_child(_build_typing_panel())
	pet_ui = PetScript.new()
	pet_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pet_ui.expand_requested.connect(expand_game)
	pet_ui.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(pet_ui)
	_build_victory_panel()


func _build_header() -> HBoxContainer:
	var header := _hbox(14)
	var title_box := _vbox(0)
	header.add_child(title_box)
	var title := _label("键仙录", 30, TEXT_COLOR)
	title_box.add_child(title)
	var subtitle := _label("The Typing Immortal · 核心战斗原型", 13, MUTED_COLOR)
	title_box.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header_status = _label("自动攻击 + 单词施法 + 短句大招", 14, JADE)
	header_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(header_status)
	var return_button := Button.new()
	return_button.text = "返回桌宠"
	return_button.custom_minimum_size = Vector2(96, 36)
	_style_button(return_button, Color("#213149"), JADE)
	return_button.pressed.connect(enter_pet_mode)
	header.add_child(return_button)
	return header


func _build_monster_panel() -> PanelContainer:
	var panel := _panel(PANEL)
	panel.custom_minimum_size = Vector2(190, 0)
	var box := _vbox(12)
	_panel_content(panel, box, 16)
	box.add_child(_label("选择妖兽", 18, TEXT_COLOR))
	var names := ["野兔妖", "青竹蛇", "山狼妖"]
	var health := [180, 300, 450]
	for index in range(names.size()):
		var button := Button.new()
		button.text = "%02d  %s\n生命 %d" % [index + 1, names[index], health[index]]
		button.custom_minimum_size = Vector2(0, 58)
		button.add_theme_font_size_override("font_size", 15)
		_style_button(button, Color("#213149"), JADE)
		button.pressed.connect(start_battle.bind(index))
		box.add_child(button)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(_label("角色属性", 16, TEXT_COLOR))
	box.add_child(_label("攻击 10  灵力 10\n防御 5  暴击 5%", 14, MUTED_COLOR))
	box.add_child(_label("F2 重新开始当前战斗", 12, MUTED_COLOR))
	return panel


func _build_battle_panel() -> VBoxContainer:
	var box := _vbox(10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var enemy_hud := _panel(PANEL_DARK)
	enemy_hud.custom_minimum_size = Vector2(0, 58)
	var enemy_row := _hbox(12)
	_panel_content(enemy_hud, enemy_row, 14)
	enemy_name_label = _label("野兔妖", 18, TEXT_COLOR)
	enemy_name_label.custom_minimum_size = Vector2(110, 0)
	enemy_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	enemy_row.add_child(enemy_name_label)
	enemy_hp_bar = _progress_bar(RED)
	enemy_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enemy_row.add_child(enemy_hp_bar)
	box.add_child(enemy_hud)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.custom_minimum_size = Vector2(360, 250)
	box.add_child(arena)
	var player_hud := _panel(PANEL_DARK)
	player_hud.custom_minimum_size = Vector2(0, 58)
	var player_row := _hbox(12)
	_panel_content(player_hud, player_row, 14)
	var player_name := _label("键仙 · 炼气", 17, JADE)
	player_name.custom_minimum_size = Vector2(110, 0)
	player_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	player_row.add_child(player_name)
	player_hp_bar = _progress_bar(JADE)
	player_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	player_row.add_child(player_hp_bar)
	box.add_child(player_hud)
	return box


func _build_status_panel() -> PanelContainer:
	var panel := _panel(PANEL)
	panel.custom_minimum_size = Vector2(238, 0)
	var box := _vbox(10)
	_panel_content(panel, box, 16)
	box.add_child(_label("战斗状态", 18, TEXT_COLOR))
	combo_label = _label("连击 0 / 30", 22, GOLD)
	box.add_child(combo_label)
	box.add_child(_label("灵力", 13, MUTED_COLOR))
	mana_bar = _progress_bar(Color("#73a7ff"))
	box.add_child(mana_bar)
	difficulty_label = _label("单词难度：简单", 14, TEXT_COLOR)
	box.add_child(difficulty_label)
	words_label = _label("完成单词：0", 14, MUTED_COLOR)
	box.add_child(words_label)
	damage_label = _label("累计伤害：0", 14, MUTED_COLOR)
	box.add_child(damage_label)
	box.add_child(_label("战斗记录", 13, MUTED_COLOR))
	log_label = _label("准备进入战斗……", 13, TEXT_COLOR)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.custom_minimum_size = Vector2(0, 76)
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(log_label)
	box.add_child(_label("自动攻击持续进行。打错不会清空连击，退格即可修正。", 12, MUTED_COLOR))
	return panel


func _build_typing_panel() -> PanelContainer:
	var panel := _panel(Color("#152238"), Color("#3b5271"))
	panel.custom_minimum_size = Vector2(0, 184)
	var box := _vbox(4)
	_panel_content(panel, box, 16)
	mode_label = _label("单词施法", 13, JADE)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(mode_label)
	target_label = _label("FIRE", 42, TEXT_COLOR)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.custom_minimum_size = Vector2(0, 58)
	box.add_child(target_label)
	typed_label = _label("_", 18, MUTED_COLOR)
	typed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	typed_label.custom_minimum_size = Vector2(0, 26)
	box.add_child(typed_label)
	input = LineEdit.new()
	input.placeholder_text = "TYPE HERE"
	input.custom_minimum_size = Vector2(0, 46)
	input.add_theme_font_size_override("font_size", 22)
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.max_length = 32
	input.add_theme_stylebox_override("normal", _style(Color("#0d1523"), Color("#4a6383"), 8))
	input.add_theme_stylebox_override("focus", _style(Color("#0d1523"), JADE, 8))
	input.add_theme_color_override("font_color", TEXT_COLOR)
	input.add_theme_color_override("font_placeholder_color", MUTED_COLOR)
	input.add_theme_color_override("caret_color", JADE)
	input.text_changed.connect(_on_input_changed)
	box.add_child(input)
	var hint := _label("连续正确会提高单词难度；灵力满后自动进入大招输入。", 12, MUTED_COLOR)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	return panel


func _build_victory_panel() -> void:
	victory_panel = _panel(Color("#18263b"), GOLD)
	victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	victory_panel.offset_left = -230
	victory_panel.offset_top = -150
	victory_panel.offset_right = 230
	victory_panel.offset_bottom = 150
	victory_panel.visible = false
	add_child(victory_panel)
	var box := _vbox(14)
	_panel_content(victory_panel, box, 26)
	victory_title = _label("战斗胜利", 30, GOLD)
	victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(victory_title)
	victory_summary = _label("", 15, TEXT_COLOR)
	victory_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_summary.custom_minimum_size = Vector2(0, 80)
	box.add_child(victory_summary)
	next_button = Button.new()
	next_button.text = "挑战下一只妖兽"
	next_button.custom_minimum_size = Vector2(0, 46)
	_style_button(next_button, Color("#285847"), JADE)
	next_button.pressed.connect(_on_next_pressed)
	box.add_child(next_button)
	var retry := Button.new()
	retry.text = "再次挑战"
	retry.custom_minimum_size = Vector2(0, 40)
	_style_button(retry, Color("#26354e"), BORDER)
	retry.pressed.connect(func() -> void: start_battle(battle.monster_index))
	box.add_child(retry)


func _connect_battle() -> void:
	battle.word_changed.connect(_on_word_changed)
	battle.player_hp_changed.connect(_on_player_hp_changed)
	battle.enemy_hp_changed.connect(_on_enemy_hp_changed)
	battle.mana_changed.connect(_on_mana_changed)
	battle.combo_changed.connect(_on_combo_changed)
	battle.battle_started.connect(_on_battle_started)
	battle.battle_ended.connect(_on_battle_ended)
	battle.attack_performed.connect(_on_attack_performed)
	battle.enemy_attacked.connect(_on_enemy_attacked)
	battle.notice.connect(_on_notice)


func _on_input_changed(new_text: String) -> void:
	if syncing_input:
		return
	var result := battle.report_typing(new_text)
	if result == BattleScript.InputResult.COMPLETE:
		syncing_input = true
		input.clear()
		syncing_input = false
		if battle.is_finished():
			input.release_focus()
		else:
			input.grab_focus()


func _on_battle_started(index: int) -> void:
	victory_panel.visible = false
	input.editable = true
	input.placeholder_text = "TYPE HERE"
	enemy_name_label.text = battle.enemy_name
	arena.set_monster(index, MONSTER_COLORS[index])
	words_label.text = "完成单词：0"
	damage_label.text = "累计伤害：0"
	_refresh_pet_status()
	_on_word_changed(battle.get_target(), "", battle.get_mode_name())
	if not pet_mode:
		input.grab_focus()


func _on_word_changed(target: String, typed: String, mode_name: String) -> void:
	target_label.text = target
	target_label.add_theme_font_size_override("font_size", 34 if mode_name.contains("终极") else 42)
	mode_label.text = "%s · %s" % [mode_name, battle.get_difficulty_name()] if mode_name == "单词施法" else mode_name
	typed_label.text = typed if not typed.is_empty() else "_"
	typed_label.modulate = JADE if target.begins_with(typed) else RED


func _on_player_hp_changed(current: int, maximum: int) -> void:
	player_hp_bar.max_value = maximum
	player_hp_bar.value = current
	_refresh_pet_status()


func _on_enemy_hp_changed(current: int, maximum: int) -> void:
	enemy_hp_bar.max_value = maximum
	enemy_hp_bar.value = current
	_refresh_pet_status()


func _on_mana_changed(current: int, maximum: int) -> void:
	mana_bar.max_value = maximum
	mana_bar.value = current
	_refresh_pet_status()


func _on_combo_changed(current: int, maximum: int) -> void:
	combo_label.text = "连击 %d / %d" % [current, maximum]
	words_label.text = "完成单词：%d" % battle.total_words
	damage_label.text = "累计伤害：%d" % battle.total_damage
	difficulty_label.text = "单词难度：%s" % battle.get_difficulty_name()


func _on_attack_performed(kind: String, damage: int, critical: bool) -> void:
	arena.player_attack(critical, kind == "ultimate")
	arena.add_damage_number("enemy", damage, critical)
	words_label.text = "完成单词：%d" % battle.total_words
	damage_label.text = "累计伤害：%d" % battle.total_damage


func _on_enemy_attacked(damage: int, attack_name: String) -> void:
	arena.enemy_attack()
	arena.add_damage_number("player", damage, false)
	log_label.text = "%s造成 %d 点伤害。" % [attack_name, damage]


func _on_notice(message: String) -> void:
	log_label.text = message


func _on_battle_ended(won: bool) -> void:
	input.editable = false
	input.release_focus()
	words_label.text = "完成单词：%d" % battle.total_words
	damage_label.text = "累计伤害：%d" % battle.total_damage
	if won:
		var rewards := battle.get_rewards()
		victory_title.text = "战斗胜利"
		victory_title.modulate = GOLD
		victory_summary.text = "击败%s\n经验 +%d  灵石 +%d\n完成 %d 个单词，造成 %d 点伤害" % [battle.enemy_name, rewards["exp"], rewards["stones"], battle.total_words, battle.total_damage]
	else:
		victory_title.text = "修炼受阻"
		victory_title.modulate = RED
		victory_summary.text = "你已被击败，但不会掉落等级或装备。\n完成 %d 个单词，造成 %d 点伤害" % [battle.total_words, battle.total_damage]
	next_button.text = "挑战下一只妖兽" if battle.monster_index < battle.monsters.size() - 1 else "再次挑战山狼妖"
	victory_panel.visible = not pet_mode
	if not pet_mode:
		next_button.grab_focus()


func _on_next_pressed() -> void:
	var next_index := battle.monster_index + 1
	if next_index >= battle.monsters.size():
		next_index = battle.monster_index
	start_battle(next_index)


func _vbox(separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


func _hbox(separation: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _panel(color: Color, border: Color = BORDER) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(color, border, 12))
	return panel


func _panel_content(panel: PanelContainer, child: Control, margin: int) -> void:
	var container := MarginContainer.new()
	container.add_theme_constant_override("margin_left", margin)
	container.add_theme_constant_override("margin_right", margin)
	container.add_theme_constant_override("margin_top", margin)
	container.add_theme_constant_override("margin_bottom", margin)
	panel.add_child(container)
	container.add_child(child)


func _style(background: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _style_button(button: Button, background: Color, border: Color) -> void:
	button.add_theme_stylebox_override("normal", _style(background, border, 8))
	button.add_theme_stylebox_override("hover", _style(background.lightened(0.08), border, 8))
	button.add_theme_stylebox_override("pressed", _style(background.darkened(0.08), border, 8))
	button.add_theme_stylebox_override("focus", _style(background, border.lightened(0.2), 8))
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", TEXT_COLOR)
	button.add_theme_color_override("font_pressed_color", TEXT_COLOR)


func _progress_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.add_theme_stylebox_override("background", _style(Color("#0b1320"), BORDER, 7))
	bar.add_theme_stylebox_override("fill", _style(color, color, 7))
	return bar
