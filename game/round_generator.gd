## Builds the expedition (row of tiles) for a round.
##
## Kept separate from RunState so we can make generation smarter later (themed
## rounds, guaranteed variety, hazards) without touching run bookkeeping.
class_name RoundGenerator
extends RefCounted

## Tile types the generator is allowed to use. PREDATOR is included as a
## "dead" tile that nothing triggers on yet — it punishes over-specialized
## builds and gives us a hook for hazards later.
const POOL := [
	GameEnums.TileType.BERRY,
	GameEnums.TileType.RIVER,
	GameEnums.TileType.CAVE,
	GameEnums.TileType.TREASURE,
	GameEnums.TileType.PREDATOR,
]

## Generate `count` random tiles. `rng` is passed in so a run can be made
## deterministic/seeded later (handy for testing and for "daily run" features).
static func generate(count: int, rng: RandomNumberGenerator) -> Array[Tile]:
	var tiles: Array[Tile] = []
	for i in count:
		var tile := Tile.new()
		tile.type = POOL[rng.randi() % POOL.size()]
		tiles.append(tile)
	return tiles

## A compact preview string like "BERRY RIVER RIVER CAVE PREDATOR" for UI/logs.
static func describe(tiles: Array[Tile]) -> String:
	var names: Array[String] = []
	for t in tiles:
		names.append(GameEnums.TileType.keys()[t.type])
	return " ".join(names)
