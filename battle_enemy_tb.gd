class_name BattleEnemyTb
extends TextureButton

@export var char_name: String = "Enemy"
@export var max_hp: int = 100
@export var attack_stat: int = 18
@export var defense_stat: int = 6
@export var speed: int = 8

var current_hp: int
var is_defending: bool = false
var actions: Array = []
var charge_stacks: int = 0

@onready var hp_bar = $HPBar

func _ready():
	current_hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.8, 0.2) # green
	hp_bar.add_theme_stylebox_override("fill", style)

func is_alive() -> bool:
	return current_hp > 0

func take_damage(amount: int) -> int:
	var reduction = defense_stat * (2 if is_defending else 1)
	var actual = max(1, amount - reduction)
	current_hp = max(0, current_hp - actual)

	hp_bar.value = current_hp

	update_visual()
	update_hp_bar_color()
	return actual
	
func update_visual():
	if is_alive():
		hp_bar.visible = true
	else:
		hp_bar.visible = false

func update_hp_bar_color():
	var ratio = float(current_hp) / float(max_hp)

	var style = StyleBoxFlat.new()

	if ratio > 0.6:
		style.bg_color = Color(0.2, 0.8, 0.2)
	elif ratio > 0.3:
		style.bg_color = Color(1.0, 0.8, 0.0)
	else:
		style.bg_color = Color(1.0, 0.2, 0.2)

	hp_bar.add_theme_stylebox_override("fill", style)
