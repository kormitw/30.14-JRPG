# action.gd
class_name Action
extends Resource

enum ActionType { ATTACK, DEFEND, HEAL, SPECIAL, CHARGE }

@export var action_name: String = "Attack"
@export var type: ActionType = ActionType.ATTACK
@export var mp_cost: int = 0
@export var base_power: int = 20
@export var description: String = ""
