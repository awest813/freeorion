extends GutTest
## Fleets on the map: markers picked by clicking (beside the star, stacked),
## the paths of moving fleets, and a route preview.

var shell: GameShell


func before_each():
	shell = GameShell.new()
	shell.follow_game = false
	add_child_autofree(shell)
	await wait_process_frames(2)
	(
		shell
		. map_view
		. map
		. set_snapshot(
			{
				"system_ids": PackedInt32Array([1, 2]),
				"system_positions": PackedVector2Array([Vector2(0, 0), Vector2(600, 0)]),
				"system_star_types": PackedInt32Array([1, 2]),
				"lanes": PackedInt32Array([0, 1]),
				"fleet_ids": PackedInt32Array([10, 11, 12]),
				"fleet_positions":
				PackedVector2Array([Vector2(0, 0), Vector2(0, 0), Vector2(300, 0)]),
				"fleet_owner_ids": PackedInt32Array([1, 2, 1]),
				"fleet_paths":
				[
					PackedVector2Array(),
					PackedVector2Array(),
					PackedVector2Array([Vector2(300, 0), Vector2(450, 0), Vector2(600, 0)]),
				],
				"fleet_turn_ends":
				[PackedVector2Array(), PackedVector2Array(), PackedVector2Array([Vector2(450, 0)])],
			},
			PackedStringArray(["A", "B"]),
			PackedColorArray([Color.BLUE, Color.RED, Color.BLUE])
		)
	)


func _px() -> float:
	return 1.0 / shell.map_view.map.camera.zoom_level()


func _click(world: Vector2) -> void:
	var map := shell.map_view.map
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = map.camera.world_to_screen(world)
	map._unhandled_input(press)


func test_stacked_markers_are_picked_apart():
	var fleets := shell.map_view.map.fleets
	assert_eq(fleets.fleet_count(), 3)
	var first := fleets.marker_of(10, _px())
	var second := fleets.marker_of(11, _px())
	assert_ne(first, second, "fleets at one star are stacked")
	assert_eq(fleets.pick(first, _px()), 10)
	assert_eq(fleets.pick(second, _px()), 11)
	assert_eq(fleets.pick(Vector2(200, 200), _px()), -1)


func test_many_fleets_at_one_star_stack_in_columns():
	var map := shell.map_view.map
	var ids := PackedInt32Array()
	var positions := PackedVector2Array()
	for i in 10:
		ids.push_back(100 + i)
		positions.push_back(Vector2(0, 0))
	map.fleets.set_fleets(
		{"fleet_ids": ids, "fleet_positions": positions}, PackedColorArray([Color.BLUE])
	)
	var px := _px()
	var lowest := -INF
	var seen := {}
	for id in ids:
		var at := map.fleets.marker_of(id, px)
		lowest = maxf(lowest, at.y)
		assert_eq(map.fleets.pick(at, px), id, "each marker is picked apart")
		seen[at] = true
	assert_eq(seen.size(), 10)
	assert_lt(lowest, (FleetLayer.STACK_ROWS * FleetLayer.STACK_PX) * px, "no long column")


func test_clicking_a_marker_emits_not_the_system():
	var map := shell.map_view.map
	watch_signals(map)
	_click(map.fleets.marker_of(11, _px()))
	assert_signal_emitted_with_parameters(map, "fleet_clicked", [11])
	assert_signal_not_emitted(map, "system_clicked")
	_click(Vector2(0, 0) + Vector2(-6, 6) * _px())
	assert_signal_emitted_with_parameters(map, "system_clicked", [1])


func test_moving_fleets_have_paths():
	var fleets := shell.map_view.map.fleets
	assert_eq(fleets.path_of(12).size(), 3)
	assert_true(fleets.path_of(10).is_empty())


func test_route_preview():
	var fleets := shell.map_view.map.fleets
	fleets.set_preview(
		PackedVector2Array([Vector2(0, 0), Vector2(600, 0)]), PackedVector2Array(), "3 turns"
	)
	assert_eq(fleets.preview_label(), "3 turns")
	fleets.set_preview(PackedVector2Array(), PackedVector2Array(), "x")
	assert_eq(fleets.preview_label(), "", "no label without a path")
	assert_false(fleets.is_preview_warning())
	fleets.set_preview(
		PackedVector2Array([Vector2(0, 0), Vector2(600, 0)]),
		PackedVector2Array(),
		tr("MOVE_PROBLEM_NO_ROUTE_SHORT"),
		PackedInt32Array(),
		PackedInt32Array(),
		true
	)
	assert_true(fleets.is_preview_warning(), "drawn in the warning colour")
	assert_eq(fleets.preview_label(), tr("MOVE_PROBLEM_NO_ROUTE_SHORT"))


func test_selected_and_box_marked_fleets():
	var fleets := shell.map_view.map.fleets
	fleets.selected_fleet = 12
	shell.map_view.map.set_marked_fleets(PackedInt32Array([10]))
	assert_true(fleets._marked.has(10))
	assert_eq(
		shell.map_view.map.fleets_in_rect(Rect2(-10, -10, 400, 20), 1), PackedInt32Array([10, 12])
	)


func test_places_to_settle_are_marked():
	var fleets := shell.map_view.map.fleets
	fleets.set_settle_marks([{"position": Vector2(10, 10), "text": "population 8.0 · 3 turns"}])
	assert_eq(fleets.settle_marks().size(), 1)
	await wait_process_frames(1)  # draws without errors
	fleets.set_settle_marks([])
	assert_eq(fleets.settle_marks(), [])


func test_targets_off_screen_get_a_pointer_at_the_edge():
	var area := Rect2(0, 100, 800, 600)
	assert_eq(EdgePointers.edge_point(area, Vector2(400, 300)), Vector2(400, 300), "on screen")
	assert_eq(EdgePointers.edge_point(area, Vector2(1200, 400)), Vector2(800, 400), "off right")
	assert_eq(EdgePointers.edge_point(area, Vector2(400, -500)), Vector2(400, 100), "off top")
	var map := shell.map_view.map
	map.fleets.set_settle_marks([{"position": Vector2(100000, 0), "text": "outpost · 9 turns"}])
	map.edge_pointers.free_area = func(): return Rect2(0, 0, 1000, 700)
	map._label_layer.queue_redraw()
	await wait_process_frames(2)
	var tip := EdgePointers.edge_point(
		Rect2(0, 0, 1000, 700).grow(-EdgePointers.MARGIN_PX),
		map.camera.world_to_screen(Vector2(100000, 0))
	)
	assert_eq(map.edge_pointers.hit(tip), Vector2(100000, 0), "the pointer leads there")
	assert_true(map.edge_pointers.follow(map, tip))
	map.fleets.set_settle_marks([])


func test_route_dashes_flow_along_the_route():
	var drawn := []
	var layer := Node2D.new()
	add_child_autofree(layer)
	layer.draw.connect(
		func():
			shell.map_view.map.details.draw_flow(
				layer,
				PackedVector2Array([Vector2.ZERO, Vector2(40, 0)]),
				Color.WHITE,
				1.0,
				5.0,
				0.5
			)
			drawn.push_back(true)
	)
	layer.queue_redraw()
	await wait_process_frames(2)
	assert_eq(drawn.size(), 1, "drawn without errors")


func test_pointer_labels_do_not_cover_each_other():
	var area := Rect2(0, 0, 800, 600)
	var first := Rect2(100, 0, 160, 24)
	var placed: Array[Rect2] = [first]
	var second := EdgePointers.clear_of(Rect2(150, 0, 160, 24), placed, Vector2(0, -1), area)
	assert_false(second.intersects(first), "moved off the first")
	assert_gt(second.position.y, first.position.y, "inward from the top edge")
	var low: Array[Rect2] = [Rect2(100, 576, 160, 24)]
	var third := EdgePointers.clear_of(Rect2(150, 576, 160, 24), low, Vector2(0, 1), area)
	assert_lt(third.position.y, 576.0, "upward from the bottom edge")
