class_name StealthLine
extends Label
## Which other empires can't detect an object of the player's, by its
## stealth; hidden when they all can.

## Returns the empires, as FODiplomacy.get_empires(); tests replace it.
var empires_provider := func() -> Array: return FODiplomacy.get_empires()


func _init() -> void:
	theme_type_variation = "SmallLabel"
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false


## Show the line for \a data, of get_planet_detail() or get_ship_detail().
func show_data(data: Dictionary) -> void:
	text = ""
	if data.get("own", false):
		for meter: Dictionary in data.get("meters", []):
			if meter.get("meter", "") == "METER_STEALTH":
				text = describe(meter.get("now", 0.0), empires_provider.call())
	visible = not text.is_empty()
	tooltip_text = tr("STEALTH_HIDDEN_TIP") if visible else ""


## "Hidden from ..." for an object of the player's with \a stealth, or "".
static func describe(stealth: float, empires: Array) -> String:
	var others := rivals(empires)
	var blind := others.filter(func(e): return stealth > maxf(0.0, sight(e, empires)))
	if blind.is_empty():
		return ""
	if blind.size() == others.size():
		return TranslationServer.translate("STEALTH_HIDDEN_FROM_ALL")
	var names := ", ".join(blind.map(func(e): return e.get("name", "")))
	return String(TranslationServer.translate("STEALTH_HIDDEN_FROM")).replace("%1%", names)


## The empires still playing that aren't the player's or its allies (which
## share their sight, and so see all it has).
static func rivals(empires: Array) -> Array:
	return empires.filter(
		func(e):
			return not (
				e.get("own", false) or e.get("eliminated", false) or e.get("status", "") == "allied"
			)
	)


## The best detection strength \a empire sees with: its own or an ally's.
static func sight(empire: Dictionary, empires: Array) -> float:
	var best: float = empire.get("detection", 0.0)
	var statuses: Dictionary = empire.get("statuses", {})
	for other: Dictionary in empires:
		if statuses.get(other.get("id", -1), "") == "allied" and not other.get("eliminated", false):
			best = maxf(best, other.get("detection", 0.0))
	return best
