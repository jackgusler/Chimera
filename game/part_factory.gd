## Creates parts procedurally. Used both for starting gear and for shop stock.
##
## This is where the "author once, get thousands" idea lives: we define small
## pools of building blocks (name fragments, trigger types, effect sizes) and
## combine them. Right now it's fully random; later you can weight rarities,
## tie power to round number, etc.
class_name PartFactory
extends RefCounted

const HEAD_NAMES := ["Otter", "Finch", "Mole", "Bat", "Toad", "Lynx", "Crow", "Newt"]
const BODY_NAMES := ["Sturdy", "Frenzy", "Hollow", "Plated", "Wild", "Keen"]
const FEET_NAMES := ["Plain", "Springy", "Clawed", "Padded", "Swift"]

static func make_head(rng: RandomNumberGenerator) -> Part:
	var p := Part.new()
	p.slot = GameEnums.Slot.HEAD
	p.trigger = rng.randi() % GameEnums.TileType.size()
	p.part_name = "%s Head" % HEAD_NAMES[rng.randi() % HEAD_NAMES.size()]
	return p

static func make_body(rng: RandomNumberGenerator) -> Part:
	var p := Part.new()
	p.slot = GameEnums.Slot.BODY
	p.part_name = "%s Body" % BODY_NAMES[rng.randi() % BODY_NAMES.size()]
	# Roughly half add chips, half multiply.
	if rng.randf() < 0.5:
		p.effect_type = GameEnums.EffectType.ADD
		p.effect_value = float(rng.randi_range(6, 18))      # chip values
	else:
		p.effect_type = GameEnums.EffectType.MULT
		p.effect_value = snappedf(rng.randf_range(1.3, 2.0), 0.1)  # mult values
	return p

static func make_feet(rng: RandomNumberGenerator) -> Part:
	var p := Part.new()
	p.slot = GameEnums.Slot.FEET
	p.part_name = "%s Feet" % FEET_NAMES[rng.randi() % FEET_NAMES.size()]
	p.feet_bonus = float(rng.randi_range(0, 6))
	return p

## Make a random part of any slot — convenient for stocking the shop.
static func make_random(rng: RandomNumberGenerator) -> Part:
	match rng.randi() % 3:
		0: return make_head(rng)
		1: return make_body(rng)
		_: return make_feet(rng)
