extends GutTest
## StealthLine: who can't detect the player's planets and ships.

const ME := {"id": 1, "name": "Me", "own": true, "detection": 90.0}


func _rival(id: int, title: String, detection: float, extra := {}) -> Dictionary:
	return {"id": id, "name": title, "detection": detection, "status": "war"}.merged(extra, true)


func test_names_only_those_too_weak():
	var empires := [ME, _rival(2, "Weak", 10.0), _rival(3, "Strong", 50.0)]
	assert_eq(StealthLine.describe(30.0, empires), tr("STEALTH_HIDDEN_FROM").replace("%1%", "Weak"))
	assert_eq(StealthLine.describe(70.0, empires), tr("STEALTH_HIDDEN_FROM_ALL"))
	assert_eq(StealthLine.describe(10.0, empires), "", "Equal strength detects")
	assert_eq(StealthLine.describe(5.0, [ME]), "", "Nobody to hide from")


func test_allies_share_sight():
	var statuses := {"statuses": {3: "allied"}}
	var empires := [ME, _rival(2, "Weak", 10.0, statuses), _rival(3, "Strong", 50.0)]
	assert_eq(StealthLine.describe(30.0, empires), "", "Sees through its ally")
	empires = [ME, _rival(2, "Friend", 10.0, {"status": "allied"})]
	assert_eq(StealthLine.describe(30.0, empires), "", "The player's ally sees it anyway")
	empires = [ME, _rival(2, "Gone", 10.0, {"eliminated": true})]
	assert_eq(StealthLine.describe(30.0, empires), "", "Eliminated")


func test_only_on_own_objects():
	var line := StealthLine.new()
	add_child_autofree(line)
	line.empires_provider = func(): return [ME, _rival(2, "Weak", 10.0)]
	var data := {"own": true, "meters": [{"meter": "METER_STEALTH", "now": 25.0}]}
	line.show_data(data)
	assert_true(line.visible)
	line.show_data(data.merged({"own": false}, true))
	assert_false(line.visible)
