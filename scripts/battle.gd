extends Node

enum Phase { PLAYER_INPUT, RESOLVING, ENEMY_TURN, BATTLE_END }

@onready var players: Array = [
	$PlayerRow/BattlePlayer,
	$PlayerRow/BattlePlayer2,
	$PlayerRow/BattlePlayer3,
	$PlayerRow/BattlePlayer4
]
@onready var enemies: Array = [
	$EnemyRow/BattleEnemy,
	$EnemyRow/BattleEnemy2,
	$EnemyRow/BattleEnemy3
]

@onready var attack_btn = $CommandMenu/ButtonList/AttackButton
@onready var heavy_btn  = $CommandMenu/ButtonList/HeavyButton
@onready var defend_btn = $CommandMenu/ButtonList/DefendButton
@onready var heal_btn   = $CommandMenu/ButtonList/HealButton
@onready var charge_btn = $CommandMenu/ButtonList/ChargeButton
@onready var battle_log = $BattleLog

var current_phase: Phase = Phase.PLAYER_INPUT
var selected_actor = null
var queued_actions: Array = []
var active_player_index: int = 0
var pending_action: Action = null

var ACT_ATTACK  = preload("res://resources/actions/attack.tres")
var ACT_HEAVY   = preload("res://resources/actions/heavy_strike.tres")
var ACT_DEFEND  = preload("res://resources/actions/defend.tres")
var ACT_HEAL    = preload("res://resources/actions/heal.tres")
var ACT_CHARGE  = preload("res://resources/actions/charge.tres")

func _ready():
	players[0].actions = [ACT_ATTACK, ACT_DEFEND, ACT_CHARGE]
	players[1].actions = [ACT_HEAVY,  ACT_DEFEND, ACT_HEAL]
	players[2].actions = [ACT_ATTACK, ACT_HEAL,   ACT_CHARGE]
	players[3].actions = [ACT_ATTACK, ACT_DEFEND, ACT_HEAVY]

	enemies[0].actions = [ACT_ATTACK, ACT_DEFEND]
	enemies[1].actions = [ACT_ATTACK, ACT_ATTACK]
	enemies[2].actions = [ACT_ATTACK, ACT_DEFEND]

	attack_btn.pressed.connect(_on_attack_pressed)
	heavy_btn.pressed.connect(_on_heavy_pressed)
	defend_btn.pressed.connect(_on_defend_pressed)
	heal_btn.pressed.connect(_on_heal_pressed)
	charge_btn.pressed.connect(_on_charge_pressed)

	for enemy in enemies:
		enemy.pressed.connect(_on_enemy_targeted.bind(enemy))
		enemy.mouse_entered.connect(_on_enemy_hover.bind(enemy))

	_start_player_turn()

func _log(text: String):
	battle_log.append_text("\n" + text)

func _update_buttons():
	for enemy in enemies:
		enemy.disabled = not enemy.is_alive()
		enemy.visible = enemy.is_alive()
	for player in players:
		player.disabled = not player.is_alive()

# =========================
# TURN FLOW
# =========================

func _start_player_turn():
	current_phase = Phase.PLAYER_INPUT
	active_player_index = 0
	queued_actions.clear()
	pending_action = null

	_reset_highlights()
	_update_buttons()
	_prompt_next_player()

func _prompt_next_player():
	while active_player_index < players.size() and not players[active_player_index].is_alive():
		active_player_index += 1

	if active_player_index >= players.size():
		_resolve_player_phase()
		return

	selected_actor = players[active_player_index]
	_highlight_active_player()

	_log("--- %s's turn --- HP: %d/%d | MP: %d/%d" % [
		selected_actor.char_name,
		selected_actor.current_hp,
		selected_actor.max_hp,
		selected_actor.current_mp,
		selected_actor.max_mp
	])

func _advance_player():
	active_player_index += 1
	_prompt_next_player()

# =========================
# INPUT HANDLING
# =========================

func _on_attack_pressed():
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	pending_action = ACT_ATTACK
	_log("Select an enemy to attack!")

func _on_heavy_pressed():
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	if selected_actor.charge_stacks == 0:
		_log("You need to charge first!")
		return
	pending_action = ACT_HEAVY
	_log("Select an enemy for Heavy Strike!")

func _on_defend_pressed():
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	selected_actor.is_defending = true
	_execute(selected_actor, ACT_DEFEND, selected_actor)
	if _check_end(): return
	_advance_player()

func _on_heal_pressed():
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	if selected_actor.current_mp < ACT_HEAL.mp_cost:
		_log("%s doesn't have enough MP!" % selected_actor.char_name)
		return
	_execute(selected_actor, ACT_HEAL, selected_actor)
	if _check_end(): return
	_advance_player()

func _on_charge_pressed():
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	selected_actor.charge_stacks = min(selected_actor.charge_stacks + 1, 3)
	_execute(selected_actor, ACT_CHARGE, selected_actor)
	if _check_end(): return
	_advance_player()

func _on_enemy_targeted(enemy):
	if current_phase != Phase.PLAYER_INPUT or selected_actor == null: return
	if not enemy.is_alive(): return

	if pending_action == null:
		_log("Select an action first!")
		return

	_highlight_target(enemy)

	_execute(selected_actor, pending_action, enemy)
	_update_buttons()
	pending_action = null

	if _check_end(): return
	_advance_player()

func _on_enemy_hover(enemy):
	if pending_action != null:
		_highlight_target(enemy)

# =========================
# HIGHLIGHT SYSTEM
# =========================

func _highlight_active_player():
	for p in players:
		p.modulate = Color(1,1,1)

	if selected_actor:
		selected_actor.modulate = Color(1,1,0) # yellow

func _highlight_target(target):
	for e in enemies:
		e.modulate = Color(1,1,1)

	target.modulate = Color(1,0.5,0.5) # red

func _reset_highlights():
	for p in players:
		p.modulate = Color(1,1,1)
	for e in enemies:
		e.modulate = Color(1,1,1)

# =========================
# ENEMY PHASE
# =========================

func _resolve_player_phase():
	await get_tree().create_timer(0.5).timeout
	_enemy_phase()

func _enemy_phase():
	current_phase = Phase.ENEMY_TURN
	_log("--- Enemy Turn ---")

	var alive_players = players.filter(func(p): return p.is_alive())

	for enemy in enemies:
		if not enemy.is_alive(): continue

		var action = enemy.actions[randi() % enemy.actions.size()]

		if enemy.current_hp < enemy.max_hp * 0.3:
			for a in enemy.actions:
				if a.type == Action.ActionType.DEFEND:
					action = a
					break

		var target = alive_players[0]
		for p in alive_players:
			if p.current_hp < target.current_hp:
				target = p

		_log("--- %s's turn --- HP: %d/%d" % [
			enemy.char_name, enemy.current_hp, enemy.max_hp
		])

		_highlight_target(target)

		_execute(enemy, action, target)
		_update_buttons()

		if _check_end(): return
		await get_tree().create_timer(0.4).timeout

	for c in players + enemies:
		c.is_defending = false

	_start_player_turn()

# =========================
# EXECUTION
# =========================

func _execute(actor, action: Action, target):
	if not actor.is_alive(): return

	match action.type:
		Action.ActionType.ATTACK, Action.ActionType.SPECIAL:
			var result = DamageCalc.calculate(actor, action, target)
			var crit = " CRITICAL HIT!" if result.is_crit else ""

			_log("%s used %s on %s for %d damage!%s" % [
				actor.char_name, action.action_name,
				target.char_name, result.damage, crit
			])

			if not target.is_alive():
				_log(" %s has been defeated!" % target.char_name)
			else:
				_log(" %s HP: %d/%d remaining." % [
					target.char_name,
					target.current_hp,
					target.max_hp
				])

		Action.ActionType.DEFEND:
			actor.is_defending = true
			_log("%s braces for impact! (Defense x2)" % actor.char_name)

		Action.ActionType.HEAL:
			if actor.current_mp >= action.mp_cost:
				actor.current_mp -= action.mp_cost
				actor.heal(action.base_power)
				_log("%s used Heal and restored %d HP! HP: %d/%d" % [
					actor.char_name, action.base_power,
					actor.current_hp, actor.max_hp
				])
			else:
				_log("%s doesn't have enough MP!" % actor.char_name)

		Action.ActionType.CHARGE:
			_log("%s is charging power! (x%d)" % [
				actor.char_name, actor.charge_stacks
			])

# =========================
# END CHECK
# =========================

func _check_end() -> bool:
	if players.all(func(p): return not p.is_alive()):
		current_phase = Phase.BATTLE_END
		_log("DEFEAT! The party has fallen.")
		return true

	if enemies.all(func(e): return not e.is_alive()):
		current_phase = Phase.BATTLE_END
		_log("VICTORY! All enemies defeated!")
		return true

	return false
