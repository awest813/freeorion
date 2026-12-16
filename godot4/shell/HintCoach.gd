class_name HintCoach
extends Control
## First-time hints: a short tip the first time the player meets a part of
## the game (the map, End turn, a screen, a panel), next to it. One shows at
## a time, the others wait their turn. "Got it" marks a hint seen; "No more
## hints" turns them off. Seen hints and the switch are kept in options
## (ui.hints.seen, ui.hints.enabled); Options can show them again.

const OPTION_SEEN := "ui.hints.seen"
const OPTION_ENABLED := "ui.hints.enabled"
## Hints: id -> text key.
const HINTS := {
	"map": "HINT_MAP",
	"end_turn": "HINT_END_TURN",
	"fleet": "HINT_FLEET",
	"planet": "HINT_PLANET",
	"production": "HINT_PRODUCTION",
	"research": "HINT_RESEARCH",
	"government": "HINT_GOVERNMENT",
	"design": "HINT_DESIGN",
	"objects": "HINT_OBJECTS",
	"empires": "HINT_EMPIRES",
	"pedia": "HINT_PEDIA",
}
## Hints about the map: they wait while a full screen is open (they'd
## cover its controls). A screen's hint shows only on that screen.
const MAP_HINTS := ["map", "end_turn", "fleet", "planet"]
## Hotkeys hints name, filled in for %1%.
const HINT_HOTKEYS := {"end_turn": "end_turn"}
const WIDTH := 340
## How long after a screen's slide-in its hint shows.
const SETTLE_SECONDS := 0.15
## Controls a screen's hint keeps clear of when it picks its corner.
const BUSY_CLASSES := ["BaseButton", "LineEdit", "TextEdit", "Range", "ItemList", "Tree", "TabBar"]
## Spots a screen's hint tries: a grid of this many steps each way.
const GRID_STEPS := 4
## What leaving the corners costs, as a share of the card's area covered.
const OFF_CORNER_COST := 0.15

## Hints are kept in the options; tests turn this off.
var persist := true
var enabled := true
## Seen hints: id -> true.
var seen := {}
## The hint on screen ("" for none) and those waiting: [id, anchor].
var current := ""
## The full screen open ("" for the map).
var screen := ""
## Map overlays a hint on the map gives way to (the selection and placing
## banner): it hides while one shows, as the player is busy with it, and
## comes back after.
var keep_clear: Array = []:
	set(value):
		keep_clear = value
		for control in keep_clear:
			control.visibility_changed.connect(_give_way)
var _queue: Array = []
var _anchor: Control
## The full screen open, whose controls a screen's hint keeps clear of.
var _screen_node: Control
var _card: PanelContainer
var _text: Label
var _placing := false
## Counts hints shown: a delayed show checks it is still the latest.
var _shows := 0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_card = PanelContainer.new()
	_card.theme_type_variation = "OverlayPanel"
	_card.visible = false
	_card.custom_minimum_size.x = WIDTH
	# Its height settles once the text wraps: place it again then.
	_card.resized.connect(_place)
	add_child(_card)
	var box := VBoxContainer.new()
	_card.add_child(box)
	box.add_child(ScreenKit.section(tr("HINT_TITLE")))
	_text = ScreenKit.label("")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var stop := Button.new()
	stop.text = tr("HINT_STOP")
	stop.theme_type_variation = "GhostButton"
	stop.pressed.connect(turn_off)
	row.add_child(stop)
	var got_it := Button.new()
	got_it.text = tr("HINT_GOT_IT")
	got_it.theme_type_variation = "PrimaryButton"
	got_it.pressed.connect(dismiss)
	row.add_child(got_it)


func _ready() -> void:
	if persist and Engine.has_singleton("FOOptions"):
		var options := Engine.get_singleton("FOOptions")
		options.add_option(OPTION_SEEN, "OPTIONS_DB_UI_HINTS_SEEN", "")
		options.add_option(OPTION_ENABLED, "OPTIONS_DB_UI_HINTS_ENABLED", true)
		_load(options)
		# Options can show the hints again while a game runs.
		options.watch(OPTION_SEEN)
		options.watch(OPTION_ENABLED)
		options.option_changed.connect(
			func(option: String):
				if option in [OPTION_SEEN, OPTION_ENABLED]:
					_load(options)
		)


func _load(options: Object) -> void:
	enabled = options.get_value(OPTION_ENABLED)
	seen.clear()
	for id in str(options.get_value(OPTION_SEEN)).split(" ", false):
		seen[id] = true


## Show hint \a id next to \a anchor (or near the top of the map) unless it
## was seen, hints are off, or it is shown or waiting already.
func offer(id: String, anchor: Control = null) -> void:
	if not enabled or seen.has(id) or not HINTS.has(id) or id == current:
		return
	for waiting in _queue:
		if waiting[0] == id:
			return
	_queue.push_back([id, anchor])
	if current.is_empty():
		_show_next()


## The full screen \a screen_name (\a node) opened ("" for back to the
## map): hints for elsewhere step aside, and the screen's own hint comes first.
func screen_shown(screen_name: String, node: Control = null) -> void:
	screen = screen_name
	_screen_node = node
	if not current.is_empty() and not _fits(current):
		_queue.push_front([current, _anchor])
		current = ""
		_card.visible = false
	if not screen_name.is_empty() and enabled and HINTS.has(screen_name):
		if not seen.has(screen_name) and current != screen_name:
			_queue = _queue.filter(func(w): return w[0] != screen_name)
			_queue.push_front([screen_name, null])
	if current.is_empty():
		_show_next()


# Whether hint \a id belongs where the player is now.
func _fits(id: String) -> bool:
	if id in MAP_HINTS:
		return screen.is_empty()
	return id == screen


## Mark the shown hint seen and show the next one.
func dismiss() -> void:
	if current.is_empty():
		return
	seen[current] = true
	_save()
	current = ""
	_card.visible = false
	_show_next()


## No more hints (Options can turn them back on).
func turn_off() -> void:
	enabled = false
	_queue.clear()
	current = ""
	_card.visible = false
	_save()


## Forget which hints were seen and turn them on again.
func reset() -> void:
	seen.clear()
	enabled = true
	_save()


func _show_next() -> void:
	# The first waiting hint that belongs here; the others keep waiting.
	_queue = _queue.filter(func(w): return not seen.has(w[0]))
	for i in _queue.size():
		if not _fits(_queue[i][0]):
			continue
		var next: Array = _queue.pop_at(i)
		current = next[0]
		_anchor = next[1] if is_instance_valid(next[1]) else null
		# %1% is the key of the hotkey a hint mentions (it can be rebound).
		_text.text = tr(HINTS[current]).replace(
			"%1%", FOHotkeys.shown(HINT_HOTKEYS.get(current, ""))
		)
		_card.size = Vector2(WIDTH, 0)
		_card.visible = true
		# A screen just opened lays out and slides in first: its hint finds
		# its corner once the screen has settled.
		# Hidden meanwhile: a see-through card would still take clicks.
		if not current in MAP_HINTS and is_inside_tree() and not FOUi.reduce_motion:
			_card.visible = false
			_shows += 1
			var show := _shows
			get_tree().create_timer(FOUi.tokens.motion + SETTLE_SECONDS).timeout.connect(
				func():
					if show == _shows and not current.is_empty() and not _card.visible:
						_card.visible = true
						_place()
						# Again once its text has wrapped to the card's width.
						_place.call_deferred()
						FOUi.fade_in(_card)
			)
			return
		FOUi.fade_in(_card)
		_give_way()
		_place.call_deferred()
		return


# Below the anchor if there's room, else above it; near the top middle
# without one (a screen's hint: the corner covering the fewest of its
# controls, bottom right first). Always inside the screen.
func _place() -> void:
	if not _card.visible or _placing:
		return
	_placing = true
	# Shrink to the wrapped text: a first pass may have made it taller.
	_card.reset_size()
	var card_size := _card.size
	var gap := FOUi.tokens.space_2
	var position := Vector2((size.x - card_size.x) / 2.0, size.y * 0.15)
	# A screen's hint sits in a corner, clear of the buttons and lists the
	# player is meant to try (a hint over the Add buttons blocks them).
	if not current in MAP_HINTS:
		var busy: Array = []
		var area := Rect2(Vector2.ZERO, size)
		# Inside the screen: above it is the top bar.
		if is_instance_valid(_screen_node) and _screen_node.is_visible_in_tree():
			busy = busy_rects(_screen_node, get_global_rect())
			var inside := _screen_node.get_global_rect()
			area = area.intersection(Rect2(inside.position - global_position, inside.size))
		area = area.grow(-gap * 2.0)
		var local_busy: Array = busy.map(
			func(r): return Rect2(r.position - global_position, r.size)
		)
		position = quiet_corner(area, card_size, local_busy)
		if is_instance_valid(_screen_node):
			var headings: Array = busy_rects(_screen_node, get_global_rect(), true).map(
				func(r): return Rect2(r.position - global_position, r.size)
			)
			position = clear_of_headings(position, card_size, area, headings, local_busy, gap)
	if _anchor and _anchor.is_visible_in_tree():
		var rect := _anchor.get_global_rect()
		var local := rect.position - global_position
		# Below the anchor, and below the whole top bar when it is in it, so
		# the bar's second row (messages, auto end turn) stays uncovered.
		var below := local.y + rect.size.y
		var bar := _anchor.get_parent()
		while bar and not bar is TopBar:
			bar = bar.get_parent()
		if bar:
			below = maxf(below, (bar as Control).get_global_rect().end.y - global_position.y)
		position = Vector2(local.x + rect.size.x / 2.0 - card_size.x / 2.0, below + gap)
		if position.y + card_size.y > size.y:
			position.y = local.y - card_size.y - gap
	position.x = clampf(position.x, gap, maxf(gap, size.x - card_size.x - gap))
	position.y = clampf(position.y, gap, maxf(gap, size.y - card_size.y - gap))
	_card.position = position
	_placing = false


func _give_way() -> void:
	if not current in MAP_HINTS:
		return
	var busy := keep_clear.any(func(c): return is_instance_valid(c) and c.is_visible_in_tree())
	_card.visible = not busy
	_place()


## Where in \a area a card of \a card_size covers the least of the \a busy
## rects. Corners first (bottom right, bottom left, top right, top left);
## a spot along an edge or further in only when it is clearly emptier, on a
## screen with controls in every corner.
static func quiet_corner(area: Rect2, card_size: Vector2, busy: Array) -> Vector2:
	var spots: Array = [Vector2(1, 1), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
	for y in GRID_STEPS + 1:
		for x in GRID_STEPS + 1:
			var spot := Vector2(x, y) / GRID_STEPS
			if not spot in spots:
				spots.push_back(spot)
	var best := Vector2.ZERO
	var least := INF
	for spot in spots:
		var at: Vector2 = area.position + (area.size - card_size).max(Vector2.ZERO) * spot
		var card := Rect2(at, card_size)
		var covered := 0.0
		for rect in busy:
			covered += card.intersection(rect).get_area()
		if spot.x != round(spot.x) or spot.y != round(spot.y):
			covered += card.get_area() * OFF_CORNER_COST
		if covered < least - 0.5:
			least = covered
			best = at
	return best


## A card at \a at that clips a heading moves just past its words, to the
## right or else below, if that stays in \a area and covers no more of
## \a busy.
static func clear_of_headings(
	at: Vector2, card_size: Vector2, area: Rect2, headings: Array, busy: Array, gap: float
) -> Vector2:
	var covered := func(pos: Vector2) -> float:
		var total := 0.0
		for rect in busy:
			total += Rect2(pos, card_size).intersection(rect).get_area()
		return total
	for heading: Rect2 in headings:
		if not Rect2(at, card_size).intersects(heading):
			continue
		for moved in [Vector2(heading.end.x + gap, at.y), Vector2(at.x, heading.end.y + gap)]:
			var inside := area.encloses(Rect2(moved, card_size))
			if inside and covered.call(moved) <= covered.call(at):
				if not Rect2(moved, card_size).intersects(heading):
					return moved
	return at


## The global rects of \a node's visible controls a player clicks or types
## in, and its headings (with \a headings_only, those alone), cut to what
## their scrolling list shows and to \a clip.
static func busy_rects(node: Control, clip: Rect2, headings_only := false) -> Array:
	var rects: Array = []
	for child in node.find_children("*", "Control", true, false):
		var control := child as Control
		# The screen's title too: a hint over it hides where the player is.
		var heading := control is Label and control.theme_type_variation == "HeadingLabel"
		if headings_only and not heading:
			continue
		if not heading and not BUSY_CLASSES.any(func(c): return control.is_class(c)):
			continue
		# A list's scroll bar is a thin strip along its edge.
		if control is ScrollBar:
			continue
		if not control.is_visible_in_tree():
			continue
		var rect := control.get_global_rect()
		if heading:
			# Only its words: a title row stretches over the empty header.
			var font := control.get_theme_font("font")
			var words := font.get_string_size(
				control.text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				control.get_theme_font_size("font_size")
			)
			rect.size.x = minf(rect.size.x, words.x * control.get_global_transform().get_scale().x)
		# A list is busy only down to its last row: below is empty space.
		rect.end.y = minf(rect.end.y, rect.position.y + filled_height(control))
		rect = rect.intersection(clip)
		var parent := control.get_parent()
		while parent:
			if parent is ScrollContainer:
				rect = rect.intersection((parent as Control).get_global_rect())
			parent = parent.get_parent()
		if rect.has_area():
			rects.push_back(rect)
	return rects


## How far down \a control is filled: a tree or item list to its last row
## (scaled as drawn), anything else all the way.
static func filled_height(control: Control) -> float:
	var scale := control.get_global_transform().get_scale().y
	if control is Tree:
		var tree := control as Tree
		var last := tree.get_root()
		while last and last.get_next_visible():
			last = last.get_next_visible()
		# The item's area counts the column titles above it.
		return tree.get_item_area_rect(last).end.y * scale if last else 0.0
	if control is ItemList:
		var list := control as ItemList
		if list.item_count == 0:
			return 0.0
		return list.get_item_rect(list.item_count - 1).end.y * scale
	return control.size.y * scale


func _save() -> void:
	if not persist or not Engine.has_singleton("FOOptions"):
		return
	var options := Engine.get_singleton("FOOptions")
	options.set_value(OPTION_SEEN, " ".join(PackedStringArray(seen.keys())))
	options.set_value(OPTION_ENABLED, enabled)
	options.commit()
