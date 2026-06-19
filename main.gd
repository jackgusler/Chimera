## Minimal playable UI for Chimera. Built entirely in code so the whole screen
## is readable in one file. It wires the existing systems (RunState, Shop,
## Expedition) to buttons and labels.
##
## Running an expedition PLAYS BACK the scorer's event timeline step by step
## (highlighting tiles, flashing critters, ticking the scoreboard) rather than
## showing the final number instantly. The math lives entirely in Expedition;
## this file only presents it.
extends Control

var rng := RandomNumberGenerator.new()
var state: RunState
var shop: Shop
var tiles: Array[Tile] = []

# --- node references, filled in _build_ui() ---
var _header: Label
var _expedition_row: HBoxContainer
var _stable_row: HBoxContainer
var _shop_box: VBoxContainer
var _spare_box: VBoxContainer
var _status: Label
var _scoreboard: Label
var _log: Label
var _run_button: Button

## The spare part the player has clicked, waiting to be equipped onto a critter.
var _selected_part: Part = null

## True while an expedition is animating — input handlers ignore clicks so the
## board can't be mutated mid-playback.
var _animating := false

## Live node references for animation, rebuilt each _refresh(). Parallel to the
## tile row and the stable respectively (index i == tiles[i] / state.stable[i]).
var _tile_nodes: Array[Control] = []
var _card_nodes: Array[Control] = []

func _ready() -> void:
	rng.randomize()
	_build_ui()
	_new_run()

# ---------------------------------------------------------------- UI scaffold
## Builds the static layout once. Dynamic bits (tiles, critters, shop) are
## rebuilt each refresh by clearing and repopulating their containers.
func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	root.offset_left = 16
	root.offset_top = 16
	root.offset_right = -16
	root.offset_bottom = -16
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_header = _make_label("", 22)
	root.add_child(_header)

	root.add_child(_make_label("Upcoming expedition:", 14))
	_expedition_row = HBoxContainer.new()
	_expedition_row.add_theme_constant_override("separation", 6)
	root.add_child(_expedition_row)

	root.add_child(_make_label("Your stable:", 14))
	_stable_row = HBoxContainer.new()
	_stable_row.add_theme_constant_override("separation", 10)
	root.add_child(_stable_row)

	root.add_child(_make_label("Shop (click to buy):", 14))
	_shop_box = VBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 4)
	root.add_child(_shop_box)

	root.add_child(_make_label("Spare parts (click to select, then Equip on a critter):", 14))
	_spare_box = VBoxContainer.new()
	_spare_box.add_theme_constant_override("separation", 4)
	root.add_child(_spare_box)

	_status = _make_label("", 13)
	root.add_child(_status)

	_scoreboard = _make_label("", 18)
	root.add_child(_scoreboard)

	_run_button = Button.new()
	_run_button.text = "Run Expedition"
	_run_button.pressed.connect(_on_run_pressed)
	root.add_child(_run_button)

	_log = _make_label("", 14)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_log)

# ---------------------------------------------------------------- game flow
func _new_run() -> void:
	state = RunState.new()
	shop = Shop.new()
	state.stable = _starting_stable()
	_start_round()

## Begin a round: roll its expedition, restock the shop, redraw everything.
func _start_round() -> void:
	tiles = RoundGenerator.generate(state.tile_count(), rng)
	shop.restock(4, rng)
	_selected_part = null
	_run_button.text = "Run Expedition"
	_run_button.disabled = false
	_refresh()
	_update_scoreboard(0.0, 1.0, state.target_score())

## Animated expedition: compute the full result up front (single source of
## truth), then replay its event timeline with delays so the player sees the
## score build up. `await` makes this read top-to-bottom despite the pauses.
func _on_run_pressed() -> void:
	if _animating:
		return
	_animating = true
	_run_button.disabled = true
	_log.text = ""

	var target := state.target_score()
	var result := Expedition.run(state.stable, tiles)

	_update_scoreboard(0.0, 1.0, target)
	for ev in result.events:
		await get_tree().create_timer(0.4).timeout
		if ev.kind == Expedition.Event.Kind.TILE:
			_highlight_tile(ev.tile_index)
		else:
			_flash_critter(ev.critter)
			_update_scoreboard(ev.chips, ev.mult, target)

	await get_tree().create_timer(0.5).timeout
	_animating = false
	_resolve_round(result, target)

## Apply win/lose for the round once its animation has finished.
func _resolve_round(result: Expedition.Result, target: int) -> void:
	var line := "Scored %d (%d chips x %s mult) vs target %d.\n" % [
		int(result.score), int(result.chips), result.mult, target]

	if result.score < target:
		_log.text = line + "MISSED. Run over at round %d. Click to play again." % state.round_number
		_end_run_button()
		return

	var reward := 5 + int((result.score - target) / 20.0)
	state.money += reward
	if state.is_final_round():
		_log.text = line + "CLEARED. RUN COMPLETE — you beat all %d rounds!" % RunState.TOTAL_ROUNDS
		_end_run_button()
		return

	_log.text = line + "CLEARED! +%d money. On to round %d." % [reward, state.round_number + 1]
	state.round_number += 1
	_start_round()

## Repurpose the Run button into a "New Run" button after a run ends.
func _end_run_button() -> void:
	_run_button.text = "New Run"
	_run_button.disabled = false
	_run_button.pressed.disconnect(_on_run_pressed)
	_run_button.pressed.connect(_restart, CONNECT_ONE_SHOT)

func _restart() -> void:
	_run_button.pressed.connect(_on_run_pressed)
	_new_run()

# ---------------------------------------------------------------- redraw
func _refresh() -> void:
	_header.text = "Round %d / %d     Money: %d     Target: %d" % [
		state.round_number, RunState.TOTAL_ROUNDS, state.money, state.target_score()]

	_clear(_expedition_row)
	_tile_nodes.clear()
	for t in tiles:
		var tile_name: String = GameEnums.TileType.keys()[t.type]
		var chip := _chip(tile_name)
		_tile_nodes.append(chip)
		_expedition_row.add_child(chip)

	_clear(_stable_row)
	_card_nodes.clear()
	var idx := 1
	for c in state.stable:
		var card := _critter_card(idx, c)
		_card_nodes.append(card)
		_stable_row.add_child(card)
		idx += 1

	_clear(_shop_box)
	for i in shop.offers.size():
		var offer := shop.offers[i]
		var btn := Button.new()
		var afford := offer.price <= state.money
		btn.text = "%s  —  $%d%s" % [
			_part_text(offer.part), offer.price, "" if afford else "  (can't afford)"]
		btn.disabled = not afford
		var captured := i
		btn.pressed.connect(func(): _on_buy(captured))
		_shop_box.add_child(btn)

	_clear(_spare_box)
	if state.spare_parts.is_empty():
		_spare_box.add_child(_make_label("(none yet — buy a part above)", 12))
	for p in state.spare_parts:
		var sbtn := Button.new()
		var selected := p == _selected_part
		sbtn.text = ("▶ " if selected else "    ") + _part_text(p)
		var captured_part := p
		sbtn.pressed.connect(func(): _on_select_spare(captured_part))
		_spare_box.add_child(sbtn)

	if _selected_part == null:
		_status.text = "No part selected."
	else:
		_status.text = "Selected %s — click a critter's Equip to set its %s." % [
			_selected_part.part_name, GameEnums.Slot.keys()[_selected_part.slot]]

func _on_buy(index: int) -> void:
	if _animating or index < 0 or index >= shop.offers.size():
		return
	var part := shop.offers[index].part
	if not shop.buy(index, state):  # moves part into state.spare_parts
		return
	_log.text = "Bought %s. Select it below, then Equip onto a critter." % part.part_name
	_refresh()

## Player clicked a spare part: mark it selected (or toggle off if re-clicked).
func _on_select_spare(part: Part) -> void:
	if _animating:
		return
	_selected_part = null if _selected_part == part else part
	_refresh()

## Player clicked a critter's Equip button: snap the selected part into its slot.
func _on_equip(critter: Critter) -> void:
	if _animating or _selected_part == null:
		return
	var equipped := _selected_part
	state.equip(critter, equipped)  # bumps the old part back to spares
	_selected_part = null
	_log.text = "Equipped %s." % equipped.part_name
	_refresh()

# ---------------------------------------------------------------- widgets
func _make_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l

## A small bordered "chip" for a tile name.
func _chip(text: String) -> Control:
	var panel := PanelContainer.new()
	var l := _make_label(text, 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(78, 0)
	panel.add_child(l)
	return panel

## A card showing one critter's three parts and its scoring sentence.
func _critter_card(index: int, c: Critter) -> Control:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(190, 0)
	panel.add_child(box)
	box.add_child(_make_label("Critter %d" % index, 15))
	box.add_child(_make_label(c.head.part_name, 12))
	box.add_child(_make_label(c.body.part_name, 12))
	box.add_child(_make_label(c.feet.part_name, 12))
	var sentence := _make_label(c.describe(), 11)
	sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sentence.custom_minimum_size = Vector2(180, 0)
	box.add_child(sentence)

	var equip_btn := Button.new()
	if _selected_part == null:
		equip_btn.text = "Equip"
		equip_btn.disabled = true
	else:
		equip_btn.text = "Equip (replaces %s)" % GameEnums.Slot.keys()[_selected_part.slot]
	var captured := c
	equip_btn.pressed.connect(func(): _on_equip(captured))
	box.add_child(equip_btn)
	return panel

## Short one-liner describing a loose part (for the shop).
func _part_text(p: Part) -> String:
	match p.slot:
		GameEnums.Slot.HEAD:
			return "%s (fires on %s)" % [p.part_name, GameEnums.TileType.keys()[p.trigger]]
		GameEnums.Slot.BODY:
			if p.effect_type == GameEnums.EffectType.ADD:
				return "%s (+%d chips)" % [p.part_name, int(p.effect_value)]
			return "%s (x%s mult)" % [p.part_name, p.effect_value]
		_:
			return "%s (+%d to chip firings)" % [p.part_name, int(p.feet_bonus)]

# ---------------------------------------------------------------- animation
func _update_scoreboard(chips: float, mult: float, target: int) -> void:
	_scoreboard.text = "Chips %d   x   Mult %s   =   %d      (target %d)" % [
		int(chips), mult, int(chips * mult), target]

## Briefly tint the current tile and dim the rest, so the eye follows progress.
func _highlight_tile(index: int) -> void:
	for i in _tile_nodes.size():
		_tile_nodes[i].modulate = Color(1, 1, 0.4) if i == index else Color(0.55, 0.55, 0.55)

## Pop a critter card (scale + colour flash) when it fires, then settle back.
func _flash_critter(critter: Critter) -> void:
	var i := state.stable.find(critter)
	if i == -1 or i >= _card_nodes.size():
		return
	var card := _card_nodes[i]
	card.pivot_offset = card.size / 2.0
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2(1.12, 1.12), 0.1)
	tween.parallel().tween_property(card, "modulate", Color(0.5, 1, 0.5), 0.1)
	tween.tween_property(card, "scale", Vector2.ONE, 0.15)
	tween.parallel().tween_property(card, "modulate", Color.WHITE, 0.15)

# ---------------------------------------------------------------- helpers
func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()

func _starting_stable() -> Array[Critter]:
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
