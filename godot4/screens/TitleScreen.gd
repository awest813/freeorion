class_name TitleScreen
extends Control
## Title: seasonal splash and logo, the main menu and the version. The menu
## leads with the latest game; the newest saves of other games, or for new
## players the beginner's guide, are at the bottom right. Menu entries that
## need game content stay disabled until parsing completes.

## Load the newest save (Continue).
signal continue_requested
signal new_game_requested
signal quick_start_requested
signal multiplayer_requested
signal load_requested
signal options_requested
signal exit_requested
signal credits_requested
signal pedia_requested
## Load the save at \a path (one of the recent games).
signal load_save_requested(path: String)
signal guide_requested

const WEBSITE := "https://freeorion.org"

const ART_DIR := "res://assets/art/"
## The menu's glass column, and the splash's slow drift behind it.
const MENU_WIDTH := 400
const DRIFT_SCALE := 1.06
const DRIFT_SECONDS := 40.0
## The logo's height, and the window height below which it and the gaps
## shrink so the whole menu fits.
const LOGO_HEIGHT := 110.0
const SHORT_HEIGHT := 680.0
## Other games offered beside the menu, and the window width below which
## there is no room for them.
const RECENT_GAMES := 3
const RECENT_WIDTH := 380
const NARROW_WIDTH := 900.0

var _menu: VBoxContainer
var _status: Label
var _content_buttons: Array[Button] = []
var _continue: Button
var _continue_detail: Label
var _continue_time: Label
var _continue_flag: TextureRect
var _spinner: FOSpinner
var _tip: Label
var _new_game: Button
var _hint: Label
var _load: Button
var _version: LinkButton
## The recent games, or the way to the guide when there are none.
var _side: PanelContainer
var _side_list: VBoxContainer
var _side_filled := false
var _menu_shown := true
## The entry another screen was opened from, focused again after it.
var _left_from: Control
var _ready_for_content := false
## What hides while another menu screen shows over the splash.
var _chrome: Array[Control] = []


func _init() -> void:
	# Texts are translated with tr() where needed; never auto-translate names.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


## Enable the entries that need parsed content (new game, quick start).
func set_content_ready(ready: bool) -> void:
	_ready_for_content = ready
	for button in _content_buttons:
		button.disabled = not ready
	_status.text = "" if ready else tr("TITLE_LOADING")
	_status.visible = not _status.text.is_empty()
	_update_side()


## Offer Continue (loading the newest save) when \a can is true: it then
## leads the menu, else New Game does.
## \a detail names what Continue would load ("Terran Imperium · Turn 15"),
## \a save is that save (FOSaves.list_saves(): empire, color, time...).
func set_can_continue(can: bool, detail := "", save := {}) -> void:
	# Load Game too: with no saves there is nothing to load.
	_load.disabled = not can or not _ready_for_content
	_load.tooltip_text = "" if can else tr("SAVES_EMPTY")
	_continue.visible = can
	_continue_detail.text = detail
	_continue_detail.visible = can and not detail.is_empty()
	_continue_time.text = (
		SaveLoadScreen.format_time(str(save["time"])) if save.has("time") else ""
	)
	_continue_time.visible = not _continue_time.text.is_empty()
	_continue_flag.texture = (
		EmpireArt.flag(save["empire"], save.get("color", Color.WHITE), FOUi.tokens.icon_large)
		if save.has("empire")
		else null
	)
	_continue_flag.visible = _continue_flag.texture != null
	_continue.tooltip_text = SaveLoadScreen.galaxy_details(save) if save.has("file") else detail
	_new_game.theme_type_variation = "MenuItem" if can else "MenuItemPrimary"
	(_continue if can else _new_game).call_deferred("grab_focus")


## Offer the newest save of each game but the latest (Continue's) among
## \a saves (newest first), or the beginner's guide when there are none.
func set_saves(saves: Array) -> void:
	ScreenKit.clear(_side_list)
	var recent := recent_games(saves, RECENT_GAMES)
	_side_filled = saves.is_empty() or not recent.is_empty()
	if saves.is_empty():
		_side_list.add_child(ScreenKit.section(tr("TITLE_NEW_HERE")))
		var text := ScreenKit.label(tr("TITLE_NEW_HERE_TEXT"), "SecondaryLabel")
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = RECENT_WIDTH
		_side_list.add_child(text)
		var guide := Button.new()
		guide.text = tr("TITLE_READ_GUIDE")
		guide.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		guide.pressed.connect(guide_requested.emit)
		_side_list.add_child(guide)
	elif not recent.is_empty():
		_side_list.add_child(ScreenKit.section(tr("TITLE_RECENT_GAMES")))
		for save: Dictionary in recent:
			var card := SaveLoadScreen.card(save, true)
			card.custom_minimum_size.x = RECENT_WIDTH
			card.pressed.connect(func(): load_save_requested.emit(save.get("path", "")))
			_side_list.add_child(card)
	_update_side()


## The newest save of each game in \a saves (newest first) but the first
## one's, at most \a limit. An empire in a galaxy (its seed) is a game.
static func recent_games(saves: Array, limit: int) -> Array:
	var seen := {}
	var recent := []
	for save: Dictionary in saves:
		var key := "%s\n%s" % [save.get("empire", ""), save.get("seed", "")]
		if seen.has(key):
			continue
		if not seen.is_empty() and recent.size() < limit:
			recent.push_back(save)
		seen[key] = true
	return recent


## The version for the corner: \a full without the branch and build tool,
## "v0.5.1+ · 2026-11-18".
static func short_version(full: String) -> String:
	var number := full.get_slice(" ", 0)
	var date := RegEx.create_from_string("\\d{4}-\\d{2}-\\d{2}").search(full)
	return "%s · %s" % [number, date.get_string()] if date else number


## Show the menu column (\a shown) or only the splash, as the backdrop of
## the other menu screens (options, setup, saves...).
func set_menu_shown(shown: bool) -> void:
	visible = true
	if _menu_shown and not shown and is_inside_tree():
		var owner_now := get_viewport().gui_get_focus_owner()
		_left_from = owner_now if owner_now and is_ancestor_of(owner_now) else null
	var back := shown and not _menu_shown
	_menu_shown = shown
	for control in _chrome:
		control.visible = shown
	_update_side()
	if back:
		_refocus.call_deferred()


## Show a status line instead of the menu, e.g. while a game starts.
func set_busy(message: String) -> void:
	var busy := not message.is_empty()
	_menu.visible = not busy
	_status.text = message
	_status.visible = busy
	# Loading: a spinner, and a tip to read meanwhile (a new one each time).
	if busy and not _spinner.visible:
		_tip.text = loading_tip(randi())
	_spinner.visible = busy
	_tip.visible = busy and not _tip.text.is_empty()
	_update_side()


## Show the menu with \a message under it, e.g. why a load failed.
func show_notice(message: String) -> void:
	_menu.visible = true
	_spinner.visible = false
	_tip.visible = false
	_status.text = message
	_status.visible = not message.is_empty()
	_update_side()


# Back from another screen: where the keyboard left the menu, else its lead.
func _refocus() -> void:
	if not _menu_shown or not _menu.visible or not is_inside_tree():
		return
	var target: Control = _continue if _continue.visible else _new_game
	if (
		is_instance_valid(_left_from)
		and not _left_from.is_queued_for_deletion()
		and _left_from.is_visible_in_tree()
		and not (_left_from is BaseButton and _left_from.disabled)
	):
		target = _left_from
	target.grab_focus()


# The recent games show with the menu, where there is room.
func _update_side() -> void:
	_side.visible = (
		_menu_shown
		and _ready_for_content
		and _menu.visible
		and _side_filled
		and size.x >= NARROW_WIDTH
	)


# The splash drifts slowly closer and back (not with reduced motion).
func _drift(splash: Control) -> void:
	if FOUi.reduce_motion:
		return
	# Around its centre, whatever size it gets (not yet known when built).
	splash.resized.connect(func(): splash.pivot_offset = splash.size / 2.0)
	var tween := splash.create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(splash, "scale", Vector2.ONE * DRIFT_SCALE, DRIFT_SECONDS)
	tween.tween_property(splash, "scale", Vector2.ONE, DRIFT_SECONDS)


## Beginner hint \a pick (of BEGINNER_HINT_01...) as plain text for the
## loading screen: links become the names they show, the number goes.
static func loading_tip(pick: int) -> String:
	var keys := []
	for i in range(1, 100):
		var key := "BEGINNER_HINT_%02d" % i
		# A text the stringtable lacks reads "ERROR: KEY".
		if TranslationServer.translate(key) in [key, "ERROR: " + key]:
			break
		keys.push_back(key)
	if keys.is_empty():
		return ""
	var text := TranslationServer.translate(keys[posmod(pick, keys.size())])
	var link := RegEx.create_from_string("\\[\\[[a-z_]+ ([A-Za-z0-9_]+)\\]\\]")
	for found in link.search_all(text):
		text = text.replace(found.get_string(), TranslationServer.translate(found.get_string(1)))
	# The names links stand for can hold markup of their own
	# (<encyclopedia ...>Outpost</encyclopedia>): plain text only.
	return FORichText.plain_text(RegEx.create_from_string("^\\d+:\\s*").sub(text, ""))


## Splash and logo file names for \a date (a Time date dictionary): April
## Fools, Christmas and Halloween get their own art, like the GG client.
static func seasonal_art(date: Dictionary) -> Array:
	match [date.get("month"), date.get("day")]:
		[4, 1]:
			return ["splash0104.png", "logo0104.png"]
		[12, 25]:
			return ["splash2512.png", "logo2512.png"]
		[10, 31]:
			return ["splash3110.png", "logo3110.png"]
	return ["splash.png", "logo.png"]


func _build() -> void:
	var art := seasonal_art(Time.get_date_dict_from_system())
	var splash := TextureRect.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.texture = without_bands(_load_art(art[0]))
	splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(splash)
	_drift(splash)

	# A glass column down the left: the logo, then the menu.
	var column := PanelContainer.new()
	column.theme_type_variation = "OverlayPanel"
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.custom_minimum_size.x = MENU_WIDTH
	add_child(column)
	_chrome.push_back(column)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", FOUi.tokens.space_6)
	column.add_child(layout)
	var logo := TextureRect.new()
	logo.texture = _load_art(art[1])
	logo.custom_minimum_size = Vector2(MENU_WIDTH - FOUi.tokens.space_8, LOGO_HEIGHT)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# The logo stays put whatever is below it (menu or loading).
	var top := Control.new()
	top.custom_minimum_size.y = FOUi.tokens.space_6
	layout.add_child(top)
	layout.add_child(logo)
	# A short window: a smaller logo and less space, so the menu fits.
	resized.connect(
		func():
			var short := size.y < SHORT_HEIGHT
			logo.custom_minimum_size.y = LOGO_HEIGHT * (0.6 if short else 1.0)
			var gap := FOUi.tokens.space_3 if short else FOUi.tokens.space_6
			layout.add_theme_constant_override("separation", gap)
			top.visible = not short
			_update_side()
	)

	var panel_box := VBoxContainer.new()
	panel_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(panel_box)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", FOUi.tokens.space_1)
	panel_box.add_child(_menu)
	# The pointed-at entry's description (two lines' room, so the menu
	# doesn't move).
	_hint = ScreenKit.label("", "SmallLabel")
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = FOUi.tokens.font_size_small * 3
	var hint_indent := MarginContainer.new()
	hint_indent.add_theme_constant_override("margin_left", FOUi.tokens.space_4)
	hint_indent.add_theme_constant_override("margin_right", FOUi.tokens.space_4)
	hint_indent.add_child(_hint)
	_spinner = FOSpinner.new(FOUi.tokens.icon_large)
	_spinner.visible = false
	panel_box.add_child(_spinner)
	_status = ScreenKit.label("", "SecondaryLabel")
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_box.add_child(_status)
	_tip = ScreenKit.label("", "SmallLabel")
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.visible = false
	panel_box.add_child(_tip)

	_build_continue()
	_new_game = _menu_button("TITLE_NEW_GAME", new_game_requested, "MenuItemPrimary")
	_content_buttons.push_back(_new_game)
	_content_buttons.push_back(_menu_button("TITLE_QUICK_START", quick_start_requested))
	_content_buttons.push_back(_menu_button("INTRO_BTN_MULTI_PLAYER", multiplayer_requested))
	_load = _menu_button("GAME_MENU_LOAD", load_requested)
	_content_buttons.push_back(_load)
	_menu.add_child(HSeparator.new())
	# What isn't playing: smaller, in two columns.
	var others := GridContainer.new()
	others.columns = 2
	_menu.add_child(others)
	for entry in [
		["MAP_BTN_PEDIA", pedia_requested],
		["OPTIONS_TITLE", options_requested],
		["TITLE_ABOUT", credits_requested],
		["TITLE_EXIT", exit_requested],
	]:
		var button := _menu_button(entry[0], entry[1], "MenuItemSmall", others)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry[0] == "MAP_BTN_PEDIA":
			_content_buttons.push_back(button)
	_menu.add_child(hint_indent)
	_new_game.call_deferred("grab_focus")

	_build_side()
	# The version, bottom right; the whole build string goes into bug reports.
	_version = _corner_link()
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_version.position -= Vector2(FOUi.tokens.space_4, FOUi.tokens.space_2)
	if is_instance_valid(GlobalFreeOrionNode):
		var full: String = GlobalFreeOrionNode.get_version()
		_version.text = short_version(full)
		_version.tooltip_text = "%s\n%s" % [full, tr("TITLE_COPY_VERSION")]
		_version.pressed.connect(
			func():
				DisplayServer.clipboard_set(full)
				_version.text = tr("TITLE_VERSION_COPIED")
		)
	add_child(_version)
	_chrome.push_back(_version)
	# The project's website, at the foot of the column.
	var website := _corner_link()
	website.text = tr("INTRO_BTN_WEBSITE")
	website.uri = WEBSITE
	var foot := MarginContainer.new()
	foot.add_theme_constant_override("margin_left", FOUi.tokens.space_4)
	foot.add_child(website)
	website.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	layout.add_child(foot)
	set_content_ready(false)


func _corner_link() -> LinkButton:
	var link := LinkButton.new()
	link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	link.add_theme_color_override("font_color", FOUi.tokens.text_secondary)
	link.add_theme_font_size_override("font_size", FOUi.tokens.font_size_small)
	return link


# Continue is a card: the empire's flag, and which game it goes back to.
func _build_continue() -> void:
	_continue = _menu_button("INTRO_BTN_CONTINUE", continue_requested, "MenuCard")
	_continue.text = ""
	_continue.visible = false
	_content_buttons.push_back(_continue)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", FOUi.tokens.space_3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue.add_child(row)
	_continue_flag = TextureRect.new()
	_continue_flag.custom_minimum_size = Vector2.ONE * FOUi.tokens.icon_large
	_continue_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_continue_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_continue_flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_continue_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_flag.visible = false
	row.add_child(_continue_flag)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	var name := ScreenKit.label(tr("INTRO_BTN_CONTINUE"), "TitleLabel")
	name.add_theme_color_override("font_color", FOUi.tokens.accent_hover)
	lines.add_child(name)
	_continue_detail = ScreenKit.label("")
	_continue_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_continue_detail.visible = false
	lines.add_child(_continue_detail)
	_continue_time = ScreenKit.label("", "SmallLabel")
	_continue_time.visible = false
	lines.add_child(_continue_time)
	# A button doesn't size to its children.
	var pad := Vector2(FOUi.tokens.space_4, FOUi.tokens.space_3)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = pad.x
	row.offset_right = -pad.x
	var fit := func():
		_continue.custom_minimum_size.y = row.get_combined_minimum_size().y + pad.y * 2
	row.minimum_size_changed.connect(fit)
	fit.call()


func _build_side() -> void:
	_side = PanelContainer.new()
	_side.theme_type_variation = "OverlayPanel"
	_side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_side.position -= Vector2(FOUi.tokens.space_4, FOUi.tokens.space_8 + FOUi.tokens.space_2)
	_side_list = VBoxContainer.new()
	_side_list.add_theme_constant_override("separation", FOUi.tokens.space_2)
	_side.add_child(_side_list)
	add_child(_side)


func _menu_button(
	key: String, pressed: Signal, variation := "MenuItem", parent: Container = null
) -> Button:
	var button := Button.new()
	button.text = tr(key)
	button.theme_type_variation = variation
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func(): pressed.emit())
	# What it does, under the menu, while focused. Pointing at an entry
	# focuses it, so the mouse and the keys never light two entries.
	button.focus_entered.connect(func(): _hint.text = tr(key + "_HINT"))
	button.mouse_entered.connect(
		func():
			if not button.disabled:
				button.grab_focus()
	)
	(parent if parent else _menu).add_child(button)
	return button


## \a texture without the black bands above and below its picture (the
## default splash has them baked in, so they would show even when it
## covers the screen).
static func without_bands(texture: Texture2D) -> Texture2D:
	var image := texture.get_image() if texture else null
	if image == null:
		return texture
	if image.is_compressed():
		image = image.duplicate()
		image.decompress()
	var rows := image.get_height()
	var top := 0
	while top < rows / 3 and _dark_row(image, top):
		top += 1
	var bottom := rows - 1
	while bottom > rows * 2 / 3 and _dark_row(image, bottom):
		bottom -= 1
	if top == 0 and bottom == rows - 1:
		return texture
	var cropped := AtlasTexture.new()
	cropped.atlas = texture
	cropped.region = Rect2(0, top, image.get_width(), bottom - top + 1)
	return cropped


# Whether row \a y of \a image is (nearly) black, from a few samples.
static func _dark_row(image: Image, y: int) -> bool:
	var width := image.get_width()
	for i in 16:
		if image.get_pixel(width * i / 16, y).get_luminance() > 0.05:
			return false
	return true


static func _load_art(file: String) -> Texture2D:
	var path := ART_DIR + file
	return load(path) if ResourceLoader.exists(path) else null
