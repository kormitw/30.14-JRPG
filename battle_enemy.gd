class_name BattleEnemy
extends Button

@export var char_name: String = "Enemy"
@export var max_hp: int = 100
@export var attack_stat: int = 18
@export var defense_stat: int = 6
@export var speed: int = 8

var current_hp: int
var is_defending: bool = false
var actions: Array = []
var charge_stacks: int = 0

func _ready():
	current_hp = max_hp

func is_alive() -> bool:
	return current_hp > 0

func take_damage(amount: int) -> int:
	var reduction = defense_stat * (2 if is_defending else 1)
	var actual = max(1, amount - reduction)
	current_hp = max(0, current_hp - actual)
	return actual
