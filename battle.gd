class_name TypingBattle
extends RefCounted

signal word_changed(target: String, typed: String, mode_name: String)
signal player_hp_changed(current: int, maximum: int)
signal enemy_hp_changed(current: int, maximum: int)
signal mana_changed(current: int, maximum: int)
signal combo_changed(current: int, maximum: int)
signal battle_started(monster_index: int)
signal battle_ended(won: bool)
signal attack_performed(kind: String, damage: int, critical: bool)
signal enemy_attacked(damage: int, attack_name: String)
signal notice(message: String)

enum Mode { WORD, ULTIMATE, FINISHED }
enum InputResult { PREFIX, COMPLETE, ERROR, IDLE }

const ULTIMATE_PHRASE := "SUMMON THE THUNDER"
const MAX_COMBO := 30

var word_banks: Array[PackedStringArray] = [
	PackedStringArray(["FIRE", "WIND", "RAIN", "STAR", "MOON", "LEAF", "ROCK", "WAVE", "SNOW", "MIST", "DARK", "SOUL", "RUNE", "MOSS", "DEW"]),
	PackedStringArray(["FROST", "STORM", "FLAME", "MAGIC", "SWORD", "SPARK", "CLOUD", "THUNDER", "SHADOW", "SPIRIT", "BAMBOO", "CRYSTAL", "SERPENT", "HUNTER", "FOREST"]),
	PackedStringArray(["IMMORTAL", "LIGHTNING", "EXPLOSION", "TELEPORT", "ELEMENTAL", "CELESTIAL", "TRANSCEND", "THUNDERCLAP", "SUMMONING", "ENLIGHTEN"])
]

var monsters: Array[Dictionary] = [
	{"name": "野兔妖", "max_hp": 180, "attack": 3, "attack_interval": 3.2, "exp": 10, "stones": 2},
	{"name": "青竹蛇", "max_hp": 300, "attack": 5, "attack_interval": 3.6, "exp": 15, "stones": 3},
	{"name": "山狼妖", "max_hp": 450, "attack": 8, "attack_interval": 3.0, "exp": 25, "stones": 5}
]

var player_max_hp := 120
var player_hp := 120
var player_attack := 10
var player_spirit := 10
var player_defense := 5
var crit_chance := 0.05
var crit_damage := 1.5
var auto_attack_interval := 2.0
var mana_max := 100
var mana := 20
var combo := 0
var total_words := 0
var mistakes := 0
var total_damage := 0

var mode: Mode = Mode.FINISHED
var monster_index := -1
var enemy_name := ""
var enemy_max_hp := 0
var enemy_hp := 0
var enemy_attack := 0
var enemy_attack_interval := 0.0
var enemy_enraged := false
var enemy_attack_count := 0
var current_word := ""
var current_typed := ""
var difficulty := 0
var consecutive_correct := 0
var last_word := ""
var auto_timer := 0.0
var enemy_timer := 0.0
var mistake_latched := false
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func start_battle(index: int) -> void:
	monster_index = clampi(index, 0, monsters.size() - 1)
	var data: Dictionary = monsters[monster_index]
	enemy_name = data["name"]
	enemy_max_hp = data["max_hp"]
	enemy_hp = enemy_max_hp
	enemy_attack = data["attack"]
	enemy_attack_interval = data["attack_interval"]
	player_hp = player_max_hp
	mana = 20
	combo = 0
	total_words = 0
	mistakes = 0
	total_damage = 0
	difficulty = 0
	consecutive_correct = 0
	last_word = ""
	auto_timer = 0.0
	enemy_timer = 0.0
	enemy_enraged = false
	enemy_attack_count = 0
	mistake_latched = false
	mode = Mode.WORD
	_choose_word()
	player_hp_changed.emit(player_hp, player_max_hp)
	enemy_hp_changed.emit(enemy_hp, enemy_max_hp)
	mana_changed.emit(mana, mana_max)
	combo_changed.emit(combo, MAX_COMBO)
	battle_started.emit(monster_index)
	notice.emit("战斗开始：%s" % enemy_name)


func tick(delta: float) -> void:
	if mode == Mode.FINISHED:
		return
	auto_timer += delta
	enemy_timer += delta
	if auto_timer >= auto_attack_interval:
		auto_timer -= auto_attack_interval
		_perform_auto_attack()
		if mode == Mode.FINISHED:
			return
	var interval := enemy_attack_interval
	if enemy_enraged:
		interval *= 0.72
	if enemy_timer >= interval:
		enemy_timer -= interval
		_perform_enemy_attack()


func report_typing(text: String) -> InputResult:
	if mode == Mode.FINISHED:
		return InputResult.IDLE
	var normalized := text.to_upper()
	var target := ULTIMATE_PHRASE if mode == Mode.ULTIMATE else current_word
	if normalized == target:
		if mode == Mode.ULTIMATE:
			_complete_ultimate()
		else:
			_complete_word()
		return InputResult.COMPLETE
	current_typed = normalized
	if target.begins_with(normalized):
		mistake_latched = false
		word_changed.emit(target, current_typed, get_mode_name())
		return InputResult.PREFIX
	if not mistake_latched:
		combo = maxi(0, combo - 5)
		mana = maxi(0, mana - 4)
		consecutive_correct = 0
		difficulty = maxi(0, difficulty - 1)
		mistakes += 1
		mistake_latched = true
		combo_changed.emit(combo, MAX_COMBO)
		mana_changed.emit(mana, mana_max)
		notice.emit("施法中断，连击降低。退格可以修正。")
	word_changed.emit(target, current_typed, get_mode_name())
	return InputResult.ERROR


func get_target() -> String:
	return ULTIMATE_PHRASE if mode == Mode.ULTIMATE else current_word


func get_mode_name() -> String:
	match mode:
		Mode.WORD:
			return "单词施法"
		Mode.ULTIMATE:
			return "灵力已满 · 终极咒语"
		_:
			return "战斗结束"


func get_difficulty_name() -> String:
	return ["简单", "中等", "困难"][difficulty]


func get_rewards() -> Dictionary:
	if monster_index < 0:
		return {"exp": 0, "stones": 0}
	return monsters[monster_index]


func is_finished() -> bool:
	return mode == Mode.FINISHED


func _choose_word() -> void:
	var bank: PackedStringArray = word_banks[difficulty]
	var next_word := bank[rng.randi_range(0, bank.size() - 1)]
	if bank.size() > 1 and next_word == last_word:
		next_word = bank[(bank.find(last_word) + 1 + rng.randi_range(0, bank.size() - 2)) % bank.size()]
	last_word = next_word
	current_word = next_word
	current_typed = ""
	mistake_latched = false
	word_changed.emit(current_word, current_typed, get_mode_name())


func _perform_auto_attack() -> void:
	var damage := maxi(1, roundi(player_attack * 0.5 + player_spirit * 0.15))
	_deal_damage(damage)
	attack_performed.emit("auto", damage, false)


func _perform_enemy_attack() -> void:
	enemy_attack_count += 1
	var attack_name := "普通攻击"
	var damage := maxi(1, enemy_attack - player_defense / 2)
	if monster_index == 1 and enemy_attack_count % 3 == 0:
		damage += 2
		attack_name = "毒液喷射"
	if monster_index == 2 and enemy_hp <= enemy_max_hp * 0.5 and not enemy_enraged:
		enemy_enraged = true
		notice.emit("山狼妖进入狂暴，攻击速度提升！")
	player_hp = maxi(0, player_hp - damage)
	player_hp_changed.emit(player_hp, player_max_hp)
	enemy_attacked.emit(damage, attack_name)
	if player_hp <= 0:
		_finish(false)


func _complete_word() -> void:
	combo = mini(MAX_COMBO, combo + 1)
	total_words += 1
	consecutive_correct += 1
	if consecutive_correct >= 8:
		difficulty = 2
	elif consecutive_correct >= 4:
		difficulty = 1
	var difficulty_multiplier: float = [1.0, 1.35, 1.8][difficulty]
	var combo_multiplier := 1.0
	if combo >= 20:
		combo_multiplier = 1.2
	elif combo >= 10:
		combo_multiplier = 1.1
	elif combo >= 5:
		combo_multiplier = 1.05
	var damage := roundi((player_attack + player_spirit * 0.9) * difficulty_multiplier * combo_multiplier)
	var critical := rng.randf() < crit_chance
	if critical:
		damage = roundi(damage * crit_damage)
	var mana_gain := 10 + current_word.length()
	if combo >= 3:
		mana_gain += 3
	mana = mini(mana_max, mana + mana_gain)
	combo_changed.emit(combo, MAX_COMBO)
	mana_changed.emit(mana, mana_max)
	_deal_damage(damage)
	attack_performed.emit("word", damage, critical)
	if is_finished():
		return
	if mana >= mana_max:
		mode = Mode.ULTIMATE
		current_typed = ""
		word_changed.emit(ULTIMATE_PHRASE, "", get_mode_name())
		notice.emit("灵力已满！输入完整咒语释放九天神雷。")
	else:
		_choose_word()


func _complete_ultimate() -> void:
	combo = mini(MAX_COMBO, combo + 1)
	consecutive_correct += 1
	var combo_multiplier := 1.2 if combo >= 10 else 1.0
	var damage := roundi((player_attack + player_spirit * 2.0) * 3.0 * combo_multiplier)
	var critical := rng.randf() < crit_chance
	if critical:
		damage = roundi(damage * crit_damage)
	mana = 0
	mode = Mode.WORD
	combo_changed.emit(combo, MAX_COMBO)
	mana_changed.emit(mana, mana_max)
	_deal_damage(damage)
	attack_performed.emit("ultimate", damage, critical)
	if not is_finished():
		_choose_word()
		notice.emit("九天神雷！灵力重新积累。")


func _deal_damage(damage: int) -> void:
	enemy_hp = maxi(0, enemy_hp - damage)
	total_damage += damage
	enemy_hp_changed.emit(enemy_hp, enemy_max_hp)
	if enemy_hp <= 0:
		_finish(true)


func _finish(won: bool) -> void:
	if mode == Mode.FINISHED:
		return
	mode = Mode.FINISHED
	if won:
		notice.emit("击败%s，获得%d 经验与%d 灵石。" % [enemy_name, get_rewards()["exp"], get_rewards()["stones"]])
	else:
		notice.emit("你被击败了，已返回洞府休息。")
	battle_ended.emit(won)
