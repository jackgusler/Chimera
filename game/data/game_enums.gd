## Shared enums for the whole game.
##
## `class_name` makes this globally accessible: anywhere in the project you can
## write `GameEnums.TileType.RIVER` without preloading this file. It's our single
## source of truth for the "vocabulary" the game is built from.
class_name GameEnums
extends RefCounted

## Which body part a Part occupies. A Critter has exactly one of each.
enum Slot { HEAD, BODY, FEET }

## The kinds of tiles an expedition can be made of. A Head "triggers" when the
## critter walks onto a tile whose type matches the Head's trigger.
enum TileType { BERRY, RIVER, PREDATOR, CAVE, TREASURE }

## What a Body does when its critter fires.
## ADD  -> add to the running chips total (raw points)
## MULT -> multiply the running mult (a force multiplier, Balatro-style)
enum EffectType { ADD, MULT }
