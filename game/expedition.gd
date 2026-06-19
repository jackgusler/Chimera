## The scoring engine. Send a stable of critters down a row of tiles and see
## what score comes out the other end.
##
## SCORING MODEL (borrowed straight from Balatro, because it's proven and easy
## to reason about):
##   - We track two numbers: `chips` (starts at 0) and `mult` (starts at 1).
##   - ADD effects pile onto chips.
##   - MULT effects multiply the mult.
##   - Final score = chips * mult.
## This is what creates the core decision: chips alone grow slowly and linearly;
## a big mult does nothing without chips to multiply. The fun is balancing them.
class_name Expedition
extends RefCounted

## One thing that happened during the run, in order. The UI replays these to
## animate the expedition; the text `log` is for headless debugging.
##   TILE -> a tile was reached (no score change; `tile_index` is which one)
##   FIRE -> a critter fired (`critter`, `is_mult`, `value`, and the running
##           `chips`/`mult` AFTER applying it)
class Event extends RefCounted:
	enum Kind { TILE, FIRE }
	var kind: Kind
	var tile_index: int = -1
	var critter: Critter = null
	var is_mult: bool = false
	var value: float = 0.0
	var chips: float = 0.0
	var mult: float = 1.0

## Result of a run, bundled so callers get everything in one object.
class Result extends RefCounted:
	var chips: float = 0.0
	var mult: float = 1.0
	var score: float = 0.0
	var log: Array[String] = []
	var events: Array[Event] = []

## Walk `tiles` left -> right. At each tile, every critter that triggers on that
## tile fires once. Returns a Result (including a step-by-step log).
static func run(critters: Array[Critter], tiles: Array[Tile]) -> Result:
	var result := Result.new()
	result.chips = 0.0
	result.mult = 1.0

	for i in tiles.size():
		var tile := tiles[i]
		var tile_name: String = GameEnums.TileType.keys()[tile.type]
		result.log.append("Tile %d: %s" % [i + 1, tile_name])

		var tile_event := Event.new()
		tile_event.kind = Event.Kind.TILE
		tile_event.tile_index = i
		tile_event.chips = result.chips
		tile_event.mult = result.mult
		result.events.append(tile_event)

		for critter in critters:
			if not critter.fires_on(tile.type):
				continue
			var value := critter.get_value()
			var is_mult := critter.get_effect_type() == GameEnums.EffectType.MULT
			if is_mult:
				result.mult *= value
				result.log.append("    %s fires: x%s mult  (mult now %s)"
					% [critter.head.part_name, value, result.mult])
			else:
				result.chips += value
				result.log.append("    %s fires: +%s chips  (chips now %s)"
					% [critter.head.part_name, value, result.chips])

			var fire := Event.new()
			fire.kind = Event.Kind.FIRE
			fire.tile_index = i
			fire.critter = critter
			fire.is_mult = is_mult
			fire.value = value
			fire.chips = result.chips
			fire.mult = result.mult
			result.events.append(fire)

	result.score = result.chips * result.mult
	result.log.append("FINAL: %s chips x %s mult = %s"
		% [result.chips, result.mult, result.score])
	return result
