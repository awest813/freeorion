extends GutTest
## Title (Continue, Pedia), options (language, fullscreen) and galaxy setup
## (random seed).

const FakeOptions := preload("res://test/unit/fake_options_source.gd")


func _buttons(screen: TitleScreen) -> Array:
	return screen._menu.find_children("*", "Button", true, false).filter(func(c): return c.visible)


func test_continue_leads_when_there_are_saves():
	var title := TitleScreen.new()
	add_child_autofree(title)
	title.set_content_ready(true)
	assert_false(title._continue.visible, "hidden without saves")
	title.set_can_continue(true)
	var first: Button = _buttons(title)[0]
	assert_eq(first, title._continue)
	assert_eq(first.theme_type_variation, "MenuCard")
	assert_eq(title._new_game.theme_type_variation, "MenuItem", "one primary item")
	watch_signals(title)
	first.pressed.emit()
	assert_signal_emitted(title, "continue_requested")


func test_pedia_on_the_title():
	var title := TitleScreen.new()
	add_child_autofree(title)
	title.set_content_ready(true)
	watch_signals(title)
	for button: Button in _buttons(title):
		if button.text == tr("MAP_BTN_PEDIA"):
			button.pressed.emit()
	assert_signal_emitted(title, "pedia_requested")


func _save(empire: String, seed: String, turn: int) -> Dictionary:
	return {
		"empire": empire,
		"seed": seed,
		"turn": turn,
		"path": "/saves/%s%s%d.sav" % [empire, seed, turn],
		"file": "a.sav",
		"time": "2026-12-01T10:00:00",
	}


func test_recent_games_are_the_newest_saves_of_the_other_games():
	var saves := [
		_save("Terran", "a", 9),
		_save("Terran", "a", 8),
		_save("Egassem", "a", 30),
		_save("Terran", "b", 5),
		_save("Egassem", "a", 29),
		_save("Laenfa", "c", 2),
		_save("Laenfa", "d", 1),
	]
	var recent := TitleScreen.recent_games(saves, 3)
	assert_eq(recent, [saves[2], saves[3], saves[5]])
	assert_eq(TitleScreen.recent_games([saves[0], saves[1]], 3), [])

	var title := TitleScreen.new()
	add_child_autofree(title)
	title.size = Vector2(1280, 800)
	title.set_content_ready(true)
	title.set_saves(saves)
	assert_true(title._side.visible)
	var cards := title._side_list.find_children("*", "Button", true, false)
	assert_eq(cards.size(), 3)
	watch_signals(title)
	cards[1].pressed.emit()
	assert_signal_emitted_with_parameters(title, "load_save_requested", [saves[3]["path"]])
	title.set_busy("Loading the game…")
	assert_false(title._side.visible, "out of the way while loading")
	title.set_busy("")
	assert_true(title._side.visible)
	title.set_menu_shown(false)
	assert_false(title._side.visible, "and behind another screen")
	title.set_menu_shown(true)
	title.set_saves([saves[0]])
	assert_false(title._side.visible, "Continue has the only game")


func test_new_players_are_shown_the_guide():
	var title := TitleScreen.new()
	add_child_autofree(title)
	title.size = Vector2(1280, 800)
	title.set_content_ready(true)
	title.set_saves([])
	assert_true(title._side.visible)
	watch_signals(title)
	title._side_list.find_children("*", "Button", true, false)[0].pressed.emit()
	assert_signal_emitted(title, "guide_requested")


func test_the_menu_takes_the_focus_back():
	var title := TitleScreen.new()
	add_child_autofree(title)
	title.set_content_ready(true)
	title.set_can_continue(true, "Terran Imperium · Turn 3")
	await wait_process_frames(1)
	title._load.grab_focus()
	title.set_menu_shown(false)
	title.set_menu_shown(true)
	await wait_process_frames(1)
	assert_true(title._load.has_focus(), "where it was left")
	title.set_menu_shown(false)
	title._load.disabled = true
	title.set_menu_shown(true)
	await wait_process_frames(1)
	assert_true(title._continue.has_focus(), "else the lead")


func test_short_version():
	assert_eq(
		TitleScreen.short_version("v0.5.1+ some/branch [build 2026-11-18.a2d2c66] CMake"),
		"v0.5.1+ · 2026-11-18"
	)
	assert_eq(TitleScreen.short_version("v0.5.1"), "v0.5.1")


func test_language_picker():
	var screen := OptionsScreen.new()
	var fake := FakeOptions.new()
	screen.source = fake
	add_child_autofree(screen)
	screen.refresh()
	assert_eq(screen._language.item_count, 3)
	assert_eq(screen._language.get_item_metadata(screen._language.selected), "en")
	screen._language.select(0)
	screen._language.item_selected.emit(0)
	assert_eq(fake.language, "de")
	assert_eq(screen._status.text, tr("OPTIONS_LANGUAGE_CHANGED"))


func test_fullscreen_switch_is_remembered():
	var screen := OptionsScreen.new()
	var fake := FakeOptions.new()
	screen.source = fake
	add_child_autofree(screen)
	screen.refresh()
	assert_false(screen._fullscreen.button_pressed)
	screen._fullscreen.button_pressed = true
	assert_true(fake.get_value(FOWindow.OPTION_FULLSCREEN))
	assert_true(fake.committed)
	# The window's own options aren't listed among the others.
	screen._search.text = "video.windowed"
	screen._refresh_list()
	var texts := screen._list.find_children("*", "Label", true, false).map(func(l): return l.text)
	assert_false(texts.any(func(t): return t.begins_with("video.windowed")))


func test_random_seed():
	var first := GalaxySetupScreen.random_seed()
	assert_eq(first.length(), 8)
	var seeds := {}
	for i in 20:
		seeds[GalaxySetupScreen.random_seed()] = true
	assert_gt(seeds.size(), 15, "seeds differ")
	var setup := GalaxySetupScreen.new()
	setup.source = FakeOptions.new()
	add_child_autofree(setup)
	var edit: LineEdit = setup._editors["setup.seed"]
	var roll: Button = edit.get_parent().get_child(1)
	roll.pressed.emit()
	assert_eq(edit.text.length(), 8)


func test_loading_shows_a_spinner_and_a_tip():
	var title := TitleScreen.new()
	add_child_autofree(title)
	title.set_busy("Creating the galaxy…")
	assert_true(title._spinner.visible)
	assert_true(title._tip.visible)
	assert_false(title._tip.text.contains("[["), "links become names")
	assert_false(title._tip.text.begins_with("1:"), "no hint number")
	title.set_busy("")
	assert_false(title._spinner.visible)
	assert_true(title._menu.visible)


func test_every_loading_tip_is_plain_text():
	var shown := {}
	for pick in 100:
		var tip := TitleScreen.loading_tip(pick)
		if shown.has(tip):
			continue
		shown[tip] = true
		assert_false(tip.contains("<") or tip.contains("[["), "Markup left in: " + tip.left(80))
		assert_false(tip.contains("ERROR"), "A tip that doesn't exist: " + tip.left(80))
	assert_gt(shown.size(), 5, "Several tips")
