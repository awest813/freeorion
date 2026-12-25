extends GutTest
## TitleScreen and GalaxySetupScreen without starting a game.

const FakeOptions := preload("res://test/unit/fake_options_source.gd")


func test_seasonal_art():
	assert_eq(TitleScreen.seasonal_art({"month": 4, "day": 1})[0], "splash0104.png")
	assert_eq(TitleScreen.seasonal_art({"month": 12, "day": 25})[1], "logo2512.png")
	assert_eq(TitleScreen.seasonal_art({"month": 10, "day": 31})[0], "splash3110.png")
	assert_eq(TitleScreen.seasonal_art({"month": 7, "day": 14}), ["splash.png", "logo.png"])


func test_title_menu_waits_for_content():
	var title := TitleScreen.new()
	add_child_autofree(title)
	var new_game := _button(title, tr("TITLE_NEW_GAME"))
	assert_true(new_game.disabled, "Needs content first")
	assert_false(_button(title, tr("OPTIONS_TITLE")).disabled, "Options always available")
	title.set_content_ready(true)
	assert_false(new_game.disabled)
	watch_signals(title)
	new_game.pressed.emit()
	assert_signal_emitted(title, "new_game_requested")
	title.set_busy(tr("TITLE_STARTING"))
	assert_false(title._menu.visible)


func test_setup_reads_and_writes_options():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	var shape: OptionButton = setup._editors["setup.galaxy.shape"]
	assert_eq(shape.get_item_metadata(shape.selected), "RING")
	assert_ne(setup._preview.shape, "", "Shape preview shown")
	var stars: SpinBox = setup._editors["setup.star.count"]
	assert_eq(stars.value, 150.0)

	shape.select(GalaxySetupScreen._choice_index(shape, "CLUSTER"))
	shape.item_selected.emit(shape.selected)
	stars.value = 60
	(setup._editors["setup.empire.name"] as LineEdit).text = "Terran Union"
	watch_signals(setup)
	_button(setup, tr("TITLE_START_GAME")).pressed.emit()
	assert_signal_emitted(setup, "start_requested")
	assert_eq(setup.source.get_value("setup.galaxy.shape"), "CLUSTER")
	assert_eq(setup.source.get_value("setup.star.count"), 60)
	assert_eq(setup.source.get_value("setup.empire.name"), "Terran Union")


func test_species_and_colour():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	var species: OptionButton = setup._editors["setup.initial.species"]
	assert_eq(species.item_count, 3, "Two playable species and Random")
	assert_eq(species.get_item_metadata(species.selected), "SP_EGASSEM")
	assert_eq(species.get_item_metadata(2), "RANDOM")
	assert_eq(setup._traits.text, "++  Great Industry: 200%", "What the species is good at")
	species.select(2)
	setup._update_identity()
	assert_eq(setup._traits.text, "")
	var swatches := setup._colors.get_children()
	assert_eq(swatches.size(), 3)
	assert_true(swatches[1].button_pressed, "The stored colour is picked")
	swatches[2].pressed.emit()
	species.select(0)
	assert_true(setup.apply())
	assert_eq(setup.source.get_value("setup.empire.color.index"), 2)
	assert_eq(setup.source.get_value("setup.initial.species"), "SP_HUMAN")


func test_game_rules_page():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	assert_eq(setup._rule_tabs.tab_count, 3, "General, Balance, Test")
	assert_eq(setup._rule_tabs.get_tab_title(0), tr("GENERAL"))
	await wait_process_frames(1)
	var rows := setup._rule_list.get_children()
	assert_eq(rows.size(), 2, "General has two rules")
	var rounds: SpinBox = rows[0].get_child(1)
	assert_eq(rounds.max_value, 20.0)
	assert_true(rows[0].get_child(2).disabled, "No reset while at the default")
	rounds.value = 6
	assert_false(rows[0].get_child(2).disabled)
	(rows[1].get_child(1) as CheckBox).button_pressed = true
	setup._rule_tabs.current_tab = 2
	await wait_process_frames(1)
	var choice: OptionButton = setup._rule_list.get_child(0).get_child(1)
	choice.select(1)
	choice.item_selected.emit(1)
	assert_eq(
		setup.changed_rules(),
		{
			"RULE_NUM_COMBAT_ROUNDS": 6,
			"RULE_AGGRESSIVE_SHIPS_COMBAT_VISIBLE": true,
			"RULE_TEST_STRING": "OBSERVER",
		}
	)
	assert_true(setup.apply())
	assert_eq(setup.source.rules_set, setup.changed_rules(), "Only changed rules are sent")


func test_rule_tooltips_show_no_markup():
	var setup: GalaxySetupScreen = autofree(GalaxySetupScreen.new())
	var row: Control = autofree(
		(
			setup
			. _rule_row(
				{
					"name": "RULE",
					"type": "toggle",
					"value": true,
					"default": true,
					"description": "<u>If On</u>: see <tech SHP_ZORTRIUM_ARMOR>Zortrium</tech>.",
				}
			)
		)
	)
	assert_eq(row.get_child(0).tooltip_text, "If On: see Zortrium.")
	assert_eq(row.get_child(1).tooltip_text, "If On: see Zortrium.")


func test_refused_rules_keep_the_screen():
	var setup := GalaxySetupScreen.new()
	var fake := _setup_options()
	fake.refuse_rules = true
	setup.source = fake
	add_child_autofree(setup)
	setup.refresh()
	assert_false(setup.apply())
	assert_string_contains(setup._status.text, tr("GSETUP_TAB_RULES"))


func test_star_count_field_clamps_to_range():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	var stars: SpinBox = setup._editors["setup.star.count"]
	stars.value = 5
	assert_eq(stars.value, 10.0, "Field keeps the option's minimum")


func test_setup_refusal_keeps_screen():
	var setup := GalaxySetupScreen.new()
	var fake := _setup_options()
	fake.options["setup.star.count"]["min"] = 100  # stricter than the field
	setup.source = fake
	add_child_autofree(setup)
	setup.refresh()
	(setup._editors["setup.star.count"] as SpinBox).value = 60
	watch_signals(setup)
	_button(setup, tr("TITLE_START_GAME")).pressed.emit()
	assert_signal_not_emitted(setup, "start_requested")
	assert_string_contains(setup._status.text, "setup.star.count")


func _setup_options() -> RefCounted:
	var fake := FakeOptions.new()
	fake.options["setup.galaxy.shape"] = {"value": "RING", "default": "DISC", "description": ""}
	fake.options["setup.empire.name"] = {"value": "Empire", "default": "", "description": ""}
	fake.options["setup.galaxy.age"] = {
		"value": "GALAXY_SETUP_MEDIUM", "default": "GALAXY_SETUP_MEDIUM", "description": ""
	}
	fake.options["setup.initial.species"] = {
		"value": "SP_EGASSEM", "default": "SP_HUMAN", "description": ""
	}
	fake.options["setup.empire.color.index"] = {"value": 1, "default": 9, "description": ""}
	return fake


func _button(node: Node, text: String) -> Button:
	for button: Button in node.find_children("*", "Button", true, false):
		# Interface glyphs move to the "glyph" meta (FOUi.adopt_glyph()).
		if button.get_meta("glyph", button.text) == text:
			return button
	return null


func test_setup_walks_three_steps():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	assert_true(setup._pages[0].visible, "the empire first")
	assert_true(setup._species.is_visible_in_tree())
	assert_false(setup._editors["setup.galaxy.shape"].is_visible_in_tree())
	setup._next.pressed.emit()
	assert_true(setup._editors["setup.galaxy.shape"].is_visible_in_tree(), "then the galaxy")
	setup._next.pressed.emit()
	assert_true(setup._pages[2].visible, "then the rules")
	assert_false(setup._next.visible, "the last step")


func test_setup_says_how_much_room_each_empire_gets():
	assert_string_contains(GalaxySetupScreen.room_text(60, 7), tr("GSETUP_ROOM_CROWDED"))
	assert_string_contains(GalaxySetupScreen.room_text(150, 7), tr("GSETUP_ROOM_BALANCED"))
	assert_string_contains(GalaxySetupScreen.room_text(300, 4), tr("GSETUP_ROOM_SPACIOUS"))
	assert_eq(
		GalaxySetupScreen.room_text(150, 1),
		tr("GSETUP_ROOM_ALONE").replace("%1%", "150"),
		'no rivals: no "1 empires"'
	)
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	var stars: SpinBox = setup._editors["setup.star.count"]
	var ais: SpinBox = setup._editors["setup.ai.player.count"]
	stars.value = 40
	ais.value = 9
	assert_eq(setup._room.text, GalaxySetupScreen.room_text(40, 10), "follows the numbers")


func test_start_needs_both_names():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	var empire: LineEdit = setup._editors["setup.empire.name"]
	assert_false(setup._start.disabled, "Named: ready to start")
	empire.text = "  "
	empire.text_changed.emit(empire.text)
	assert_true(setup._start.disabled)
	assert_eq(setup._start.tooltip_text, tr("GSETUP_NEEDS_NAMES"))
	assert_eq(setup._identity.text, tr("GSETUP_UNNAMED"), "The card says it has no name")
	empire.text = "Free Worlds"
	empire.text_changed.emit(empire.text)
	assert_false(setup._start.disabled)
	assert_eq(setup._identity.text, "Free Worlds")


func test_empire_and_galaxy_fields_line_up():
	var setup := GalaxySetupScreen.new()
	setup.source = _setup_options()
	add_child_autofree(setup)
	setup.refresh()
	await wait_process_frames(1)
	var empire_label: Control = setup._pages[0].get_child(0)
	var galaxy_label: Control = setup._pages[1].get_child(0)
	assert_eq(empire_label.custom_minimum_size.x, galaxy_label.custom_minimum_size.x)
	assert_gt(empire_label.custom_minimum_size.x, 0.0)


func test_a_tiny_galaxy_looks_tiny():
	var preview := GalaxyPreview.new()
	preview.systems = 10
	assert_eq(preview._points.size(), 40, "Four stars a system")
	preview.free()


# The engine reads a visibility level by its name only.
func test_every_rule_can_be_set_to_what_it_lists():
	var rules := FOGameRules.list_rules()
	if rules.is_empty():
		pending("no game rules without content")
		return
	for rule: Dictionary in rules:
		var name: String = rule["name"]
		assert_true(FOGameRules.set_rules({name: rule["default"]}), name + " default")
		for choice: String in rule.get("choices", []):
			assert_true(FOGameRules.set_rules({name: choice}), name + " " + choice)
	assert_true(FOGameRules.set_rules({}))


# The title resets the rules a played or loaded game left behind this way.
func test_empty_rules_restore_the_defaults():
	var toggles := FOGameRules.list_rules().filter(func(r): return r["type"] == "toggle")
	if toggles.is_empty():
		pending("no game rules without content")
		return
	var rule: Dictionary = toggles[0]
	var value := func() -> bool:
		var same := func(r: Dictionary) -> bool: return r["name"] == rule["name"]
		return FOGameRules.list_rules().filter(same)[0]["value"]
	assert_true(FOGameRules.set_rules({rule["name"]: not rule["default"]}))
	assert_eq(value.call(), not rule["default"])
	assert_true(FOGameRules.set_rules({}))
	assert_eq(value.call(), rule["default"])
