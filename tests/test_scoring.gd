## Headless smoke test for the scoring engine.
## Run with:  godot --headless --script tests/test_scoring.gd
##
## Builds a tiny scenario by hand (no editor, no .tres files yet) so we can watch
## the math run in the terminal and confirm the engine behaves before we build UI.
extends SceneTree

func _init() -> void:
	# --- Author a few parts by hand ---
	# A HEAD that triggers on RIVER tiles.
	var head_river := Part.new()
	head_river.part_name = "Otter Head"
	head_river.slot = GameEnums.Slot.HEAD
	head_river.trigger = GameEnums.TileType.RIVER

	# A HEAD that triggers on BERRY tiles.
	var head_berry := Part.new()
	head_berry.part_name = "Finch Head"
	head_berry.slot = GameEnums.Slot.HEAD
	head_berry.trigger = GameEnums.TileType.BERRY

	# A BODY that adds chips.
	var body_add := Part.new()
	body_add.part_name = "Sturdy Body"
	body_add.slot = GameEnums.Slot.BODY
	body_add.effect_type = GameEnums.EffectType.ADD
	body_add.effect_value = 10.0

	# A BODY that multiplies.
	var body_mult := Part.new()
	body_mult.part_name = "Frenzy Body"
	body_mult.slot = GameEnums.Slot.BODY
	body_mult.effect_type = GameEnums.EffectType.MULT
	body_mult.effect_value = 1.5

	# Two FEET: one plain, one that boosts each firing.
	var feet_plain := Part.new()
	feet_plain.part_name = "Plain Feet"
	feet_plain.slot = GameEnums.Slot.FEET
	feet_plain.feet_bonus = 0.0

	var feet_boost := Part.new()
	feet_boost.part_name = "Springy Feet"
	feet_boost.slot = GameEnums.Slot.FEET
	feet_boost.feet_bonus = 5.0

	# --- Assemble critters from the parts ---
	# Critter A: fires on RIVER, adds 10 (+5 from springy feet) = 15 chips each.
	var critter_a := Critter.new()
	critter_a.head = head_river
	critter_a.body = body_add
	critter_a.feet = feet_boost

	# Critter B: fires on BERRY, multiplies mult by 1.5 each time.
	var critter_b := Critter.new()
	critter_b.head = head_berry
	critter_b.body = body_mult
	critter_b.feet = feet_plain

	var stable: Array[Critter] = [critter_a, critter_b]

	print("=== STABLE ===")
	for c in stable:
		print("  ", c.head.part_name, " + ", c.body.part_name, " + ", c.feet.part_name)
		print("    -> ", c.describe())

	# --- Build an expedition: a row of tiles ---
	var layout := [
		GameEnums.TileType.BERRY,
		GameEnums.TileType.RIVER,
		GameEnums.TileType.RIVER,
		GameEnums.TileType.BERRY,
		GameEnums.TileType.PREDATOR,
	]
	var tiles: Array[Tile] = []
	for t in layout:
		var tile := Tile.new()
		tile.type = t
		tiles.append(tile)

	# --- Run it ---
	print("\n=== EXPEDITION ===")
	var result := Expedition.run(stable, tiles)
	for line in result.log:
		print(line)

	quit()
