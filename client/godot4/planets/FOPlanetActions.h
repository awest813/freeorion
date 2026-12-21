#ifndef _FOPlanetActions_h_
#define _FOPlanetActions_h_

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

/** Static planet action API for GDScript: what the player can do with a
  * planet (colonise, invade, annex, change focus) and the orders for it,
  * as the GG client's SidePanel::PlanetPanel offers them.
  *
  * Colonise and invade use the ships the player selected (in the fleet
  * panel) when they can, as GG's side panel does; otherwise they pick the
  * ships themselves: the colony ship in the planet's system giving the
  * largest colony, and "just enough" troop ships. Each order call toggles:
  * it issues the order, or cancels the one issued earlier this turn. Must
  * be called on the main thread. */
class FOPlanetActions : public godot::Object {
    GDCLASS(FOPlanetActions, Object)
public:
    /** Actions for planet \a planet_id; each entry has "state": "" (not
      * offered), "available", "pending" (ordered this turn, can be
      * cancelled), for annex "unaffordable" / "restricted", or for invade
      * "shielded" (troops are there, but its shields are up).
      * - colonize: outpost, ship_id, ship_name, species, capacity,
      *   target_population
      * - invade: defenders; when offered or pending, also troops and ships
      * - annex: cost
      * - bombard: ships
      * - focus: current, options (focus names), icons
      * colonize and invade describe what colonize() and invade() would do
      * with the selected \a ship_ids. */
    static godot::Dictionary get_actions(int planet_id, const godot::PackedInt32Array& ship_ids);

    /** Order (or cancel) colonising \a planet_id, with the first of
      * \a ship_ids that can, else the best colony ship there. */
    static bool colonize(int planet_id, const godot::PackedInt32Array& ship_ids);

    /** Order (or cancel) invading \a planet_id, with those of \a ship_ids
      * that can, else enough troop ships there. */
    static bool invade(int planet_id, const godot::PackedInt32Array& ship_ids);

    /** Why the last colonize/invade/annex/bombard call refused (a
      * stringtable key; a generic one when no reason is known). */
    static godot::String last_refusal();

    /** The places \a fleet_id's colony or outpost ships could settle, nearest
      * first, at most \a count: [{planet_id, planet_name, system_id,
      * system_name, eta (turns), outpost, target_population}]. Known free
      * planets its ships can live on (colony ships: a target population above
      * 0), reachable along known starlanes with the fleet's fuel. */
    static godot::Array colony_targets(int fleet_id, int count = 3);

    /** Order (or cancel) annexing \a planet_id. */
    static bool annex(int planet_id);

    /** Order (or stop) bombarding \a planet_id with the ships in its
      * system whose weapons suit it. */
    static bool bombard(int planet_id);

    /** Change own planet \a planet_id's focus to \a focus. */
    static bool set_focus(int planet_id, const godot::String& focus);

    /** Order (or cancel) scrapping own ship or building \a object_id. */
    static bool scrap(int object_id);

    /** True if own ship or building \a object_id is ordered scrapped. */
    static bool is_scrapping(int object_id);

protected:
    static void _bind_methods();
};

#endif
