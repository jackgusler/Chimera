## Everything that persists across rounds in a single run.
##
## This is RefCounted (plain in-memory object), NOT a Resource — it's live game
## state for the current playthrough, not an authored asset we'd save to disk.
## (Saving runs to disk is a later concern; we'd serialize this then.)
class_name RunState
extends RefCounted

## How many rounds make up a full run. Beat them all = you win.
const TOTAL_ROUNDS := 8

var round_number := 1
var money := 0

## The critters you take into expeditions.
var stable: Array[Critter] = []

## Spare parts you own but haven't equipped. The shop fills this; swapping moves
## parts between here and a critter's slots.
var spare_parts: Array[Part] = []

## The score you must beat THIS round. Escalates so a build that cleared round 1
## eventually can't keep up — that pressure is what drives shopping.
func target_score() -> int:
	# Round 1 = 50, then grows ~55% each round: 50, 77, 120, 186, ...
	return int(round(50.0 * pow(1.55, round_number - 1)))

## How many tiles this round's expedition has (grows slowly).
func tile_count() -> int:
	return 5 + (round_number - 1) / 2  # 5,5,6,6,7,7,...

func is_final_round() -> bool:
	return round_number >= TOTAL_ROUNDS

## Snap `part` into the matching slot of `critter`. The part that was there
## (if any) goes back to spare_parts, so nothing is ever destroyed — you can
## re-equip it later. `part` is removed from spare_parts if it lived there.
## This is the core "rebuild your critter" action the shop feeds into.
func equip(critter: Critter, part: Part) -> void:
	spare_parts.erase(part)
	match part.slot:
		GameEnums.Slot.HEAD:
			if critter.head != null:
				spare_parts.append(critter.head)
			critter.head = part
		GameEnums.Slot.BODY:
			if critter.body != null:
				spare_parts.append(critter.body)
			critter.body = part
		GameEnums.Slot.FEET:
			if critter.feet != null:
				spare_parts.append(critter.feet)
			critter.feet = part
