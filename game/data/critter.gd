## An assembled critter: exactly one Head, one Body, one Feet.
##
## The critter doesn't store any behaviour of its own — it reads its three parts
## as a "sentence":
##   [Head decides WHEN it fires] -> [Body decides WHAT happens] [Feet tweaks the amount]
class_name Critter
extends Resource

@export var head: Part
@export var body: Part
@export var feet: Part

## Does this critter react to the given tile type? (Decided entirely by the Head.)
func fires_on(tile_type: GameEnums.TileType) -> bool:
	return head != null and head.trigger == tile_type

## The effect kind this critter applies (ADD or MULT) — decided by the Body.
func get_effect_type() -> GameEnums.EffectType:
	return body.effect_type

## The magnitude of one firing.
## Feet give a FLAT bonus, which only makes sense for chip (ADD) effects — a
## flat "+6" added onto a multiplier would be wildly overpowered and conceptually
## wrong. So multipliers use the Body's value untouched. (Later, Feet could carry
## a separate small mult bonus if we want them to matter for mult builds too.)
func get_value() -> float:
	if body.effect_type == GameEnums.EffectType.ADD:
		return body.effect_value + feet.feet_bonus
	return body.effect_value

## A human-readable one-liner, handy for debugging and later for tooltips.
func describe() -> String:
	var effect := "+%s chips" % get_value()
	if body.effect_type == GameEnums.EffectType.MULT:
		effect = "x%s mult" % get_value()
	return "When on %s: %s" % [GameEnums.TileType.keys()[head.trigger], effect]
