#ifndef _FOPedia_h_
#define _FOPedia_h_

#include <atomic>
#include <string>

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

class Species;

/** What \a species is good and bad at, as text with link markup (its
  * gameplay description, without the portrait). */
std::string SpeciesTraits(const Species& species);

/** Static Pedia API for GDScript.
  *
  * Kinds follow FreeOrion's link tags: tech, buildingtype, species, special,
  * shippart, shiphull, fieldtype, policy, encyclopedia, metertype, empire
  * (by ID), shipdesign (by ID), planet, system, fleet, ship, building (by
  * ID); encyclopedia ENC_GALAXY_SETUP and ENC_GAME_RULES describe this game.
  * Articles may also carry requirements (where it can be built, in words)
  * and links grouped as unlocked_by, leads_to, exclusions, liked_by,
  * disliked_by, hull, parts, policies, planets.
  *
  * get_article(kind, name) -> {kind, name, title (stringtable key),
  *   icon, text (expanded description with link markup, for FORichText),
  *   facts: [[label key, value]], links: [{kind, name, group}]} or {} when
  *   unknown. group is "prerequisites" or "unlocks".
  * get_index() -> [{kind, name, category}] of everything with an article.
  * resolve_values(text) -> text with each <value NAME>...</value> holding
  *   the named value's evaluation, as GG's ValueRefLinkText (unknown names
  *   keep their content).
  * Main thread only. */
class FOPedia : public godot::Object {
    GDCLASS(FOPedia, Object)
public:
    static godot::Dictionary get_article(const godot::String& kind, const godot::String& name);
    static godot::Array get_index();
    static bool has_article(const godot::String& kind, const godot::String& name);
    static godot::String resolve_values(const godot::String& text);
    /** Articles whose text contains \a text (3 letters or more): [{kind,
      * name, category}]. */
    static godot::Array search(const godot::String& text);
    /** Whether the content has been parsed (set by FreeOrionNode); named
      * values are only evaluated once it has. */
    static std::atomic<bool>& ContentReady();

protected:
    static void _bind_methods();
};

#endif
