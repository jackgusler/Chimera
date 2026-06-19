## Headless test of the FULL loop: round -> shop -> equip -> expedition.
## Run with:  godot --headless --script tests/test_shop_run.gd
##
## Same escalating run as test_run.gd, but now between rounds a greedy "AI player"
## previews the upcoming expedition and buys/equips parts to maximize its
## projected score. If the shop works, this build should survive well past the
## round 3 wall where the static build died.
extends SceneTree

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345

	var state := RunState.new()
	state.stable = _starting_stable(rng)
	var shop := Shop.new()

	while true:
		var target := state.target_score()
		var tiles := RoundGenerator.generate(state.tile_count(), rng)

		# --- SHOP PHASE: see the upcoming expedition, then optimize against it ---
		shop.restock(4, rng)
		print("\n--- ROUND %d (money %d, target %d) ---" % [state.round_number, state.money, target])
		print("  Upcoming: ", RoundGenerator.describe(tiles))
		_go_shopping(state, shop, tiles)

		# --- RUN ---
		var result := Expedition.run(state.stable, tiles)
		print("  Scored: %d  (%d chips x %s mult)" % [int(result.score), int(result.chips), result.mult])

		if result.score < target:
			print("  >> MISSED. Run over at round %d." % state.round_number)
			break
		var reward := 5 + int((result.score - target) / 20.0)
		state.money += reward
		print("  >> CLEARED. +%d money." % reward)

		if state.is_final_round():
			print("\n>> RUN COMPLETE! Beat all %d rounds." % RunState.TOTAL_ROUNDS)
			break
		state.round_number += 1

	quit()

## Greedy buyer: repeatedly make the single buy+equip that most raises the
## projected score on `tiles`, until nothing affordable helps.
func _go_shopping(state: RunState, shop: Shop, tiles: Array[Tile]) -> void:
	while true:
		var base := Expedition.run(state.stable, tiles).score
		var best_gain := 0.0
		var best_offer := -1
		var best_critter: Critter = null

		for oi in shop.offers.size():
			var offer := shop.offers[oi]
			if offer.price > state.money:
				continue
			for critter in state.stable:
				# Temporarily slot the part in, measure, then restore.
				var old := _get_slot(critter, offer.part.slot)
				_set_slot(critter, offer.part.slot, offer.part)
				var gain := Expedition.run(state.stable, tiles).score - base
				_set_slot(critter, offer.part.slot, old)
				if gain > best_gain:
					best_gain = gain
					best_offer = oi
					best_critter = critter

		if best_offer == -1:
			break  # nothing affordable improves the build
		var bought := shop.offers[best_offer]
		print("  Buy %s ($%d) -> equip, +%d projected score"
			% [bought.part.part_name, bought.price, int(best_gain)])
		shop.buy(best_offer, state)
		state.equip(best_critter, bought.part)

func _get_slot(c: Critter, slot: GameEnums.Slot) -> Part:
	match slot:
		GameEnums.Slot.HEAD: return c.head
		GameEnums.Slot.BODY: return c.body
		_: return c.feet

func _set_slot(c: Critter, slot: GameEnums.Slot, part: Part) -> void:
	match slot:
		GameEnums.Slot.HEAD: c.head = part
		GameEnums.Slot.BODY: c.body = part
		_: c.feet = part

func _starting_stable(rng: RandomNumberGenerator) -> Array[Critter]:
	var stable: Array[Critter] = []
	for i in 3:
		var c := Critter.new()
		c.head = PartFactory.make_head(rng)
		c.body = PartFactory.make_body(rng)
		c.feet = PartFactory.make_feet(rng)
		stable.append(c)
	if not stable.any(func(c): return c.body.effect_type == GameEnums.EffectType.ADD):
		var add_body := PartFactory.make_body(rng)
		add_body.effect_type = GameEnums.EffectType.ADD
		add_body.effect_value = 10.0
		stable[0].body = add_body
	return stable
