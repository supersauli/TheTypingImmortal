extends SceneTree

const BattleScript = preload("res://battle.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	_test_start_and_word_cast()
	_test_typo_correction()
	_test_auto_and_enemy_attacks()
	_test_monster_behaviors()
	_test_difficulty_progression()
	_test_ultimate_and_victory()
	_test_defeat()
	print("Battle tests: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _test_start_and_word_cast() -> void:
	var battle: BattleScript = BattleScript.new()
	battle.start_battle(0)
	_check(battle.enemy_name == "野兔妖", "First monster should start")
	_check(battle.enemy_hp == 180, "First monster HP should be 180")
	_check(battle.mode == BattleScript.Mode.WORD, "Battle should start in word mode")
	var before := battle.enemy_hp
	var result := battle.report_typing(battle.current_word.to_lower())
	_check(result == BattleScript.InputResult.COMPLETE, "Lowercase word should complete")
	_check(battle.enemy_hp < before, "Correct typing should deal damage")
	_check(battle.combo == 1, "Correct typing should increase combo")
	_check(battle.mana > 20, "Correct typing should grant mana")


func _test_typo_correction() -> void:
	var battle: BattleScript = BattleScript.new()
	battle.start_battle(0)
	battle.report_typing(battle.current_word)
	var target := battle.current_word
	var result := battle.report_typing("ZZZZ")
	_check(result == BattleScript.InputResult.ERROR, "Invalid prefix should report an error")
	_check(battle.combo == 0, "Typo should reduce combo")
	var second_result := battle.report_typing("YYYY")
	_check(second_result == BattleScript.InputResult.ERROR, "Correction should remain possible")
	battle.report_typing("")
	_check(battle.report_typing(target) == BattleScript.InputResult.COMPLETE, "Backspace correction should allow completion")


func _test_auto_and_enemy_attacks() -> void:
	var battle: BattleScript = BattleScript.new()
	battle.start_battle(2)
	var enemy_hp := battle.enemy_hp
	battle.tick(2.05)
	_check(battle.enemy_hp < enemy_hp, "Auto attack should damage the monster")
	var player_hp := battle.player_hp
	battle.tick(3.1)
	_check(battle.player_hp < player_hp, "Monster should attack on its timer")


func _test_monster_behaviors() -> void:
	var snake: BattleScript = BattleScript.new()
	snake.start_battle(1)
	for _step in range(11):
		snake.tick(1.0)
	_check(snake.enemy_attack_count == 3, "Snake should attack three times")
	var poison_attacks: Array[String] = []
	snake.enemy_attacked.connect(func(_damage: int, attack_name: String) -> void:
		if attack_name == "毒液喷射":
			poison_attacks.append(attack_name)
	)
	for _step in range(11):
		snake.tick(1.0)
	_check(snake.enemy_attack_count == 6, "Snake should complete six timed attacks")
	_check(not poison_attacks.is_empty(), "Snake should use its poison attack")
	var wolf: BattleScript = BattleScript.new()
	wolf.start_battle(2)
	wolf.enemy_hp = 200
	wolf.tick(3.1)
	_check(wolf.enemy_enraged, "Wolf should enrage below half health")


func _test_difficulty_progression() -> void:
	var battle: BattleScript = BattleScript.new()
	battle.start_battle(2)
	battle.enemy_max_hp = 100000
	battle.enemy_hp = 100000
	var guard := 0
	while battle.total_words < 8 and guard < 20:
		if battle.mode == BattleScript.Mode.ULTIMATE:
			battle.report_typing(BattleScript.ULTIMATE_PHRASE)
		else:
			battle.report_typing(battle.current_word)
		guard += 1
	_check(battle.total_words == 8, "Eight correct words should complete")
	_check(battle.difficulty == 2, "Sustained correct typing should reach hard difficulty")


func _test_ultimate_and_victory() -> void:
	var battle: BattleScript = BattleScript.new()
	var won_results: Array[bool] = []
	battle.battle_ended.connect(func(won: bool) -> void: won_results.append(won))
	battle.start_battle(0)
	var guard := 0
	while battle.mode != BattleScript.Mode.ULTIMATE and guard < 12:
		battle.report_typing(battle.current_word)
		guard += 1
	_check(battle.mode == BattleScript.Mode.ULTIMATE, "Filling mana should enter ultimate mode")
	_check(battle.mana == battle.mana_max, "Ultimate mode should require full mana")
	var phrase := BattleScript.ULTIMATE_PHRASE
	_check(battle.report_typing(phrase.substr(0, 5)) == BattleScript.InputResult.PREFIX, "Ultimate phrase should accept a correct prefix")
	_check(battle.report_typing(phrase) == BattleScript.InputResult.COMPLETE, "Ultimate phrase should complete")
	_check(battle.mana == 0, "Ultimate should consume mana")
	_check(battle.is_finished(), "Prototype fight should end after the ultimate")
	_check(won_results.size() == 1 and won_results[0], "Victory signal should fire once")


func _test_defeat() -> void:
	var battle: BattleScript = BattleScript.new()
	var won_results: Array[bool] = []
	battle.battle_ended.connect(func(won: bool) -> void: won_results.append(won))
	battle.start_battle(2)
	battle.player_hp = 1
	battle.tick(3.1)
	_check(battle.is_finished(), "Zero player HP should finish the battle")
	_check(won_results.size() == 1 and not won_results[0], "Defeat signal should fire once")
