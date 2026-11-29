extends SceneTree

const MainScene = preload("res://main.tscn")
const BattleScript = preload("res://battle.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene = MainScene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var input := _find_first(scene, "LineEdit") as LineEdit
	var battle: BattleScript = scene.battle
	_check(scene.pet_mode, "Game should start in desktop pet mode")
	_check(scene.pet_ui.visible, "Desktop pet should be visible")
	_check(not scene.game_margin.visible, "Full battle UI should be hidden in pet mode")
	_check(root.size == scene.PET_SIZE, "Pet window should use the compact viewport")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS), "Pet window should not take keyboard focus")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS), "Pet window should be borderless")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "Pet window should stay on top")
	var pet_enemy_hp: int = battle.enemy_hp
	battle.tick(2.1)
	await process_frame
	_check(battle.enemy_hp < pet_enemy_hp, "Auto battle should continue in desktop pet mode")
	var pet_image := root.get_texture().get_image()
	var pet_path := ProjectSettings.globalize_path("user://ui_pet.png")
	_check(pet_image.save_png(pet_path) == OK, "Desktop pet screenshot should save")
	scene.pet_ui.expand_requested.emit()
	await process_frame
	await process_frame
	_check(not scene.pet_mode, "Pet double-click action should expand the game")
	_check(scene.game_margin.visible, "Expanded game should show the battle UI")
	_check(root.size == scene.GAME_SIZE, "Expanded window should use the game viewport")
	_check(not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS), "Expanded game should accept keyboard focus")
	_check(not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS), "Expanded game should restore window borders")
	_check(not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "Expanded game should stop floating above other apps")
	_check(input != null, "Typing input should exist")
	_check(input.has_focus(), "Typing input should receive focus")
	_check(scene.target_label.text == battle.current_word, "Target label should match the current word")
	var enemy_hp: int = battle.enemy_hp
	input.text = battle.current_word.to_lower()
	input.text_changed.emit(input.text)
	await process_frame
	_check(battle.enemy_hp < enemy_hp, "UI typing should trigger a spell")
	_check(input.text.is_empty(), "Completed input should clear for the next word")
	input.text = "ZZZZ"
	input.text_changed.emit(input.text)
	await process_frame
	_check(not input.text.is_empty(), "Invalid input should remain editable")
	input.text = ""
	input.text_changed.emit(input.text)
	await process_frame
	var guard := 0
	while battle.mode != BattleScript.Mode.ULTIMATE and guard < 12:
		input.text = battle.current_word
		input.text_changed.emit(input.text)
		await process_frame
		guard += 1
	_check(battle.mode == BattleScript.Mode.ULTIMATE, "UI should switch to ultimate phrase")
	_check(scene.target_label.text == BattleScript.ULTIMATE_PHRASE, "Ultimate label should show the full phrase")
	var image := root.get_texture().get_image()
	var screenshot_path := ProjectSettings.globalize_path("user://ui_smoke.png")
	_check(image.save_png(screenshot_path) == OK, "Rendered UI screenshot should save")
	input.text = BattleScript.ULTIMATE_PHRASE
	input.text_changed.emit(input.text)
	await process_frame
	await process_frame
	_check(battle.is_finished(), "Ultimate phrase should finish the prototype fight")
	_check(scene.victory_panel.visible, "Victory panel should be visible")
	var victory_image := root.get_texture().get_image()
	var victory_path := ProjectSettings.globalize_path("user://ui_victory.png")
	_check(victory_image.save_png(victory_path) == OK, "Victory UI screenshot should save")
	scene.next_button.pressed.emit()
	await process_frame
	_check(battle.monster_index == 1, "Next button should start the second monster")
	_check(not scene.victory_panel.visible, "Next battle should hide the victory panel")
	_check(input.has_focus(), "Next battle should restore typing focus")
	scene.enter_pet_mode()
	await process_frame
	await process_frame
	_check(scene.pet_mode, "Return button should restore desktop pet mode")
	_check(not scene.game_margin.visible, "Pet mode should hide the battle UI again")
	_check(root.size == scene.PET_SIZE, "Returning to pet mode should restore the compact viewport")
	_check(not input.has_focus(), "Pet mode should release typing focus")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS), "Returned pet window should stop taking focus")
	print("UI smoke tests: %d checks, %d failures" % [checks, failures])
	print("Pet screenshot: %s" % pet_path)
	print("Screenshot: %s" % screenshot_path)
	print("Victory screenshot: %s" % victory_path)
	scene.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _find_first(node: Node, type_name: String) -> Node:
	if node.is_class(type_name):
		return node
	for child in node.get_children():
		var found := _find_first(child, type_name)
		if found != null:
			return found
	return null
