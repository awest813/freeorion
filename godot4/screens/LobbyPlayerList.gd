class_name LobbyPlayerList
extends VBoxContainer
## The players of a multiplayer lobby, for LobbyScreen, one row each: type,
## name, empire name, colour and starting species (new game) or the saved
## empire taken over (loaded game), and whether they are ready. The host
## edits any row, others their own, and who may set up the galaxy also the
## AI players' rows; AI players are added and players dropped here. Each
## edit emits the whole players list to send.

signal players_edited(players: Array)

## Client types: name -> label key.
const TYPE_LABELS := {
	"player": "HUMAN_PLAYER",
	"ai": "AI_PLAYER",
	"observer": "OBSERVER",
	"moderator": "MODERATOR",
}
## Types a human player's row can be switched to, then "drop".
const HUMAN_TYPES := ["player", "observer", "moderator"]
const DROP := "drop"
## Cell widths, small enough that the lobby fits a 1024 px window; longer
## names and species are cut short, with the whole in the tooltip.
const TYPE_WIDTH := 88
const NAME_WIDTH := 72
const SPECIES_WIDTH := 112
const STATUS_WIDTH := 72

## Species for the species pickers: [{name, icon, traits}].
var species: Array = []
## Colours an empire can have.
var colors := PackedColorArray()

var _lobby := {}
var _my_id := -1
var _is_host := false
var _can_setup := false
var _rows: VBoxContainer
# The players last sent to the server, until it sends the lobby back.
var _sent: Array = []
var _rebuilding := false


func _init() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_theme_constant_override("separation", FOUi.tokens.space_2)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", FOUi.tokens.space_1)
	add_child(_rows)


## Show \a lobby's players as player \a my_id sees them: \a is_host edits
## every row, \a can_setup also AI rows (and adds AIs).
func show_lobby(lobby: Dictionary, my_id: int, is_host: bool, can_setup: bool) -> void:
	_sent = []
	_lobby = lobby
	_my_id = my_id
	_is_host = is_host
	_can_setup = can_setup
	# Rebuilding would close a list someone is picking from: wait for it.
	for picker: OptionButton in _rows.find_children("*", "OptionButton", true, false):
		var popup := picker.get_popup()
		if popup.visible and not picker.is_queued_for_deletion():
			if not popup.popup_hide.is_connected(_rebuild_later):
				popup.popup_hide.connect(_rebuild_later)
			return
	_rebuild()


func _rebuild_later() -> void:
	_rebuild.call_deferred()


func _rebuild() -> void:
	var lobby := _lobby
	var can_setup := _can_setup
	var focus := _focused_cell()
	_rebuilding = true
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_rebuilding = false
	var new_game: bool = lobby.get("new_game", true)
	var player_rows: Array[HBoxContainer] = []
	for player: Dictionary in lobby.get("players", []):
		player_rows.push_back(_player_row(player, new_game, player_rows.size()))
		player_rows[-1].set_meta("key", "player %s" % player.get("player_id", -1))
		_rows.add_child(player_rows[-1])
	_align_columns(player_rows)
	if not new_game:
		for empire: Dictionary in unassigned_empires(lobby):
			_rows.add_child(_empire_row(empire))
	elif can_setup:
		var add_ai := Button.new()
		add_ai.text = "+ " + tr("ADD_AI_PLAYER")
		add_ai.theme_type_variation = "GhostButton"
		add_ai.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_ai.pressed.connect(add_ai_player)
		add_ai.set_meta("key", "add")
		_rows.add_child(add_ai)
	_focus_cell(focus)


# Which cell has the keyboard focus, to find it again after a rebuild:
# {row, key, column} and, in an empire name, what is being typed.
func _focused_cell() -> Dictionary:
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused == null or not _rows.is_ancestor_of(focused):
		return {}
	var row: Control = focused
	var cell: Control = focused
	while row.get_parent() != _rows:
		cell = row
		row = row.get_parent()
	var found := {
		"row": row.get_index(),
		"key": row.get_meta("key", ""),
		"column": cell.get_index() if row != focused else -1,
	}
	if focused is LineEdit:
		found["text"] = focused.text
		found["caret"] = focused.caret_column
	return found


func _focus_cell(cell: Dictionary) -> void:
	if cell.is_empty() or _rows.get_child_count() == 0:
		return
	# The same player's row, else (they were dropped) the one now in its place.
	var row: Control = _rows.get_child(mini(cell["row"], _rows.get_child_count() - 1))
	var same_player := false
	if row.get_meta("key", "") == cell["key"]:
		same_player = true
	else:
		for other: Control in _rows.get_children():
			if other.get_meta("key", "") == cell["key"]:
				row = other
				same_player = true
				break
	var target: Control = row
	if cell["column"] >= 0 and cell["column"] < row.get_child_count():
		target = row.get_child(cell["column"])
	if target.focus_mode != FOCUS_ALL or (target is BaseButton and target.disabled):
		target = ScreenKit.first_focusable(row, true)
	if target == null:
		return
	if same_player and target is LineEdit and cell.has("text"):
		target.text = cell["text"]
	target.grab_focus()
	if same_player and target is LineEdit and cell.has("caret"):
		target.caret_column = cell["caret"]


## Whether this player may change \a player's row.
func can_edit(player: Dictionary) -> bool:
	if _is_host:
		return true
	if player.get("player_id", -1) == _my_id:
		return true
	return player.get("client_type", "") == "ai" and _can_setup


## Rows drawn, excluding the "add AI" button (tests).
func row_count() -> int:
	return _rows.get_children().filter(func(c): return c is HBoxContainer).size()


## Add an AI player with the first free colour (new game).
func add_ai_player() -> void:
	var players := _players_copy()
	var used := []
	for player: Dictionary in players:
		used.push_back(player.get("color", Color.WHITE))
	var color := Color.WHITE
	for candidate in colors:
		if not candidate in used:
			color = candidate
			break
	(
		players
		. push_back(
			{
				"player_id": -1,
				"client_type": "ai",
				"player_name": "",
				"empire_name": "",
				"color": color,
				"species": _species_for_ai(players),
			}
		)
	)
	_emit_players(players)


# A random species for a new AI player, one no player has yet if there is any.
func _species_for_ai(players: Array) -> String:
	var used := players.map(func(p): return p.get("species", ""))
	var all := species.map(func(s): return s["name"])
	var free := all.filter(func(name): return not name in used)
	var from := all if free.is_empty() else free
	return "" if from.is_empty() else from.pick_random()


## Saved empires nobody has taken over yet (loaded game).
static func unassigned_empires(lobby: Dictionary) -> Array:
	var taken := []
	for player: Dictionary in lobby.get("players", []):
		taken.push_back(player.get("save_empire_id", -1))
	return lobby.get("save_empires", []).filter(
		func(e: Dictionary): return not e.get("empire_id", -1) in taken
	)


## Whether \a player's empire name and colour are an empire's: observers have
## none, and in a loaded game they are placeholders until one is picked.
static func has_empire(player: Dictionary, lobby: Dictionary) -> bool:
	return (
		player.get("client_type", "") in ["player", "ai"]
		and (lobby.get("new_game", true) or player.get("save_empire_id", -1) >= 0)
	)


## \a lobby's players with those who played a saved empire of the loaded game
## (by name) given it back, but for those in \a seen (player ids: they had it
## and chose otherwise), or [] when there is nothing to give.
static func returned_empires(lobby: Dictionary, seen: Dictionary) -> Array:
	if lobby.get("new_game", true):
		return []
	var free := unassigned_empires(lobby)
	var players := []
	var given := false
	for player: Dictionary in lobby.get("players", []):
		players.push_back(player)
		var id: int = player.get("player_id", -1)
		if (
			seen.has(id)
			or player.get("client_type", "") != "player"
			or player.get("save_empire_id", -1) >= 0
		):
			continue
		for empire: Dictionary in free:
			if empire.get("eliminated", false):
				continue
			if empire.get("player_name", "") == player.get("player_name", ""):
				players[-1] = player.merged(_taking(empire), true)
				free.erase(empire)
				given = true
				break
	return players if given else []


# What changes for a player who takes over the saved \a empire.
static func _taking(empire: Dictionary) -> Dictionary:
	return {
		"save_empire_id": empire.get("empire_id", -1),
		"empire_name": empire.get("empire_name", ""),
		"color": empire.get("color", Color.WHITE),
	}


## Whether \a lobby can start as far as names and colours go: each empire
## played (not observed) has a name, and names and colours are unique.
static func player_data_acceptable(lobby: Dictionary) -> bool:
	var names := {}
	var colours := {}
	var count := 0
	for player: Dictionary in lobby.get("players", []):
		if not has_empire(player, lobby):
			continue
		count += 1
		var empire_name: String = player.get("empire_name", "")
		if empire_name.strip_edges().is_empty():
			return false
		names[empire_name] = true
		colours[Color(player.get("color", Color.WHITE)).to_rgba32()] = true
	return count > 0 and names.size() == count and colours.size() == count


## What keeps \a lobby from starting as far as names and colours go, in
## words ("" when nothing does): an empire without a name, two with one
## name, two of one colour.
static func data_problem(lobby: Dictionary) -> String:
	var t := TranslationServer.translate
	var names := {}
	var colours := {}
	for player: Dictionary in lobby.get("players", []):
		if not has_empire(player, lobby):
			continue
		var empire_name: String = str(player.get("empire_name", "")).strip_edges()
		if empire_name.is_empty():
			return t.call("MP_EMPIRE_UNNAMED").replace("%1%", player.get("player_name", ""))
		if names.has(empire_name):
			return t.call("MP_EMPIRE_NAME_TWICE").replace("%1%", empire_name)
		names[empire_name] = true
		var colour := Color(player.get("color", Color.WHITE)).to_rgba32()
		if colours.has(colour):
			return t.call("MP_EMPIRE_COLOR_TWICE").replace("%1%", colours[colour]).replace(
				"%2%", empire_name
			)
		colours[colour] = empire_name
	return ""


# Edits ---------------------------------------------------------------


# The players as last sent, while the server hasn't answered yet (so a
# second edit, a second AI added quickly, keeps the first), else as the
# server last sent them.
func _players_copy() -> Array:
	var players := []
	for player: Dictionary in _sent if not _sent.is_empty() else _lobby.get("players", []):
		players.push_back(player.duplicate())
	return players


func _emit_players(players: Array) -> void:
	_sent = players
	players_edited.emit(players)


# Who a row's edits are for: {id, row, name}. AI players all have the id -1,
# so they are told apart by their empire's name (the server keeps names
# unique), else by their row.
func _who(player: Dictionary, row: int) -> Dictionary:
	return {
		"id": player.get("player_id", -1),
		"row": row,
		"name": player.get("empire_name", ""),
	}


# The index in \a players of \a who (_who()), or -1.
static func _find_player(players: Array, who: Dictionary) -> int:
	var id: int = who.get("id", -1)
	var row: int = who.get("row", -1)
	var ids := players.map(func(p): return p.get("player_id", -1))
	if id >= 0:
		return ids.find(id)
	for i in players.size():
		if ids[i] == id and players[i].get("empire_name", "") == who.get("name", ""):
			return i
	return row if row >= 0 and row < players.size() and ids[row] == id else -1


func _edit(who: Dictionary, changes: Dictionary) -> void:
	var players := _players_copy()
	var index := _find_player(players, who)
	if index < 0:
		return
	players[index].merge(changes, true)
	_emit_players(players)


func _drop(who: Dictionary) -> void:
	var players := _players_copy()
	var index := _find_player(players, who)
	if index < 0:
		return
	players.remove_at(index)
	_emit_players(players)


func _on_type_picked(index: int, picker: OptionButton, who: Dictionary) -> void:
	var type: String = picker.get_item_metadata(index)
	if type == DROP:
		_drop(who)
	else:
		_edit(who, {"client_type": type})


func _on_empire_picked(index: int, picker: OptionButton, who: Dictionary) -> void:
	var empire_id: int = picker.get_item_metadata(index)
	var changes := {"save_empire_id": empire_id}
	for empire: Dictionary in _lobby.get("save_empires", []):
		if empire.get("empire_id", -1) == empire_id:
			changes = _taking(empire)
	_edit(who, changes)


func _add_ai_for(empire: Dictionary) -> void:
	var players := _players_copy()
	(
		players
		. push_back(
			{
				"player_id": -1,
				"client_type": "ai",
				"player_name": empire.get("player_name", ""),
				"empire_name": empire.get("empire_name", ""),
				"color": empire.get("color", Color.WHITE),
				"save_empire_id": empire.get("empire_id", -1),
			}
		)
	)
	_emit_players(players)


# Rows ----------------------------------------------------------------


# The first and last cells as wide as their widest, so the columns line up
# whatever the words are.
func _align_columns(rows: Array[HBoxContainer]) -> void:
	for column in [0, -1]:
		var width := 0.0
		for row in rows:
			width = maxf(width, row.get_child(column).get_combined_minimum_size().x)
		for row in rows:
			row.get_child(column).custom_minimum_size.x = width


func _player_row(player: Dictionary, new_game: bool, index: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", FOUi.tokens.space_2)
	var player_id: int = player.get("player_id", -1)
	var who := _who(player, index)
	var editable := can_edit(player)
	var type: String = player.get("client_type", "")
	row.add_child(_type_cell(type, who, editable and (_is_host or type == "ai")))
	var name_label := ScreenKit.label(player.get("player_name", ""))
	name_label.custom_minimum_size.x = NAME_WIDTH
	name_label.clip_text = true
	# The spare width goes to names and species, not only empire names.
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_stretch_ratio = 0.6
	name_label.tooltip_text = name_label.text
	if player_id == _my_id:
		name_label.add_theme_color_override("font_color", FOUi.tokens.accent)
	row.add_child(name_label)
	var plays := type in ["player", "ai"]
	if plays and new_game:
		_add_new_game_cells(row, player, who, editable)
	elif plays:
		_add_load_game_cells(row, player, who, editable)
	else:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	if type != "ai":
		var ready: bool = player.get("ready", false)
		var mark := ScreenKit.label(
			"✔ " + tr("MP_PLAYER_READY") if ready else tr("MP_PLAYER_NOT_READY"),
			"" if ready else "SecondaryLabel"
		)
		mark.custom_minimum_size.x = STATUS_WIDTH
		if ready:
			mark.add_theme_color_override("font_color", FOUi.tokens.positive)
		row.add_child(mark)
	else:
		var spacer := Control.new()
		spacer.custom_minimum_size.x = STATUS_WIDTH
		row.add_child(spacer)
	return row


func _type_cell(type: String, who: Dictionary, editable: bool) -> Control:
	if not editable:
		var label := ScreenKit.label(tr(TYPE_LABELS.get(type, "PLAYER")), "SecondaryLabel")
		label.custom_minimum_size.x = TYPE_WIDTH
		return label
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = TYPE_WIDTH
	picker.fit_to_longest_item = false
	for option in ["ai"] if type == "ai" else HUMAN_TYPES:
		picker.add_item(tr(TYPE_LABELS[option]))
		picker.set_item_metadata(picker.item_count - 1, option)
		if option == type:
			picker.select(picker.item_count - 1)
	# The host can't drop themselves; leaving does that.
	if who["id"] != _my_id:
		picker.add_item(tr("DROP_PLAYER"))
		picker.set_item_metadata(picker.item_count - 1, DROP)
	picker.item_selected.connect(_on_type_picked.bind(picker, who))
	return picker


func _add_new_game_cells(
	row: HBoxContainer, player: Dictionary, who: Dictionary, editable: bool
) -> void:
	var empire := LineEdit.new()
	empire.text = player.get("empire_name", "")
	empire.editable = editable
	empire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empire.max_length = 64
	empire.placeholder_text = tr("GSETUP_EMPIRE_NAME")
	var commit := func(_t := ""):
		# (A rebuild takes the focus too; what is typed moves to the new row.)
		if not _rebuilding and empire.text.strip_edges() != player.get("empire_name", ""):
			_edit(who, {"empire_name": empire.text.strip_edges()})
	empire.text_submitted.connect(commit)
	empire.focus_exited.connect(commit)
	row.add_child(empire)
	row.add_child(_color_picker(player, who, editable))
	row.add_child(_species_picker(player, who, editable))


func _color_picker(player: Dictionary, who: Dictionary, editable: bool) -> OptionButton:
	var picker := OptionButton.new()
	picker.tooltip_text = tr("GSETUP_EMPIRE_COLOR")
	picker.disabled = not editable
	var current := Color(player.get("color", Color.WHITE))
	var all := colors.duplicate()
	if not current in all:
		all.push_back(current)
	for color in all:
		picker.add_icon_item(FOArt.swatch(color), "")
		picker.set_item_metadata(picker.item_count - 1, color)
		if color == current:
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(func(i): _edit(who, {"color": picker.get_item_metadata(i)}))
	return picker


func _species_picker(player: Dictionary, who: Dictionary, editable: bool) -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = SPECIES_WIDTH
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.size_flags_stretch_ratio = 0.7
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.disabled = not editable
	picker.add_theme_constant_override("icon_max_width", FOUi.tokens.icon)
	var current: String = player.get("species", "")
	var names := species.map(func(s): return s["name"])
	var entries := species.duplicate()
	if not current.is_empty() and not current in names:
		entries.push_back({"name": current})
	for entry: Dictionary in entries:
		picker.add_item(ScreenKit.tr_or_name(entry["name"]))
		var index := picker.item_count - 1
		picker.set_item_metadata(index, entry["name"])
		var icon := FOArt.icon(entry.get("icon", ""))
		if icon:
			picker.set_item_icon(index, icon)
		var traits := FORichText.traits_text(entry.get("traits", ""))
		picker.set_item_tooltip(index, traits)
		if entry["name"] == current:
			picker.select(index)
			picker.tooltip_text = (picker.text + "\n" + traits).strip_edges()
	picker.item_selected.connect(func(i): _edit(who, {"species": picker.get_item_metadata(i)}))
	return picker


func _add_load_game_cells(
	row: HBoxContainer, player: Dictionary, who: Dictionary, editable: bool
) -> void:
	var current: int = player.get("save_empire_id", -1)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.fit_to_longest_item = false
	picker.disabled = not editable or _lobby.get("save_empires", []).is_empty()
	# Greyed out: why.
	if picker.disabled:
		picker.tooltip_text = tr(
			"MP_NO_SAVE_PICKED" if _lobby.get("save_empires", []).is_empty() else "MP_NOT_YOURS"
		)
	picker.add_item(tr("NO_EMPIRE"))
	picker.set_item_metadata(0, -1)
	var original := ""
	var free := unassigned_empires(_lobby).map(func(e): return e.get("empire_id", -1))
	for empire: Dictionary in _lobby.get("save_empires", []):
		var empire_id: int = empire.get("empire_id", -1)
		# Free empires, and the one this player has.
		if empire_id != current and not empire_id in free:
			continue
		picker.add_icon_item(
			FOArt.swatch(empire.get("color", Color.WHITE)), empire.get("empire_name", "")
		)
		picker.set_item_metadata(picker.item_count - 1, empire_id)
		if empire_id == current:
			picker.select(picker.item_count - 1)
			original = empire.get("player_name", "")
	picker.item_selected.connect(_on_empire_picked.bind(picker, who))
	row.add_child(picker)
	var was := ScreenKit.label(
		tr("MP_ORIGINAL_PLAYER").replace("%1%", original) if not original.is_empty() else "",
		"SecondaryLabel"
	)
	was.custom_minimum_size.x = SPECIES_WIDTH
	was.clip_text = true
	was.tooltip_text = was.text
	row.add_child(was)


# A saved empire no player has: who played it, and "add AI" for it.
func _empire_row(empire: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", FOUi.tokens.space_2)
	var icon := TextureRect.new()
	icon.texture = FOArt.swatch(empire.get("color", Color.WHITE))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size.x = 110
	row.add_child(icon)
	var label := ScreenKit.label(
		(
			"%s  —  %s"
			% [
				empire.get("empire_name", ""),
				tr("MP_ORIGINAL_PLAYER").replace("%1%", empire.get("player_name", ""))
			]
		),
		"SecondaryLabel"
	)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if _can_setup:
		var add := Button.new()
		add.text = tr("ADD_AI_PLAYER")
		add.theme_type_variation = "GhostButton"
		add.pressed.connect(_add_ai_for.bind(empire))
		row.add_child(add)
	return row
