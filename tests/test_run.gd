## Headless test of the round/target loop.
## Run with:  godot --headless --script tests/test_run.gd
##
## Plays a full run with a FIXED starting stable (no shopping yet) so we can see
## the escalating targets eventually outpace a static build. That "crush point"
## is the whole reason the shop needs to exist.
extends SceneTree

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345  # fixed seed = repeatable run, easier to reason about

	var state := RunState.new()
	state.stable = _starting_stable(rng)

	print("=== STARTING STABLE ===")
	for c in state.stable:
		print("  ", c.describe())

	while true:
		var target := state.target_score()
		var tiles := RoundGenerator.generate(state.tile_count(), rng)
		var result := Expedition.run(state.stable, tiles)

		print("\n--- ROUND %d ---" % state.round_number)
		print("  Expedition: ", RoundGenerator.describe(tiles))
		print("  Target: %d   Scored: %d  (%d chips x %s mult)"
			% [target, int(result.score), int(result.chips), result.mult])

		if result.score < target:
			print("  >> MISSED. Run over at round %d." % state.round_number)
			break

		# Beat it: earn money (more for overkill) and advance.
		var reward := 5 + int((result.score - target) / 20.0)
		state.money += reward
		print("  >> CLEARED. +%d money (total %d)." % [reward, state.money])

		if state.is_final_round():
			print("  >> RUN COMPLETE! You beat all %d rounds." % RunState.TOTAL_ROUNDS)
			break
		state.round_number += 1

	quit()

func _starting_stable(rng: RandomNumberGenerator) -> Array[Critter]:
	var stable: Array[Critter] = []
	for i in 3:
		var c := Critter.new()
		c.head = PartFactory.make_head(rng)
		c.body = PartFactory.make_body(rng)
		c.feet = PartFactory.make_feet(rng)
		stable.append(c)
	# Guarantee at least one chip-adder, or the run is mathematically unwinnable
	# (a pure-mult stable always scores 0). Force the first critter's body to ADD.
	if not stable.any(func(c): return c.body.effect_type == GameEnums.EffectType.ADD):
		var add_body := PartFactory.make_body(rng)
		add_body.effect_type = GameEnums.EffectType.ADD
		add_body.effect_value = 10.0
		stable[0].body = add_body
	return stable
