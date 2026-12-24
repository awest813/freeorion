extends GutTest
## Layouts that give way to longer words (French, Russian, Spanish).

const FAKE_OBJECTS := preload("res://test/unit/fake_objects_source.gd")


func test_map_modes_go_above_the_minimap_where_both_do_not_fit():
	var middle := Control.new()
	add_child_autofree(middle)
	var row := MapAidsRow.new()
	var picker := Control.new()
	picker.custom_minimum_size = Vector2(180, 30)
	row.modes.add_child(picker)
	var minimap := Control.new()
	minimap.custom_minimum_size = Vector2(250, 190)
	row.maps.add_child(minimap)
	middle.add_child(row)
	middle.size = Vector2(500, 600)
	await wait_process_frames(2)
	assert_false(row.vertical, "side by side")
	middle.size = Vector2(400, 600)
	await wait_process_frames(2)
	assert_true(row.vertical, "one above the other")
	minimap.visible = false
	await wait_process_frames(2)
	assert_false(row.vertical, "alone again")


func test_objects_screen_fits_1280_in_every_language():
	var options := Engine.get_singleton("FOOptions")
	var previous: String = options.get_language()
	for language in ["en", "de", "fr", "ru", "es"]:
		assert_true(options.set_language(language))
		var screen := ObjectsScreen.new()
		screen.source = FAKE_OBJECTS.new()
		screen.theme = FOUi.theme
		add_child(screen)
		await wait_process_frames(2)
		assert_lte(screen.get_combined_minimum_size().x, 1280.0, language)
		screen.free()
	options.set_language(previous)


func test_lobby_columns_line_up():
	var list := LobbyPlayerList.new()
	list.theme = FOUi.theme
	add_child_autofree(list)
	var players := [
		{"player_id": 1, "player_name": "Alice", "client_type": "player", "ready": true},
		{"player_id": 2, "player_name": "Bob", "client_type": "player", "ready": false},
		{"player_id": -1, "player_name": "AI_1", "client_type": "ai"},
	]
	list.show_lobby({"new_game": true, "players": players}, 1, true, true)
	# Again, as each lobby update does: the old rows are still there.
	list.show_lobby({"new_game": true, "players": players}, 1, true, true)
	list.size = Vector2(840, 300)
	await wait_process_frames(3)
	var starts := {}
	assert_eq(list.row_count(), 3)
	for row in list._rows.get_children().filter(
		func(r): return r is HBoxContainer and not r.is_queued_for_deletion()
	):
		starts[roundf(row.get_child(2).global_position.x)] = true
	assert_eq(starts.size(), 1, "empire names start at one place: %s" % [starts.keys()])
