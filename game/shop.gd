## The between-rounds shop. Holds a handful of parts for sale; buying one moves
## it into the player's spare_parts (they then equip it onto a critter).
class_name Shop
extends RefCounted

## One thing on the shelf: a part and what it costs.
class Offer extends RefCounted:
	var part: Part
	var price: int
	func _init(p: Part, cost: int) -> void:
		part = p
		price = cost

var offers: Array[Offer] = []

## Roughly how valuable a part is, used to price it. Kept deliberately crude;
## the economy only needs to be "buying good stuff costs more" for now.
static func price_of(part: Part) -> int:
	match part.slot:
		GameEnums.Slot.HEAD:
			return 4
		GameEnums.Slot.BODY:
			if part.effect_type == GameEnums.EffectType.ADD:
				return 3 + int(part.effect_value / 4.0)        # 12 chips -> 6
			return 3 + int((part.effect_value - 1.0) * 6.0)    # 1.8x -> ~7
		_:  # FEET
			return 2 + int(part.feet_bonus / 2.0)
	return 4

## Restock the shelf with `count` random offers.
func restock(count: int, rng: RandomNumberGenerator) -> void:
	offers.clear()
	for i in count:
		var part := PartFactory.make_random(rng)
		offers.append(Offer.new(part, price_of(part)))

## Attempt a purchase. On success: deduct money, move part into spares, remove
## the offer, return true. On failure (not enough money / bad index): return false.
func buy(index: int, state: RunState) -> bool:
	if index < 0 or index >= offers.size():
		return false
	var offer := offers[index]
	if state.money < offer.price:
		return false
	state.money -= offer.price
	state.spare_parts.append(offer.part)
	offers.remove_at(index)
	return true
