# damage_calc.gd
extends Node

const CRIT_CHANCE := 0.15
const VARIANCE := 0.2

func calculate(attacker, action: Action, target) -> Dictionary:
	var base = attacker.attack_stat + action.base_power

	# Charge bonus: each stack adds 50% more damage
	if attacker.charge_stacks > 0:
		base = int(base * (1.0 + attacker.charge_stacks * 0.5))
		attacker.charge_stacks = 0

	# RNG variance +-20%
	var roll = randf_range(1.0 - VARIANCE, 1.0 + VARIANCE)
	var damage = int(base * roll)

	# Crit check
	var is_crit = randf() < CRIT_CHANCE
	if is_crit:
		damage = int(damage * 1.75)

	var dealt = target.take_damage(damage)
	return { "damage": dealt, "is_crit": is_crit }
