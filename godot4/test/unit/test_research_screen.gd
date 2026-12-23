extends GutTest
## ResearchScreen with an in-memory source.

const FakeSource := preload("res://test/unit/fake_research_source.gd")

var screen: ResearchScreen
var fake: RefCounted


func before_each():
	screen = ResearchScreen.new()
	fake = FakeSource.new()
	screen.source = fake
	add_child_autofree(screen)
	screen.refresh()
	await wait_process_frames(1)


func test_queue_and_points():
	assert_eq(screen._queue_list.get_child_count(), 2)
	assert_eq(
		screen._points.text, tr("RESEARCH_POINTS").replace("%1%", "4.5").replace("%2%", "7.5")
	)


func test_researchable_filter_sorted_by_cost():
	assert_eq(
		_catalog_names(),
		[
			tr("LRN_ALGO_ELEGANCE"),
			tr("GRO_PLANET_ECOL"),
			tr("PRO_ROBOTIC_PROD"),
			tr("SHP_ZORTRIUM_PLATE")
		]
	)


func test_open_and_complete_filters():
	screen._filter.current_tab = ResearchScreen.FILTERS.find("open")
	await wait_process_frames(1)
	assert_has(_catalog_names(), tr("SHP_WEAPON_1_2"), "Partly available techs are open")
	assert_does_not_have(_catalog_names(), tr("LRN_PHYS_BRAIN"))
	screen._filter.current_tab = ResearchScreen.FILTERS.find("complete")
	await wait_process_frames(1)
	assert_eq(_catalog_names(), [tr("LRN_PHYS_BRAIN")])


func test_category_and_search():
	var index := -1
	for i in screen._category.item_count:
		if screen._category.get_item_metadata(i) == "LEARNING_CATEGORY":
			index = i
	screen._category.select(index)
	screen._category.item_selected.emit(index)
	await wait_process_frames(1)
	assert_eq(_catalog_names(), [tr("LRN_ALGO_ELEGANCE")])
	screen._category.select(0)
	screen._category.item_selected.emit(0)
	screen._search.text = tr("SHP_ZORTRIUM_PLATE").substr(0, 5)
	screen._search.text_changed.emit(screen._search.text)
	await wait_process_frames(1)
	assert_has(_catalog_names(), tr("SHP_ZORTRIUM_PLATE"))


func test_queued_techs_cannot_be_added_again():
	var add := _button_in(screen._catalog.get_child(0), tr("RESEARCH_QUEUED"))
	assert_not_null(add)
	assert_true(add.disabled)
	assert_eq(add.text, tr("RESEARCH_QUEUED"))


func test_orders():
	var robotics := _row_for(tr("PRO_ROBOTIC_PROD"))
	_button_in(robotics, tr("PRODUCTION_ADD")).pressed.emit()
	_button_in(screen._queue_list.get_child(1), "▲").pressed.emit()
	_button_in(screen._queue_list.get_child(0), "✕").pressed.emit()
	assert_eq(
		fake.calls,
		[
			["enqueue", "PRO_ROBOTIC_PROD"],
			["move", "GRO_PLANET_ECOL", 0],
			["remove", "LRN_ALGO_ELEGANCE"],
		]
	)


func test_moving_down_aims_past_the_next_tech():
	# The engine inserts before the tech at the index, so first-to-second asks for 2.
	_button_in(screen._queue_list.get_child(0), "▼").pressed.emit()
	assert_eq(fake.calls, [["move", "LRN_ALGO_ELEGANCE", 2]])


func test_info_button_requests_pedia():
	watch_signals(screen)
	_button_in(_row_for(tr("PRO_ROBOTIC_PROD")), "?").pressed.emit()
	assert_signal_emitted_with_parameters(screen, "pedia_requested", ["tech", "PRO_ROBOTIC_PROD"])


func _catalog_names() -> Array:
	var names := []
	for row in screen._catalog.get_children():
		var labels := row.find_children("*", "Label", true, false)
		if labels.size() > 1:
			names.push_back(labels[0].text)
	return names


func _row_for(title: String) -> Node:
	for row in screen._catalog.get_children():
		var labels := row.find_children("*", "Label", true, false)
		if labels.size() > 0 and labels[0].text == title:
			return row
	return null


func _button_in(node: Node, text: String) -> Button:
	for button: Button in node.find_children("*", "Button", true, false):
		# Interface glyphs move to the "glyph" meta (FOUi.adopt_glyph()).
		if button.get_meta("glyph", button.text) == text:
			return button
	return null


func test_techs_missing_prerequisites_offer_them_too():
	screen._filter.current_tab = ResearchScreen.FILTERS.find("open")
	var labels: Array = (
		screen
		. find_children("*", "Button", true, false)
		. map(func(b): return b.text)
		. filter(func(t): return t == tr("RESEARCH_ADD_WITH_PREREQS"))
	)
	assert_eq(labels.size(), 1, "SHP_WEAPON_1_2 still needs its prerequisites")


func test_tree_view():
	screen.show_tree(true)
	await wait_process_frames(1)
	assert_true(screen._tree_view.visible)
	assert_false(screen._list_view.visible)
	assert_eq(screen._tree.techs.size(), fake.techs.size())
	assert_eq(screen._tree.queue_positions.get("GRO_PLANET_ECOL", -1), 1)
	screen._tree.tech_selected.emit("SHP_WEAPON_1_2")
	assert_eq(screen._detail_title.text, tr("SHP_WEAPON_1_2"))
	assert_eq(screen._detail_add.text, tr("RESEARCH_ADD_WITH_PREREQS"))
	screen._detail_add.pressed.emit()
	assert_eq(fake.calls.back(), ["enqueue", "SHP_WEAPON_1_2"])
	screen._tree.tech_activated.emit("PRO_ROBOTIC_PROD")
	assert_eq(fake.calls.back(), ["enqueue", "PRO_ROBOTIC_PROD"])
	screen._search.text = "zortrium"
	screen._search.text_changed.emit("zortrium")
	assert_eq(screen._tree.selected, "SHP_ZORTRIUM_PLATE", "Search selects the match")
	screen.show_tree(false)
	assert_true(screen._list_view.visible)


func test_catalogue_is_a_grid_of_cards():
	screen.size = Vector2(1280, 800)
	await wait_process_frames(2)
	assert_gt(screen._catalog.columns, 1, "cards side by side when there is room")
	var card: Control = screen._catalog.get_child(0)
	assert_true(card.size.x >= TechCard.min_width() * 0.9, "cards keep their width")
	var unlocks := [{"name": "BLD_A", "icon": ""}]
	for i in TechCard.MAX_CHIPS + 2:
		unlocks.push_back(
			{"name": "SH_X", "icon": "icons/ship_hulls/agregate_asteroid_hull_small.png"}
		)
	var chips := TechCard.unlock_chips(unlocks)
	assert_eq(chips.get_child_count(), TechCard.MAX_CHIPS, "chips without art are left out")
	assert_eq((chips.get_child(chips.get_child_count() - 1) as Label).text, "+3")
	chips.free()


func test_queue_timeline_marks_the_turn_each_tech_is_done():
	var turn := screen._current_turn()
	var marks := []
	for card in screen._queue_list.get_children():
		var rail: Control = card.get_child(0).get_child(0)
		marks.push_back(rail.get_meta("done_turn"))
	assert_eq(marks, [turn + 2, turn + 5])


func test_cards_do_not_widen_the_screen():
	screen.size = Vector2(1280, 800)
	await wait_process_frames(3)
	var width := screen._list_view.size.x
	screen._fit_cards()
	await wait_process_frames(3)
	assert_almost_eq(screen._list_view.size.x, width, 1.0, "no growth from the cards' widths")
	assert_lte(screen.get_combined_minimum_size().x, 1280.0)


func test_tree_view_fits_the_window():
	screen.size = Vector2(1280, 800)
	screen.show_tree(true)
	await wait_process_frames(2)
	assert_lte(screen.get_combined_minimum_size().x, 1280.0)
	# The one-line hint wraps rather than widening its column (it took 760 px).
	assert_lt(screen._detail_title.get_combined_minimum_size().x, 200.0, "the tree's hint wraps")


func test_everything_researched_says_so():
	fake.queue.clear()
	for tech: Dictionary in fake.techs:
		tech["status"] = "complete"
	screen._filter.current_tab = ResearchScreen.FILTERS.find("researchable")
	screen.refresh()
	await wait_process_frames(1)
	var texts := func(under: Node) -> Array:
		return under.find_children("*", "Label", true, false).map(func(l): return l.text)
	assert_has(texts.call(screen._queue_list), tr("RESEARCH_ALL_DONE"))
	assert_has(texts.call(screen._catalog), tr("RESEARCH_ALL_DONE"))
	assert_eq(screen._points.tooltip_text, "", "nothing is wasted")
