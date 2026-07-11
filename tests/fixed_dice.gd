extends Dice
class_name FixedDice

var queue: Array = []

func _init(rolls: Array) -> void:
	super._init(0)
	queue = rolls.duplicate()

func d(sides: int) -> int:
	return queue.pop_front()
