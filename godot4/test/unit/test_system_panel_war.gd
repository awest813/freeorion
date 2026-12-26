extends GutTest
## SystemPanel on plain data: landing troops, and planets under attack.

var panel: SystemPanel


func before_each():
	panel = SystemPanel.new()
	add_child_autofree(panel)


func _texts(node: Node) -> Array:
	var texts := []
	for label in node.find_children("*", "Label", true, false):
		texts.push_back(label.text)
	return texts


func test_an_invasion_that_cannot_win_says_so():
	var entry := {"state": "available", "ships": 1, "troops": 6.0, "defenders": 6.02}
	assert_eq(
		SystemPanel.action_text("invade", entry),
		tr("PL_INVADE").replace("%1%", "6.0").replace("%2%", "6.1"),
		"Defenders are rounded up"
	)
	assert_true(SystemPanel.too_few_troops(entry))
	assert_string_contains(SystemPanel.invade_tooltip(entry), tr("PLANET_INVADE_TOO_FEW"))
	assert_does_not_have(SystemPanel.invade_tooltip(entry).split("\n"), _rebels_text("6.1"))
	entry["rebels"] = 6.02
	assert_has(SystemPanel.invade_tooltip(entry).split("\n"), _rebels_text("6.1"))
	entry.erase("rebels")
	entry["defenders"] = 6.0
	assert_true(SystemPanel.too_few_troops(entry), "A draw doesn't take it")
	entry["troops"] = 12.0
	entry["ships"] = 2
	assert_false(SystemPanel.too_few_troops(entry))
	assert_eq(
		SystemPanel.invade_tooltip(entry),
		tr("PLANET_INVADE_DETAIL").replace("%1%", "2").replace("%2%", "12.0").replace("%3%", "6.0")
	)


func test_shields_keep_troops_off():
	var entry := {"state": "shielded", "ships": 2, "troops": 12.0, "defenders": 6.0}
	assert_eq(
		SystemPanel.action_text("invade", entry),
		tr("PL_INVADE").replace("%1%", "12.0").replace("%2%", "6.0")
	)
	assert_eq(SystemPanel.invade_tooltip(entry), tr("PLANET_REFUSED_SHIELDED"))
	var row: Control = autofree(panel._planet_actions({"id": 1, "actions": {"invade": entry}}))
	assert_true((row.get_child(0) as Button).disabled, "Shown with the reason, but not offered")


func test_defences_shot_down_still_show():
	var row: Control = autofree(
		(
			panel
			. _planet_row(
				{
					"id": 1,
					"name": "Besieged",
					"own": true,
					"meters":
					{
						"defense": 0.0,
						"max_defense": 30.0,
						"troops": 3.0,
						"max_troops": 3.0,
						"shield": 0.0
					},
				}
			)
		)
	)
	var texts := _texts(row)
	assert_has(texts, "0.0", "Its defence is down, not absent")
	assert_has(texts, "3.0")
	assert_eq(texts.count("0.0"), 1, "It has no shields to lose")


func test_fleets_no_longer_detected_say_when_they_were():
	var fleets := [
		{"id": 1, "name": "Dominion", "ships": 4, "own": false, "ghost": false, "last_seen": 125},
		{"id": 2, "name": "Horde", "ships": 6, "own": false, "ghost": true, "last_seen": 103},
	]
	panel.show_data({"id": 5, "name": "Sol", "fleets": fleets, "fleets_total": 1})
	var texts := panel._fleet_list.get_children().map(func(b): return b.text)
	var seen := tr("SYSTEM_PANEL_FLEET_LAST_SEEN").replace("%1%", "103")
	assert_false("125" in texts[0], "Seen this turn")
	assert_true(texts[1].ends_with(" " + seen))
	assert_eq(
		panel._fleets.text,
		tr("SYSTEM_PANEL_FLEETS_UNSEEN").replace("%1%", "1").replace("%2%", "0").replace("%3%", "1")
	)


func test_a_hidden_attacker_is_listed_as_here():
	var fleet := {"id": 1, "name": "Dominion", "ships": 1, "own": false, "hidden": true}
	panel.show_data({"id": 5, "name": "Sol", "fleets": [fleet], "fleets_total": 1})
	var button: Button = panel._fleet_list.get_child(0)
	assert_true(button.text.ends_with(" " + tr("SYSTEM_PANEL_FLEET_HIDDEN")))
	assert_string_contains(button.tooltip_text, tr("SYSTEM_PANEL_FLEET_HIDDEN_DESC"))
	assert_eq(panel._fleet_list.get_child_count(), 1, "Nothing to dismiss")


func test_home_is_the_largest_planet_once_the_capital_is_lost():
	var planets := [
		{"id": 1, "population": 3.0},
		{"id": 2, "population": 11.0},
		{"id": 3, "population": 5.0, "capital": true},
	]
	assert_eq(PanelOrders.home_of(planets)["id"], 3)
	assert_eq(PanelOrders.home_of(planets.slice(0, 2))["id"], 2)
	assert_eq(PanelOrders.home_of([]), {})


func test_hidden_planet_says_why_it_cannot_be_attacked():
	var entry := {"state": "hidden", "ships": 2, "troops": 9.0, "defenders": 3.0}
	assert_false(SystemPanel.action_text("bombard", entry).is_empty(), "Shown, not left out")
	assert_eq(SystemPanel.bombard_tooltip(entry), tr("PLANET_REFUSED_HIDDEN"))
	assert_eq(SystemPanel.invade_tooltip(entry), tr("PLANET_REFUSED_HIDDEN"))
	entry["state"] = "available"
	assert_string_contains(SystemPanel.bombard_tooltip(entry), "2")


func _rebels_text(rebels: String) -> String:
	return tr("PLANET_INVADE_REBELS").replace("%1%", rebels)
