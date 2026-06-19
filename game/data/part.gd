## A single interchangeable part: one Head, Body, or Feet.
##
## This extends `Resource`, which is Godot's "data asset" type (like a Unity
## ScriptableObject). That means each part can be saved as its own `.tres` file
## and edited visually in the inspector. You author ~30 of these; the thousands
## of critter combinations come for free from mixing them.
##
## Note: a part only uses the fields relevant to its slot. A HEAD cares about
## `trigger`; a BODY cares about `effect_type`/`effect_value`; FEET cares about
## `feet_bonus`. We keep them all on one class for now because it's simpler to
## learn than three subclasses. If the unused fields start causing confusion,
## that's the signal to split this into Head/Body/Feet subclasses later.
class_name Part
extends Resource

@export var part_name: String = "Unnamed Part"
@export var slot: GameEnums.Slot = GameEnums.Slot.HEAD

# --- HEAD fields ---
## The tile type that makes this critter fire.
@export var trigger: GameEnums.TileType = GameEnums.TileType.BERRY

# --- BODY fields ---
## Whether firing adds chips or multiplies the mult.
@export var effect_type: GameEnums.EffectType = GameEnums.EffectType.ADD
## How much. For ADD this is points; for MULT this is the multiplier (e.g. 1.5).
@export var effect_value: float = 5.0

# --- FEET fields ---
## A flat bonus added to the body's value every time the critter fires.
## (Deliberately the simplest possible feet behaviour for v1 — easy to grow.)
@export var feet_bonus: float = 0.0
