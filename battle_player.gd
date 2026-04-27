class_name BattlePlayer
extends TextureButton

@export var char_name: String = "Player"
@export var max_hp: int = 50
@export var max_mp: int = 60
@export var attack_stat: int = 25
@export var defense_stat: int = 10
@export var speed: int = 12
@onready var hp_bar = $HPBar

var current_hp: int
var current_mp: int

var is_defending: bool = false
var charge_stacks: int = 0
var actions: Array = []

func _ready():
	current_hp = max_hp
	current_mp = max_mp

	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.8, 0.2) # green
	hp_bar.add_theme_stylebox_override("fill", style)

# =========================
# CORE GAME LOGIC
# =========================

func is_alive() -> bool:
	return current_hp > 0

func take_damage(amount: int) -> int:
	var reduction = defense_stat * (2 if is_defending else 1)
	var actual = max(1, amount - reduction)

	current_hp = max(0, current_hp - actual)
	hp_bar.value = current_hp
	update_hp_bar_color()
	return actual

func heal(amount: int):
	current_hp = min(max_hp, current_hp + amount)
	hp_bar.value = current_hp
	update_hp_bar_color()

# =========================
# VISUAL
# =========================

func set_selected(active: bool):
	if active:
		self.modulate = Color(1, 1, 0) # yellow
	else:
		self.modulate = Color(1, 1, 1)

func set_targeted(active: bool):
	if active:
		self.modulate = Color(1, 0.5, 0.5) # red
	else:
		self.modulate = Color(1, 1, 1)

# =========================
# DEATH STATE
# =========================

func _process(_delta):
	disabled = not is_alive()

	if not is_alive():
		modulate = Color(0.3, 0.3, 0.3)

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
