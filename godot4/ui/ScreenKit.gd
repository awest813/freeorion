class_name ScreenKit
extends RefCounted
## Small builders shared by full screens (production, research, ...), so
## they look and behave alike.

## The game's own button art for screens, by their title key (as GG's map
## buttons show them).
const HEADER_ICONS := {
	"PRODUCTION_WND_TITLE": "icons/buttons/production.png",
	"RESEARCH_WND_TITLE": "icons/buttons/research.png",
	"MAP_BTN_GOVERNMENT": "icons/buttons/government.png",
	"MAP_BTN_DESIGN": "icons/buttons/design.png",
	"MAP_BTN_OBJECTS": "icons/buttons/objects.png",
	"EMPIRES_TITLE": "icons/buttons/empires.png",
	"COMBAT_REPORT_TITLE": "icons/combat.png",
	"MESSAGES_PANEL_TITLE": "icons/buttons/messages.png",
	"MAP_BTN_PEDIA": "icons/buttons/pedia.png",
}


static func label(text: String, variation := "") -> Label:
	var result := Label.new()
	# Callers translate; names and numbers must not go through the stringtable
	# (the label has no parent yet to inherit this from).
	result.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	result.text = text
	result.theme_type_variation = variation
	return result


## Fixed-size art icon; empty placeholder when the file is missing.
## Draw \a row (a list row) as a card: a soft fill with a hairline edge and
## a cut corner, and a band of \a band down its left side (a category's
## colour). The row keeps its own children and input; spacers before and
## after them clear the band and the edge.
static func card(row: Control, band: Color) -> void:
	var tokens: FOTokens = FOUi.tokens
	var style := FOThemeBuilder.cut(
		FOThemeBuilder.box(tokens, Color(tokens.surface_raised, 0.7), tokens.border, 0, 0),
		tokens,
		tokens.chamfer_small
	)
	var band_width := tokens.space_1
	var edge := band_width + tokens.space_2
	var spacer := Control.new()
	spacer.custom_minimum_size.x = edge
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.move_child(spacer, 0)
	var end := Control.new()
	end.custom_minimum_size.x = tokens.space_2
	end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(end)
	# Pointed at, the card lifts: a lighter fill and a stronger edge.
	var lit := FOThemeBuilder.cut(
		FOThemeBuilder.box(tokens, tokens.surface_overlay, tokens.border_strong, 0, 0),
		tokens,
		tokens.chamfer_small
	)
	row.mouse_entered.connect(row.queue_redraw)
	row.mouse_exited.connect(row.queue_redraw)
	row.draw.connect(
		func():
			var area := Rect2(Vector2.ZERO, row.size)
			var hovered := area.has_point(row.get_local_mouse_position())
			row.draw_style_box(lit if hovered else style, area)
			var top := float(tokens.chamfer_small)
			row.draw_rect(Rect2(0, top, band_width, maxf(0.0, row.size.y - top)), band)
	)
	row.queue_redraw()


## An empty view: \a art_path's picture (if any), faded, over \a text,
## centred in the space it is given.
static func empty_state(art_path: String, text: String) -> Control:
	var tokens: FOTokens = FOUi.tokens
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", tokens.space_4)
	var art := icon(art_path, tokens.icon_large)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.modulate = Color(1, 1, 1, 0.35)
	art.visible = art.texture != null  # no picture: the line alone
	box.add_child(art)
	var message := label(text, "SecondaryLabel")
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = tokens.space_8 * 12
	message.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(message)
	return box


## A section caption: \a text in the display face's spaced capitals
## ("SectionCaps").
static func section(text: String) -> Label:
	var caption := label(text, "SectionCaps")
	caption.uppercase = true
	return caption


static func icon(path: String, size: int = -1, fallback: Texture2D = null) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = FOArt.icon(path)
	if rect.texture == null:
		rect.texture = fallback
	var side := size if size > 0 else FOUi.tokens.icon_large
	rect.custom_minimum_size = Vector2(side, side)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


static func small_button(text: String, tooltip_key: String, enabled := true) -> Button:
	var button := Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = text
	button.theme_type_variation = "GhostButton"
	button.tooltip_text = TranslationServer.translate(tooltip_key)
	button.disabled = not enabled
	# Its icon now, not once in the tree: a glyph no font has (⌖) would be
	# shaped first, searching the system's fonts, on every queue row.
	FOUi.adopt_glyph(button)
	return button


## Have \a tabs use the small font where their names would else not all fit
## (the rest would hide behind arrows).
static func snug_tabs(tabs: TabBar) -> void:
	# By id: the tabs may be gone by the time the deferred call comes.
	tabs.resized.connect(_fit_tabs.bind(tabs.get_instance_id()), CONNECT_DEFERRED)


static func _fit_tabs(id: int) -> void:
	var tabs := instance_from_id(id) as TabBar
	# The font changes the height, which must not start this again.
	if tabs == null or tabs.get_meta("fitted_width", -1.0) == tabs.size.x:
		return
	tabs.set_meta("fitted_width", tabs.size.x)
	var wide := 0.0
	var font := tabs.get_theme_font("font")
	var style := tabs.get_theme_stylebox("tab_unselected")
	tabs.remove_theme_font_size_override("font_size")
	var usual := tabs.get_theme_font_size("font_size")
	for i in tabs.tab_count:
		wide += font.get_string_size(tabs.get_tab_title(i), 0, -1, usual).x
		wide += style.get_minimum_size().x + tabs.get_theme_constant("h_separation")
	if wide > tabs.size.x:
		tabs.add_theme_font_size_override("font_size", FOUi.tokens.font_size_small)


## Vertical list that fills its column.
static func list() -> VBoxContainer:
	var result := VBoxContainer.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


## Scroll container for \a content that expands vertically and keeps rows
## clear of the scrollbar. With \a ring_room, also keeps the focus ring
## (drawn outside a row) clear of its edges: for a list whose first row takes
## the focus when its screen opens.
static func scrolling(content: Control, ring_room := false) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	# Keyboard focus moving down the list brings its row into view.
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var gutter := MarginContainer.new()
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_top", "margin_bottom"]:
		gutter.add_theme_constant_override(side, FOUi.tokens.focus_width if ring_room else 0)
	gutter.add_theme_constant_override("margin_right", FOUi.tokens.space_4)
	gutter.add_child(content)
	scroll.add_child(gutter)
	return scroll


## Screen header: title, an info label (returned) and a close button.
static func header(parent: Control, title_key: String, on_close: Callable) -> Label:
	var row := HBoxContainer.new()
	parent.add_child(row)
	if HEADER_ICONS.has(title_key):
		var heading_icon := icon(HEADER_ICONS[title_key], FOUi.tokens.icon + FOUi.tokens.space_1)
		heading_icon.name = "HeaderIcon"
		row.add_child(heading_icon)
	var title := label(TranslationServer.translate(title_key), "HeadingLabel")
	row.add_child(title)
	# The info line takes the spare width and wraps: a long status (such as
	# "Created ... It can be built from the production screen.") must not
	# widen the whole screen past the window.
	var info := label("", "SecondaryLabel")
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_END
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(info)
	var close := small_button("✕", "PANEL_CLOSE")
	close.pressed.connect(on_close)
	row.add_child(close)
	return info


static func turns_text(turns: int) -> String:
	if turns < 0:
		return TranslationServer.translate("PRODUCTION_NEVER")
	if turns == 1:
		return TranslationServer.translate("MAP_ROUTE_ETA_ONE")
	return TranslationServer.translate("MAP_ROUTE_ETA").replace("%1%", str(turns))


## Show that what is dragged would go before \a card (a queue card): an
## accent outline with a thick top; its siblings lose theirs.
static func mark_drop_target(card: Control) -> void:
	var parent := card.get_parent()
	if parent:
		for sibling in parent.get_children():
			if sibling != card:
				_unmark(sibling)
	if card.has_meta("drop_mark"):
		return
	# The card's own style to put back (false for none: a null meta is no
	# meta at all).
	var previous: Variant = (
		card.get_theme_stylebox("panel") if card.has_theme_stylebox_override("panel") else false
	)
	card.set_meta("drop_mark", previous)
	var base := card.get_theme_stylebox("panel")
	var style: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
	style.border_color = FOUi.tokens.accent
	style.set_border_width_all(FOUi.tokens.border_width)
	style.border_width_top = FOUi.tokens.focus_width + FOUi.tokens.border_width
	card.add_theme_stylebox_override("panel", style)


## Drop the marks mark_drop_target() left in \a container (a drag ended).
static func clear_drop_marks(container: Node) -> void:
	for child in container.get_children():
		_unmark(child)


static func _unmark(node: Node) -> void:
	if not node.has_meta("drop_mark"):
		return
	var previous: Variant = node.get_meta("drop_mark")
	node.remove_meta("drop_mark")
	if previous is StyleBox:
		node.add_theme_stylebox_override("panel", previous)
	else:
		node.remove_theme_stylebox_override("panel")


static func clear(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()


## Translation of \a key, or a readable form of the key itself when the
## stringtable has no entry (e.g. "PC_GENERAL" -> "General").
static func tr_or_name(key: String) -> String:
	var text := TranslationServer.translate(key)
	if not text.begins_with("ERROR: "):
		return text
	var parts := key.split("_")
	if parts.size() > 1 and parts[0].length() <= 3:
		parts.remove_at(0)
	return " ".join(parts).capitalize()


## A link to Pedia article \a arg of \a kind, showing \a text; clicking it
## calls \a on_link(kind, arg).
static func pedia_link(kind: String, arg: String, text: String, on_link: Callable) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text = FORichText.to_bbcode("<%s %s>%s</%s>" % [kind, arg, text, kind])
	label.meta_clicked.connect(
		func(meta: Variant):
			var link := FORichText.parse_link(str(meta))
			on_link.call(link["kind"], link["arg"])
	)
	return label


## The controls in \a root (tree order) that take keyboard focus: visible,
## enabled, and (unless \a text_ok) not text fields, which would take the
## keys meant for shortcuts.
static func focusables(root: Node, text_ok := true) -> Array[Control]:
	var found: Array[Control] = []
	for child in root.get_children():
		var control := child as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var takes := control.focus_mode == Control.FOCUS_ALL
		if control is BaseButton and control.disabled:
			takes = false
		if not text_ok and (control is LineEdit or control is TextEdit):
			takes = false
		if takes:
			found.push_back(control)
		found.append_array(focusables(control, text_ok))
	return found


static func first_focusable(root: Node, text_ok := false) -> Control:
	var found := focusables(root, text_ok)
	return found[0] if not found.is_empty() else null


## Give keyboard focus to \a root's first focusable control (if any).
static func focus_first(root: Node) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var target := first_focusable(root)
	if target == null:
		target = first_focusable(root, true)
	if target:
		target.grab_focus()
