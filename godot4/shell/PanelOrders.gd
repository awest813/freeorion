class_name PanelOrders
extends RefCounted
## What the side panels ask for, turned into orders for GameShell: fleet
## renames, stances, splits and merges, scrapping, gifts to empires at
## peace, renaming systems and planets; then the panels are refreshed.

var _shell: GameShell


func _init(shell: GameShell) -> void:
	_shell = shell


func on_fleet_rename(fleet_id: int, new_name: String) -> void:
	if FOOrders.rename(fleet_id, new_name):
		_shell.refresh_fleet_views(fleet_id)
	else:
		refused("ORDER_REFUSED_RENAME")


func on_fleet_aggression(fleet_id: int, aggression: String) -> void:
	if not FOOrders.set_fleet_aggression(fleet_id, aggression):
		refused("ORDER_REFUSED_STANCE")
	_shell.refresh_fleet_views(fleet_id)


func on_fleet_split(ship_ids: PackedInt32Array) -> void:
	var new_fleet := FOOrders.split_ships(ship_ids, new_fleet_stance())
	_shell.refresh_fleet_views(new_fleet if new_fleet >= 0 else _shell.fleet_panel.fleet_id)
	if new_fleet < 0:
		refused("ORDER_REFUSED_SPLIT")


## Say in the fleet panel why an order wasn't given (\a key: stringtable).
func refused(key: String) -> void:
	_shell.fleet_panel.show_notice(_shell.tr(key))


# Several new fleets at once (split damaged, per ship, per design, ...);
# the fleet they left stays selected.
func on_fleet_split_groups(groups: Array) -> void:
	var source := _shell.fleet_panel.fleet_id
	for ship_ids: PackedInt32Array in groups:
		if not ship_ids.is_empty():
			FOOrders.split_ships(ship_ids, new_fleet_stance())
	_shell.refresh_fleet_views(source)


# Every other own fleet at the fleet's system joins it.
func on_fleet_merge_all(fleet_id: int) -> void:
	var fleet: FOFleet = FOUniverse.get_fleet(fleet_id)
	var system: FOSystem = FOUniverse.get_system(fleet.get_system_id()) if fleet else null
	if system == null:
		return
	for other_id in system.get_fleet_ids():
		var other: FOFleet = FOUniverse.get_fleet(other_id)
		if other and other_id != fleet_id and other.get_owner_id() == fleet.get_owner_id():
			FOOrders.merge_ships(fleet_id, other.get_ship_ids())
	_shell.refresh_fleet_views(fleet_id)


## The stance new fleets get: as last set, in the fleet menu or Options.
func new_fleet_stance() -> String:
	var options := Engine.get_singleton("FOOptions") if _shell.follow_game else null
	if options and options.exists(GameShell.OPTION_NEW_FLEET_STANCE):
		_shell.fleet_panel.new_fleet_stance = str(
			options.get_value(GameShell.OPTION_NEW_FLEET_STANCE)
		)
	return _shell.fleet_panel.new_fleet_stance


func on_new_fleet_stance(stance: String) -> void:
	var options := Engine.get_singleton("FOOptions") if _shell.follow_game else null
	if options:
		options.add_option(
			GameShell.OPTION_NEW_FLEET_STANCE, "OPTIONS_DB_FLEET_WND_AGGRESSION", "auto"
		)
		options.set_value(GameShell.OPTION_NEW_FLEET_STANCE, stance)
		options.commit()


func on_fleet_merge(dest_fleet_id: int, ship_ids: PackedInt32Array) -> void:
	if FOOrders.merge_ships(dest_fleet_id, ship_ids):
		_shell.refresh_fleet_views(dest_fleet_id)
	else:
		refused("ORDER_REFUSED_MERGE")


func on_fleet_scrap(ship_ids: PackedInt32Array) -> void:
	var all_done := true
	for ship_id in ship_ids:
		all_done = FOPlanetActions.scrap(ship_id) and all_done
	_shell.refresh_fleet_views(_shell.fleet_panel.fleet_id)
	if not all_done:
		refused("ORDER_REFUSED_SCRAP")
	if _shell.ship_panel.visible:
		_shell.ship_panel.refresh()


# Systems with names, by name, for the system panel's picker.
func known_systems() -> Array:
	var systems := []
	if not _shell.follow_game:
		return systems
	for system_id in FOUniverse.get_system_ids():
		var system: FOSystem = FOUniverse.get_system(system_id)
		if system and not system.get_name().is_empty():
			systems.push_back([system_id, system.get_name()])
	systems.sort_custom(func(a, b): return a[1].naturalnocasecmp_to(b[1]) < 0)
	return systems


# Rename an own system or planet; the map shows the new name.
func on_rename(object_id: int, new_name: String) -> void:
	if _shell.follow_game and FOOrders.rename(object_id, new_name):
		_shell.map_view.refresh()
		_shell.system_panel.refresh()
		if _shell.planet_panel.visible:
			_shell.planet_panel.refresh()


# Give an own planet or fleet to an empire at peace (-1: cancel the gift).
func on_give(object_id: int, empire_id: int) -> void:
	if _shell.follow_game and FOOrders.give_to_empire(object_id, empire_id):
		_shell.system_panel.refresh()
		if _shell.fleet_panel.visible:
			_shell.fleet_panel.refresh()
		if _shell.planet_panel.visible:
			_shell.planet_panel.refresh()


## Of the player's \a planets (FOObjects rows) the capital, or the most
## populous where it was lost; {} without any.
static func home_of(planets: Array) -> Dictionary:
	var home := {}
	for planet: Dictionary in planets:
		if planet.get("capital", false):
			return planet
		if home.is_empty() or planet.get("population", 0.0) > home.get("population", 0.0):
			home = planet
	return home


## After a turn: re-read the fleet and ship shown, or close what is gone
## (ships that settled, landed or were destroyed).
func refresh_fleet_and_ship() -> void:
	if _shell.fleet_panel.visible:
		_shell.fleet_panel.refresh()
		if not _shell.fleet_panel.visible:
			_shell._on_fleet_selected(-1)
	if _shell.ship_panel.visible:
		if _ship_gone(_shell.ship_panel.ship_id):
			_shell.ship_panel.show_data({})
		else:
			_shell.ship_panel.refresh()


# Whether no fleet has \a ship_id any more.
func _ship_gone(ship_id: int) -> bool:
	var ship: FOShip = FOUniverse.get_ship(ship_id) if _shell.follow_game else null
	var fleet: FOFleet = FOUniverse.get_fleet(ship.get_fleet_id()) if ship else null
	return _shell.follow_game and (fleet == null or not fleet.get_ship_ids().has(ship_id))


## Planets' buttons give orders with the ships ticked in the fleet panel, and
## say what those would do.
func connect_planet_actions() -> void:
	_shell.system_panel.planet_action_requested.connect(on_planet_action)
	_shell.system_panel.ships_provider = _shell.fleet_panel.selected_ship_ids
	_shell.fleet_panel.selection_changed.connect(_shell.system_panel.refresh)


## Colonise, invade, annex or bombard (each toggles the order), then show
## the result, or why not.
func on_planet_action(planet_id: int, action: String) -> void:
	if not _shell.follow_game:
		return
	var done := false
	match action:
		"colonize":
			done = FOPlanetActions.colonize(planet_id, _shell.fleet_panel.selected_ship_ids())
		"invade":
			done = FOPlanetActions.invade(planet_id, _shell.fleet_panel.selected_ship_ids())
		"annex":
			done = FOPlanetActions.annex(planet_id)
		"bombard":
			done = FOPlanetActions.bombard(planet_id)
	_shell.system_panel.refresh()
	if action == "annex":
		# An annexation's cost comes out of next turn's influence.
		_shell.top_bar.refresh_resources()
	if not done:
		_shell.system_panel.show_notice(_shell.tr(FOPlanetActions.last_refusal()))
	if _shell.fleet_panel.visible:
		_shell.fleet_panel.refresh()


## Forget the sensor ghosts \a object_ids (fleets, ships, buildings) and
## show what is left.
func on_forget(object_ids: Variant) -> void:
	if not _shell.follow_game:
		return
	var forgot := false
	for object_id: int in object_ids:
		forgot = FOOrders.forget(object_id) or forgot
	if not forgot:
		return
	_shell.map_view.refresh()
	_shell.system_panel.refresh()
	if _shell.fleet_panel.visible:
		_shell.fleet_panel.refresh()
	if _shell.planet_panel.visible:
		_shell.planet_panel.refresh()
