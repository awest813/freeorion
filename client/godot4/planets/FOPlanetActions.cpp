#include "FOPlanetActions.h"
#include "../ConditionText.h"
#include "../../../util/i18n.h"
#include "../../../universe/BuildingType.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

#include <algorithm>
#include <map>
#include <numeric>

#include "../../ClientApp.h"
#include "../../../Empire/Empire.h"
#include "../../../universe/Building.h"
#include "../../../universe/Conditions.h"
#include "../../../universe/Fleet.h"
#include "../../../universe/Planet.h"
#include "../../../universe/Ship.h"
#include "../../../universe/ShipDesign.h"
#include "../../../universe/Species.h"
#include "../../../universe/System.h"
#include "../../../universe/Universe.h"
#include "../../../universe/ValueRefs.h"
#include "../../../util/Logger.h"
#include "../../../util/Order.h"
#include "../../../util/OrderSet.h"

// The ship choices and checks follow UI/SidePanel.cpp.
namespace {
    godot::String ToGodot(std::string_view s)
    { return godot::String::utf8(s.data(), static_cast<int>(s.size())); }

    float Initial(const UniverseObject& object, MeterType type) {
        const auto* meter = object.GetMeter(type);
        return meter ? meter->Initial() : 0.0f;
    }

    // Own ship in the system, visible, not moving on and not ordered scrapped.
    bool IsAvailable(const Ship& ship, int system_id, int empire_id, const ScriptingContext& context) {
        const auto* fleet = context.ContextObjects().getRaw<Fleet>(ship.FleetID());
        return fleet && ship.SystemID() == system_id && ship.OwnedBy(empire_id) &&
            ship.GetVisibility(empire_id, context.ContextUniverse()) >= Visibility::VIS_PARTIAL_VISIBILITY &&
            !ship.OrderedScrapped() && fleet->FinalDestinationID() == INVALID_OBJECT_ID;
    }

    bool AvailableToColonize(const Ship& ship, int system_id, int empire_id, const ScriptingContext& context) {
        return IsAvailable(ship, system_id, empire_id, context) &&
            ship.CanColonize(context.ContextUniverse(), context.species) &&
            ship.OrderedColonizePlanet() == INVALID_OBJECT_ID;
    }

    bool AvailableToInvade(const Ship& ship, int system_id, int empire_id, const ScriptingContext& context) {
        return IsAvailable(ship, system_id, empire_id, context) &&
            ship.HasTroops(context.ContextUniverse()) &&
            ship.OrderedInvadePlanet() == INVALID_OBJECT_ID;
    }

    float ColonyCapacity(const Ship& ship, const Universe& universe) {
        const auto* design = universe.GetShipDesign(ship.DesignID());
        return design ? design->ColonyCapacity() : 0.0f;
    }

    // Colony ships colonise planets their species can live on; outpost ships
    // (no colonists) take the rest.
    bool CanColonizePlanetType(const Ship& ship, PlanetType type, const ScriptingContext& context) {
        if (type == PlanetType::INVALID_PLANET_TYPE)
            return false;
        const float capacity = ColonyCapacity(ship, context.ContextUniverse());
        if (capacity == 0.0f)
            return ship.CanColonize(context.ContextUniverse(), context.species);
        const auto* species = context.species.GetSpecies(ship.SpeciesName());
        if (!species)
            return false;
        const auto env = species->GetPlanetEnvironment(type);
        return env >= PlanetEnvironment::PE_HOSTILE && env <= PlanetEnvironment::PE_GOOD;
    }

    // Projections made this turn, by planet, species and empire: each one
    // updates the meter estimates twice, and a system panel refresh asks for
    // every ship and planet pair (as GG's colony_projections cache).
    struct ProjectionCache {
        int turn = INVALID_GAME_TURN;
        std::map<std::tuple<int, std::string, int>, float> values;
    };
    ProjectionCache projection_cache;

    float ProjectTargetPopulation(Planet& planet, const std::string& species_name, int empire_id,
                                  ScriptingContext& context);

    // Target population \a planet would have with \a species_name living on
    // it, by setting it temporarily and updating the meter estimates.
    float ProjectedTargetPopulation(Planet& planet, const std::string& species_name, int empire_id,
                                    ScriptingContext& context)
    {
        if (projection_cache.turn != context.current_turn) {
            projection_cache.turn = context.current_turn;
            projection_cache.values.clear();
        }
        const auto key = std::make_tuple(planet.ID(), species_name, empire_id);
        if (const auto it = projection_cache.values.find(key); it != projection_cache.values.end())
            return it->second;
        const float projected = ProjectTargetPopulation(planet, species_name, empire_id, context);
        projection_cache.values.emplace(key, projected);
        return projected;
    }

    float ProjectTargetPopulation(Planet& planet, const std::string& species_name, int empire_id,
                                  ScriptingContext& context)
    {
        const auto* species = context.species.GetSpecies(species_name);
        if (!species || species->GetPlanetEnvironment(planet.Type()) == PlanetEnvironment::PE_UNINHABITABLE)
            return 0.0f;
        Universe& universe = context.ContextUniverse();
        universe.InhibitUniverseObjectSignals(true);
        const std::string orig_species{planet.SpeciesName()};
        const int orig_owner = planet.Owner();
        auto* target = planet.GetMeter(MeterType::METER_TARGET_POPULATION);
        const float orig_target = target ? target->Initial() : 0.0f;
        planet.SetOwner(empire_id);
        planet.SetSpecies(species_name, context.current_turn, context.species);
        if (target)
            target->Reset();
        universe.UpdateMeterEstimates(planet.ID(), context);
        const float projected = target ? target->Current() : 0.0f;
        planet.SetOwner(orig_owner);
        planet.SetSpecies(orig_species, context.current_turn, context.species);
        if (target)
            target->Set(orig_target, orig_target);
        universe.UpdateMeterEstimates(planet.ID(), context);
        universe.InhibitUniverseObjectSignals(false);
        return projected;
    }

    struct ColonyChoice {
        const Ship* ship = nullptr;
        float target_population = 0.0f;
    };

    // The available colony ship in the planet's system giving the largest
    // colony (any outpost ship for planets no colonists can live on).
    ColonyChoice ChooseColonyShip(Planet& planet, int empire_id, ScriptingContext& context) {
        ColonyChoice best;
        const auto* system = context.ContextObjects().getRaw<System>(planet.SystemID());
        if (!system || empire_id == ALL_EMPIRES)
            return best;
        float best_target = -1.0f;
        for (const auto* ship : context.ContextObjects().findRaw<const Ship>(system->ShipIDs())) {
            if (!ship || !AvailableToColonize(*ship, system->ID(), empire_id, context) ||
                !CanColonizePlanetType(*ship, planet.Type(), context))
            { continue; }
            const float target = ColonyCapacity(*ship, context.ContextUniverse()) > 0.0f ?
                ProjectedTargetPopulation(planet, ship->SpeciesName(), empire_id, context) : 0.0f;
            if (target > best_target) {
                best_target = target;
                best = {ship, target};
            }
        }
        return best;
    }

    // Rebels fighting the owner of \a planet (0 without any).
    float Rebels(const Planet& planet) {
        return planet.Unowned() ? 0.0f : Initial(planet, MeterType::METER_REBEL_TROOPS);
    }

    // The troops a landing has to outnumber: in a ground battle everyone
    // fights everyone, so the stronger of the garrison and the rebels.
    float Defenders(const Planet& planet)
    { return std::max(Initial(planet, MeterType::METER_TROOPS), Rebels(planet)); }

    // Troop ships in the system until they outnumber the defenders.
    std::vector<const Ship*> ChooseInvasionShips(const Planet& planet, int empire_id, const ScriptingContext& context) {
        std::vector<const Ship*> ships;
        const float defenders = Defenders(planet);
        float troops = 0.0f;
        for (const auto* ship : context.ContextObjects().allRaw<Ship>()) {
            if (!ship || !AvailableToInvade(*ship, planet.SystemID(), empire_id, context))
                continue;
            troops += ship->TroopCapacity(context.ContextUniverse());
            ships.push_back(ship);
            if (troops > defenders)
                break;
        }
        return ships;
    }

    // The ships an invade order lands: those of \a ship_ids (the player's
    // selection) that can, else enough of the troop ships there.
    std::vector<const Ship*> InvasionShips(const Planet& planet, const godot::PackedInt32Array& ship_ids,
                                           int empire_id, const ScriptingContext& context)
    {
        std::vector<const Ship*> ships;
        for (int64_t i = 0; i < ship_ids.size(); ++i) {
            const auto* ship = context.ContextObjects().getRaw<Ship>(ship_ids[i]);
            if (ship && AvailableToInvade(*ship, planet.SystemID(), empire_id, context))
                ships.push_back(ship);
        }
        return ships.empty() ? ChooseInvasionShips(planet, empire_id, context) : ships;
    }

    // The ship a colonise order uses: the first of \a ship_ids (the player's
    // selection) that can, else the best there.
    ColonyChoice ColonyShipFor(Planet& planet, const godot::PackedInt32Array& ship_ids,
                               int empire_id, ScriptingContext& context)
    {
        for (int64_t i = 0; i < ship_ids.size(); ++i) {
            const auto* ship = context.ContextObjects().getRaw<Ship>(ship_ids[i]);
            if (ship && AvailableToColonize(*ship, planet.SystemID(), empire_id, context) &&
                CanColonizePlanetType(*ship, planet.Type(), context) &&
                ColonizeOrder::Check(empire_id, ship->ID(), planet.ID(), context))
            {
                return {ship, ColonyCapacity(*ship, context.ContextUniverse()) > 0.0f ?
                    ProjectedTargetPopulation(planet, ship->SpeciesName(), empire_id, context) : 0.0f};
            }
        }
        return ChooseColonyShip(planet, empire_id, context);
    }

    constexpr std::string_view TAG_BOMBARD_ALWAYS = "CTRL_ALWAYS_BOMBARD";
    constexpr std::string_view TAG_BOMBARD_PREFIX = "CTRL_BOMBARD_";

    // A ship bombards planets carrying one of its CTRL_BOMBARD_<TAG> tags,
    // or any planet with CTRL_ALWAYS_BOMBARD.
    bool BombardsPlanet(const Ship& ship, const Planet& planet, const ScriptingContext& context) {
        if (ship.HasTag(TAG_BOMBARD_ALWAYS, context))
            return true;
        const auto tags = ship.Tags(context);
        for (const auto& range : {tags.first, tags.second}) {
            for (std::string_view tag : range) {
                if (tag.substr(0, TAG_BOMBARD_PREFIX.size()) == TAG_BOMBARD_PREFIX &&
                    planet.HasTag(tag.substr(TAG_BOMBARD_PREFIX.size()), context))
                { return true; }
            }
        }
        return false;
    }

    std::vector<const Ship*> ChooseBombardShips(const Planet& planet, int empire_id, const ScriptingContext& context) {
        std::vector<const Ship*> ships;
        for (const auto* ship : context.ContextObjects().allRaw<Ship>()) {
            if (ship && IsAvailable(*ship, planet.SystemID(), empire_id, context) &&
                ship->CanBombard(context.ContextUniverse()) && BombardsPlanet(*ship, planet, context))
            { ships.push_back(ship); }
        }
        return ships;
    }

    // Own ships already set to bombard \a planet (orders persist over turns),
    // but not those that left: they only go on if they come back.
    std::vector<const Ship*> BombardingShips(const Planet& planet, int empire_id, const ScriptingContext& context) {
        std::vector<const Ship*> ships;
        for (const auto* ship : context.ContextObjects().allRaw<Ship>())
            if (ship && ship->OwnedBy(empire_id) && ship->SystemID() == planet.SystemID() &&
                ship->OrderedBombardPlanet() == planet.ID())
                ships.push_back(ship);
        return ships;
    }

    template <typename OrderType, typename Pred>
    std::vector<int> PendingOrderIDs(const OrderSet& orders, Pred pred) {
        std::vector<int> ids;
        for (const auto& [order_id, order] : orders)
            if (auto typed = std::dynamic_pointer_cast<OrderType>(order); typed && pred(*typed))
                ids.push_back(order_id);
        return ids;
    }

    double AnnexationCost(const Planet& planet, const UniverseObject* source, const ScriptingContext& context) {
        const auto* species = context.species.GetSpecies(planet.SpeciesName());
        const auto* cost = species ? species->AnnexationCost() : nullptr;
        if (!cost)
            return 0.0;
        if (cost->ConstantExpr())
            return cost->Eval();
        if (!cost->SourceInvariant() && !source)
            return 0.0;
        ScriptingContext planet_context{context, ScriptingContext::Source{}, source};
        planet_context.condition_local_candidate = &planet;
        if (!planet_context.condition_root_candidate)
            planet_context.condition_root_candidate = &planet;
        return cost->Eval(planet_context);
    }

    const UniverseObject* EmpireSource(const Empire* empire, const Planet& planet, const ObjectMap& objects) {
        const UniverseObject* source = empire ? empire->Source(objects).get() : nullptr;
        return (!source && !planet.Unowned()) ? &planet : source;
    }

    void Rescind(const std::vector<int>& order_ids, ClientApp& app) {
        for (const int id : order_ids)
            app.Orders().RescindOrder(id, app.GetContext());
    }

    godot::Dictionary ColonizeAction(Planet& planet, const godot::PackedInt32Array& ship_ids,
                                     int empire_id, ClientApp& app)
    {
        auto& context = app.GetContext();
        godot::Dictionary result;
        result["state"] = "";
        const auto pending = PendingOrderIDs<ColonizeOrder>(
            app.Orders(), [&](const ColonizeOrder& o) { return o.PlanetID() == planet.ID(); });
        if (!pending.empty()) {
            result["state"] = "pending";
            return result;
        }
        const bool visible = context.ContextUniverse().GetObjectVisibilityByEmpire(planet.ID(), empire_id) >=
            Visibility::VIS_PARTIAL_VISIBILITY;
        const bool populated = Initial(planet, MeterType::METER_POPULATION) > 0.0f;
        const bool free = planet.Unowned() || planet.OwnedBy(empire_id);
        if (!visible || populated || !free || planet.IsAboutToBeColonized())
            return result;
        const auto choice = ColonyShipFor(planet, ship_ids, empire_id, context);
        if (!choice.ship)
            return result;
        const float capacity = ColonyCapacity(*choice.ship, context.ContextUniverse());
        // Outposts only go to unowned planets.
        if (capacity == 0.0f && !planet.Unowned())
            return result;
        result["state"] = "available";
        result["outpost"] = capacity == 0.0f;
        result["ship_id"] = choice.ship->ID();
        result["ship_name"] = ToGodot(choice.ship->Name());
        result["species"] = ToGodot(choice.ship->SpeciesName());
        result["capacity"] = capacity;
        result["target_population"] = choice.target_population;
        return result;
    }

    bool AtWarWith(const Planet& planet, int empire_id, const ScriptingContext& context) {
        if (planet.OwnedBy(empire_id))
            return false;
        if (planet.Unowned())
            return Initial(planet, MeterType::METER_POPULATION) > 0.0f;
        return context.ContextDiploStatus(empire_id, planet.Owner()) == DiplomaticStatus::DIPLO_WAR;
    }

    godot::Dictionary InvadeAction(const Planet& planet, const godot::PackedInt32Array& ship_ids,
                                   int empire_id, ClientApp& app)
    {
        const auto& context = app.GetContext();
        godot::Dictionary result;
        result["state"] = "";
        result["defenders"] = Defenders(planet);
        result["rebels"] = Rebels(planet);
        const auto describe = [&](const std::vector<const Ship*>& ships) {
            float troops = 0.0f;
            for (const auto* ship : ships)
                troops += ship->TroopCapacity(context.ContextUniverse());
            result["troops"] = troops;
            result["ships"] = static_cast<int>(ships.size());
        };
        std::vector<const Ship*> landing;
        const auto pending = PendingOrderIDs<InvadeOrder>(app.Orders(), [&](const InvadeOrder& o) {
            if (o.PlanetID() != planet.ID())
                return false;
            if (const auto* ship = context.ContextObjects().getRaw<Ship>(o.ShipID()))
                landing.push_back(ship);
            return true;
        });
        if (!pending.empty()) {
            result["state"] = "pending";
            describe(landing);
            return result;
        }
        const bool visible = context.ContextUniverse().GetObjectVisibilityByEmpire(planet.ID(), empire_id) >=
            Visibility::VIS_PARTIAL_VISIBILITY;
        const bool shielded = Initial(planet, MeterType::METER_SHIELD) > 0.0f;
        if (!AtWarWith(planet, empire_id, context) || planet.IsAboutToBeInvaded())
            return result;
        const auto ships = InvasionShips(planet, ship_ids, empire_id, context);
        if (ships.empty())
            return result;
        result["state"] = !visible ? "hidden" : shielded ? "shielded" : "available";
        describe(ships);
        return result;
    }

    godot::Dictionary BombardAction(const Planet& planet, int empire_id, ClientApp& app) {
        const auto& context = app.GetContext();
        godot::Dictionary result;
        result["state"] = "";
        if (const auto bombarding = BombardingShips(planet, empire_id, context); !bombarding.empty()) {
            result["state"] = "pending";
            result["ships"] = static_cast<int>(bombarding.size());
            return result;
        }
        const bool visible = context.ContextUniverse().GetObjectVisibilityByEmpire(planet.ID(), empire_id) >=
            Visibility::VIS_PARTIAL_VISIBILITY;
        if (!AtWarWith(planet, empire_id, context))
            return result;
        const auto ships = ChooseBombardShips(planet, empire_id, context);
        if (ships.empty())
            return result;
        result["state"] = visible ? "available" : "hidden";
        result["ships"] = static_cast<int>(ships.size());
        return result;
    }

    void CollectFailed(const Condition::Condition& condition, const ScriptingContext& source_context,
                       const Planet& planet, std::vector<const Condition::Condition*>& failed)
    {
        if (const auto* all = dynamic_cast<const Condition::And*>(&condition)) {
            for (const auto* operand : all->OperandsRaw())
                if (operand)
                    CollectFailed(*operand, source_context, planet, failed);
        } else if (!condition.EvalOne(source_context, &planet)) {
            failed.push_back(&condition);
        }
    }

    // What keeps the player from annexing the planet, a line each: the usual
    // conditions (Species.cpp, DefaultAnnexationCondition) in plain words, any
    // other as the game describes it.
    godot::PackedStringArray AnnexReasons(const Planet& planet, const Condition::Condition* condition,
                                          const ScriptingContext& source_context)
    {
        godot::PackedStringArray reasons;
        if (!condition || !source_context.source)
            return reasons;
        try {
            std::vector<const Condition::Condition*> failed;
            CollectFailed(*condition, source_context, planet, failed);
            for (const auto* why : failed) {
                std::string text;
                if (dynamic_cast<const Condition::None*>(why))
                    text = UserString("ANNEX_REASON_NEVER");
                else if (dynamic_cast<const Condition::Or*>(why))
                    text = UserString("ANNEX_REASON_NOT_AT_WAR");
                else if (dynamic_cast<const Condition::ValueTest*>(why))
                    text = UserString("ANNEX_REASON_RECENT");
                else if (dynamic_cast<const Condition::VisibleToEmpire*>(why))
                    text = UserString("ANNEX_REASON_UNSEEN");
                else if (dynamic_cast<const Condition::ResourceSupplyConnectedByEmpire*>(why))
                    text = UserString("ANNEX_REASON_SUPPLY");
                else if (dynamic_cast<const Condition::MeterValue*>(why) &&
                         Initial(planet, MeterType::METER_REBEL_TROOPS) > 0.0f)
                    text = UserString("ANNEX_REASON_REBELS");
                else
                    text = boost::trim_copy(ConditionText::Readable(why->Description()));
                if (const auto line = ToGodot(text); !reasons.has(line))
                    reasons.push_back(line);
            }
        } catch (const std::exception& e) {
            ErrorLogger() << "FOPlanetActions: annex reasons: " << e.what();
        }
        return reasons;
    }

    // GG's annex button tooltip without its list of conditions (AnnexReasons
    // says which aren't met): the species' opinions of the player and of the
    // owner, if any, stability, population, the buildings' worth and the cost.
    godot::String AnnexTooltip(const Planet& planet, const Empire* empire, int empire_id, double cost,
                               const Species& species, const ScriptingContext& source_context)
    {
        try {
            const auto& sm = source_context.species;
            const auto& name = planet.SpeciesName();
            const auto owner = source_context.GetEmpire(planet.Owner());
            double buildings = 0.0;
            for (const auto* building : source_context.ContextObjects().findRaw<Building>(planet.BuildingIDs()))
                if (const auto* type = building ? GetBuildingType(building->BuildingTypeName()) : nullptr)
                    buildings += type->ProductionCost(empire_id, planet.ID(), source_context);
            // The conditions are the last paragraph; without an owner there is
            // no opinion of them.
            std::string details = UserString("ANNEX_BUTTON_TOOLTIP");
            details.erase(std::min(details.rfind("\n\n"), details.size()));
            if (!owner) {
                std::vector<std::string> lines;
                boost::split(lines, details, [](char c) { return c == '\n'; });
                std::erase_if(lines, [](const auto& line) { return line.find("%4%") != std::string::npos; });
                details = boost::join(lines, "\n");
            }
            const auto text = boost::io::str(FlexibleFormat(details)
                % UserString(name) % (empire ? empire->Name() : UserString("UNOWNED"))
                % DoubleToString(sm.SpeciesEmpireOpinion(name, empire_id, false, true), 3, false)
                % (owner ? owner->Name() : UserString("UNOWNED"))
                % DoubleToString(sm.SpeciesEmpireOpinion(name, planet.Owner(), false, true), 3, false)
                % DoubleToString(Initial(planet, MeterType::METER_HAPPINESS), 3, false)
                % DoubleToString(Initial(planet, MeterType::METER_POPULATION), 3, false)
                % DoubleToString(buildings, 3, false) % DoubleToString(cost, 3, false));
            return godot::String::utf8(text.c_str());
        } catch (const std::exception& e) {
            ErrorLogger() << "FOPlanetActions: annex tooltip: " << e.what();
        }
        return {};
    }

    godot::Dictionary AnnexAction(const Planet& planet, int empire_id, ClientApp& app) {
        const auto& context = app.GetContext();
        godot::Dictionary result;
        result["state"] = "";
        result["cost"] = 0.0;
        const auto* species = context.species.GetSpecies(planet.SpeciesName());
        const bool populated = Initial(planet, MeterType::METER_POPULATION) > 0.0f;
        if (planet.OwnedBy(empire_id) || !species || !populated || planet.IsAboutToBeInvaded())
            return result;
        const auto empire = context.GetEmpire(empire_id);
        const auto* source = EmpireSource(empire.get(), planet, context.ContextObjects());
        const ScriptingContext source_context{context, ScriptingContext::Source{}, source};
        const double cost = AnnexationCost(planet, source, source_context);
        result["cost"] = cost;
        result["tooltip"] = AnnexTooltip(planet, empire.get(), empire_id, cost, *species, source_context);
        const auto pending = PendingOrderIDs<AnnexOrder>(
            app.Orders(), [&](const AnnexOrder& o) { return o.PlanetID() == planet.ID(); });
        if (!pending.empty() || planet.IsAboutToBeAnnexed()) {
            result["state"] = "pending";
            return result;
        }
        const auto* condition = species->AnnexationCondition();
        if (!condition || !source_context.source || !condition->EvalOne(source_context, &planet)) {
            result["state"] = "restricted";
            result["reasons"] = AnnexReasons(planet, condition, source_context);
            return result;
        }
        // Other annexations and this turn's policy adoptions draw on the same IP.
        double committed = empire ? empire->ThisTurnAdoptedPoliciesCost(context) : 0.0;
        for (const auto& [order_id, order] : app.Orders())
            if (auto annex = std::dynamic_pointer_cast<AnnexOrder>(order))
                if (const auto* other = context.ContextObjects().getRaw<Planet>(annex->PlanetID()))
                    committed += AnnexationCost(*other, source, source_context);
        const double available = empire ? empire->ResourceStockpile(ResourceType::RE_INFLUENCE) : 0.0;
        result["state"] = committed + cost <= available ? "available" : "unaffordable";
        return result;
    }

    godot::Dictionary FocusAction(const Planet& planet, int empire_id, const ScriptingContext& context) {
        godot::Dictionary result;
        result["current"] = ToGodot(planet.Focus());
        godot::PackedStringArray options;
        godot::PackedStringArray icons;
        if (planet.OwnedBy(empire_id) && !planet.SpeciesName().empty()) {
            for (const auto& focus : planet.AvailableFoci(context)) {
                options.push_back(ToGodot(focus));
                icons.push_back(ToGodot(planet.FocusIcon(focus, context)));
            }
        }
        result["options"] = options;
        result["icons"] = icons;
        // The current focus may have become unavailable: then even one option is a choice.
        const bool choice = options.size() > 1 || (options.size() == 1 && options[0] != ToGodot(planet.Focus()));
        result["state"] = choice ? "available" : "";
        return result;
    }
}

void FOPlanetActions::_bind_methods() {
    using godot::ClassDB, godot::D_METHOD;
    const auto cls = get_class_static();
    ClassDB::bind_static_method(cls, D_METHOD("get_actions", "planet_id", "ship_ids"),
                                &FOPlanetActions::get_actions, DEFVAL(godot::PackedInt32Array()));
    ClassDB::bind_static_method(cls, D_METHOD("colonize", "planet_id", "ship_ids"), &FOPlanetActions::colonize,
                                DEFVAL(godot::PackedInt32Array()));
    ClassDB::bind_static_method(cls, D_METHOD("invade", "planet_id", "ship_ids"), &FOPlanetActions::invade,
                                DEFVAL(godot::PackedInt32Array()));
    ClassDB::bind_static_method(cls, D_METHOD("annex", "planet_id"), &FOPlanetActions::annex);
    ClassDB::bind_static_method(cls, D_METHOD("bombard", "planet_id"), &FOPlanetActions::bombard);
    ClassDB::bind_static_method(cls, D_METHOD("set_focus", "planet_id", "focus"), &FOPlanetActions::set_focus);
    ClassDB::bind_static_method(cls, D_METHOD("scrap", "object_id"), &FOPlanetActions::scrap);
    ClassDB::bind_static_method(cls, D_METHOD("last_refusal"), &FOPlanetActions::last_refusal);
    ClassDB::bind_static_method(cls, D_METHOD("colony_targets", "fleet_id", "count"),
                                &FOPlanetActions::colony_targets, DEFVAL(3));
    ClassDB::bind_static_method(cls, D_METHOD("is_scrapping", "object_id"), &FOPlanetActions::is_scrapping);
}

godot::Dictionary FOPlanetActions::get_actions(int planet_id, const godot::PackedInt32Array& ship_ids) {
    godot::Dictionary result;
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return result;
    try {
        auto* planet = app->GetContext().ContextObjects().getRaw<Planet>(planet_id);
        if (!planet)
            return result;
        const int empire_id = app->EmpireID();
        result["colonize"] = ColonizeAction(*planet, ship_ids, empire_id, *app);
        result["invade"] = InvadeAction(*planet, ship_ids, empire_id, *app);
        result["annex"] = AnnexAction(*planet, empire_id, *app);
        result["bombard"] = BombardAction(*planet, empire_id, *app);
        result["focus"] = FocusAction(*planet, empire_id, app->GetContext());
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::get_actions(" << planet_id << "): " << e.what();
    }
    return result;
}

namespace {
    std::string& LastRefusalKey() {
        static std::string key;
        return key;
    }

    // Note why an action was refused (a stringtable key); returns false.
    bool Refuse(std::string key) {
        LastRefusalKey() = std::move(key);
        return false;
    }
}

godot::String FOPlanetActions::last_refusal() {
    const auto& key = LastRefusalKey();
    return godot::String::utf8(key.empty() ? "SYSTEM_PANEL_ACTION_REFUSED" : key.c_str());
}

bool FOPlanetActions::colonize(int planet_id, const godot::PackedInt32Array& ship_ids) {
    LastRefusalKey().clear();
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return false;
    try {
        auto& context = app->GetContext();
        const int empire_id = app->EmpireID();
        const auto pending = PendingOrderIDs<ColonizeOrder>(
            app->Orders(), [&](const ColonizeOrder& o) { return o.PlanetID() == planet_id; });
        if (!pending.empty()) {
            Rescind(pending, *app);
            return true;
        }
        auto* planet = context.ContextObjects().getRaw<Planet>(planet_id);
        if (!planet)
            return false;
        const auto choice = ColonyShipFor(*planet, ship_ids, empire_id, context);
        if (!choice.ship)
            return Refuse("PLANET_REFUSED_NO_COLONY_SHIP");
        if (!ColonizeOrder::Check(empire_id, choice.ship->ID(), planet_id, context))
            return Refuse("PLANET_REFUSED_COLONIZE");
        app->Orders().IssueOrder<ColonizeOrder>(context, empire_id, choice.ship->ID(), planet_id);
        return true;
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::colonize(" << planet_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::invade(int planet_id, const godot::PackedInt32Array& ship_ids) {
    LastRefusalKey().clear();
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return false;
    try {
        auto& context = app->GetContext();
        const int empire_id = app->EmpireID();
        const auto pending = PendingOrderIDs<InvadeOrder>(
            app->Orders(), [&](const InvadeOrder& o) { return o.PlanetID() == planet_id; });
        if (!pending.empty()) {
            Rescind(pending, *app);
            return true;
        }
        const auto* planet = context.ContextObjects().getRaw<Planet>(planet_id);
        if (!planet)
            return false;
        const auto ships = InvasionShips(*planet, ship_ids, empire_id, context);
        if (ships.empty())
            return Refuse("PLANET_REFUSED_NO_TROOPS");
        if (Initial(*planet, MeterType::METER_SHIELD) > 0.0f)
            return Refuse("PLANET_REFUSED_SHIELDED");
        bool issued = false;
        for (const auto* ship : ships) {
            if (!InvadeOrder::Check(empire_id, ship->ID(), planet_id, context))
                continue;
            app->Orders().IssueOrder<InvadeOrder>(context, empire_id, ship->ID(), planet_id);
            issued = true;
        }
        return issued || Refuse("PLANET_REFUSED_INVADE");
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::invade(" << planet_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::annex(int planet_id) {
    LastRefusalKey().clear();
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return false;
    try {
        auto& context = app->GetContext();
        const int empire_id = app->EmpireID();
        const auto pending = PendingOrderIDs<AnnexOrder>(
            app->Orders(), [&](const AnnexOrder& o) { return o.PlanetID() == planet_id; });
        const auto empire = context.GetEmpire(empire_id);
        // The order's cost comes out of next turn's IP: re-project the
        // influence queue, as policy changes do, or the top bar went on
        // showing the stockpile growing until the turn ended.
        const auto reproject = [&] {
            if (empire)
                empire->UpdateInfluenceSpending(context, empire->PlanetAnnexationCosts(context),
                                                empire->PolicyAdoptionCosts(context));
        };
        if (!pending.empty()) {
            Rescind(pending, *app);
            reproject();
            return true;
        }
        const auto* source = empire ? empire->Source(context.ContextObjects()).get() : nullptr;
        if (!source)
            return false;
        ScriptingContext empire_context{context, ScriptingContext::Source{}, source};
        if (!AnnexOrder::Check(empire_id, planet_id, empire_context)) {
            const auto* planet = context.ContextObjects().getRaw<Planet>(planet_id);
            const double cost = planet ? planet->AnnexationCost(empire_id, empire_context) : 0.0;
            const double stockpile = empire->ResourceStockpile(ResourceType::RE_INFLUENCE) -
                empire->ThisTurnAdoptedPoliciesCost(empire_context);
            return Refuse(cost > stockpile ? "PLANET_REFUSED_ANNEX_IP" : "PLANET_REFUSED_ANNEX");
        }
        app->Orders().IssueOrder<AnnexOrder>(empire_context, empire_id, planet_id);
        reproject();
        return true;
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::annex(" << planet_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::bombard(int planet_id) {
    LastRefusalKey().clear();
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return false;
    try {
        auto& context = app->GetContext();
        const int empire_id = app->EmpireID();
        const auto* planet = context.ContextObjects().getRaw<Planet>(planet_id);
        if (!planet)
            return false;
        // Cancel: drop this turn's orders and stop ships set on it earlier.
        const auto pending = PendingOrderIDs<BombardOrder>(
            app->Orders(), [&](const BombardOrder& o) { return o.PlanetID() == planet_id; });
        const auto bombarding = BombardingShips(*planet, empire_id, context);
        if (!pending.empty() || !bombarding.empty()) {
            Rescind(pending, *app);
            for (const auto* ship : BombardingShips(*planet, empire_id, context))
                if (StopBombardOrder::Check(empire_id, ship->ID(), planet_id, context))
                    app->Orders().IssueOrder<StopBombardOrder>(context, empire_id, ship->ID(), planet_id);
            return true;
        }
        bool issued = false;
        for (const auto* ship : ChooseBombardShips(*planet, empire_id, context)) {
            if (!BombardOrder::Check(empire_id, ship->ID(), planet_id, context))
                continue;
            app->Orders().IssueOrder<BombardOrder>(context, empire_id, ship->ID(), planet_id);
            issued = true;
        }
        return issued || Refuse("PLANET_REFUSED_NO_BOMBARD_SHIPS");
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::bombard(" << planet_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::set_focus(int planet_id, const godot::String& focus) {
    auto* app = ClientApp::GetApp();
    if (!app)
        return false;
    try {
        auto& context = app->GetContext();
        std::string focus_name = focus.utf8().get_data();
        const auto* planet = context.ContextObjects().getRaw<Planet>(planet_id);
        if (!planet || planet->Focus() == focus_name ||
            !ChangeFocusOrder::Check(app->EmpireID(), planet_id, focus_name, context))
        { return false; }
        app->Orders().IssueOrder<ChangeFocusOrder>(context, app->EmpireID(), planet_id, std::move(focus_name));
        // Show the new focus's effect on the projected meters at once, and on
        // the empire's PP, RP and IP and the queues spending them (as
        // MapWnd's ResourceCenterChangedSignal handler does): without it the
        // top bar and research ETAs kept the old focus's research until the
        // turn ended.
        context.ContextUniverse().UpdateMeterEstimates(context);
        if (auto empire = context.GetEmpire(app->EmpireID()))
            empire->UpdateResourcePools(context, empire->TechCostsTimes(context),
                                        empire->PlanetAnnexationCosts(context),
                                        empire->PolicyAdoptionCosts(context),
                                        empire->ProductionCostsTimes(context));
        return true;
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::set_focus(" << planet_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::scrap(int object_id) {
    auto* app = ClientApp::GetApp();
    if (!app || app->EmpireID() == ALL_EMPIRES)
        return false;
    try {
        auto& context = app->GetContext();
        const auto pending = PendingOrderIDs<ScrapOrder>(
            app->Orders(), [&](const ScrapOrder& o) { return o.ObjectID() == object_id; });
        if (!pending.empty()) {
            Rescind(pending, *app);
            return true;
        }
        if (!ScrapOrder::Check(app->EmpireID(), object_id, context))
            return false;
        app->Orders().IssueOrder<ScrapOrder>(context, app->EmpireID(), object_id);
        return true;
    } catch (const std::exception& e) {
        ErrorLogger() << "FOPlanetActions::scrap(" << object_id << "): " << e.what();
    }
    return false;
}

bool FOPlanetActions::is_scrapping(int object_id) {
    const auto* app = ClientApp::GetApp();
    if (!app)
        return false;
    for (const auto& [order_id, order] : app->Orders())
        if (auto scrap = std::dynamic_pointer_cast<ScrapOrder>(order); scrap && scrap->ObjectID() == object_id)
            return true;
    return false;
}

godot::Array FOPlanetActions::colony_targets(int fleet_id, int count) {
    godot::Array result;
    auto* app = ClientApp::GetApp();
    if (!app || count <= 0)
        return result;
    auto& context = app->GetContext();
    const int empire_id = app->EmpireID();
    const auto& objects = context.ContextObjects();
    const auto* fleet = objects.getRaw<Fleet>(fleet_id);
    if (!fleet || !fleet->OwnedBy(empire_id))
        return result;
    // The fleet's best settler: a colony ship (colonists) before an outpost ship.
    const Ship* settler = nullptr;
    for (const auto* ship : objects.findRaw<const Ship>(fleet->ShipIDs())) {
        if (!ship || !ship->CanColonize(context.ContextUniverse(), context.species))
            continue;
        if (!settler || (ColonyCapacity(*ship, context.ContextUniverse()) > 0.0f &&
                         ColonyCapacity(*settler, context.ContextUniverse()) == 0.0f))
            settler = ship;
    }
    if (!settler)
        return result;
    const bool outpost = ColonyCapacity(*settler, context.ContextUniverse()) == 0.0f;
    int start = fleet->SystemID();
    if (start == INVALID_OBJECT_ID)
        start = fleet->NextSystemID();
    const auto& pathfinder = context.ContextUniverse().GetPathfinder();

    struct Candidate { Planet* planet; int eta; };
    std::vector<Candidate> candidates;
    std::map<int, int> eta_by_system;  // -1: unreachable
    for (auto* planet : context.ContextObjects().allRaw<Planet>()) {
        // As last seen: planets out of detection range now still count (their
        // type is known once seen); the order is checked again on arrival.
        if (!planet || !planet->Unowned() || planet->IsAboutToBeColonized() ||
            Initial(*planet, MeterType::METER_POPULATION) > 0.0f ||
            !CanColonizePlanetType(*settler, planet->Type(), context))
        { continue; }
        // In detection range (its system is seen in detail) yet only outlined:
        // too stealthy for the empire's detection, as some asteroid fields are.
        // Settling needs it scanned, and would be refused on arrival. Planets
        // out of range now still count: they are scanned once a ship is there.
        if (context.ContextUniverse().GetObjectVisibilityByEmpire(planet->ID(), empire_id) <
            Visibility::VIS_PARTIAL_VISIBILITY)
        {
            const auto* system = objects.getRaw<System>(planet->SystemID());
            if (system && system->GetVisibility(empire_id, context.ContextUniverse()) >=
                Visibility::VIS_PARTIAL_VISIBILITY)
            { continue; }
        }
        const int system_id = planet->SystemID();
        auto it = eta_by_system.find(system_id);
        if (it == eta_by_system.end()) {
            int eta = 0;
            if (system_id != start) {
                const auto path = pathfinder.ShortestPath(start, system_id, empire_id).first;
                const auto turns = path.empty() ? Fleet::ETA_NEVER :
                    fleet->ETA(fleet->MovePath(path, false, context)).first;
                eta = (turns == Fleet::ETA_NEVER || turns == Fleet::ETA_UNKNOWN ||
                       turns == Fleet::ETA_OUT_OF_RANGE) ? -1 : static_cast<int>(turns);
            }
            it = eta_by_system.emplace(system_id, eta).first;
        }
        if (it->second >= 0)
            candidates.push_back({planet, it->second});
    }
    std::stable_sort(candidates.begin(), candidates.end(),
                     [](const auto& a, const auto& b) { return a.eta < b.eta; });
    // Other own settler fleets on their way somewhere claim a planet there
    // each, so several ships aren't all pointed at the same one.
    std::map<int, int> claimed;
    for (const auto* other : objects.allRaw<Fleet>()) {
        if (!other || other->ID() == fleet_id || !other->OwnedBy(empire_id))
            continue;
        const int dest = other->FinalDestinationID();
        if (dest == INVALID_OBJECT_ID || dest == other->SystemID())
            continue;
        for (const auto* ship : objects.findRaw<const Ship>(other->ShipIDs())) {
            if (ship && ship->CanColonize(context.ContextUniverse(), context.species)) {
                ++claimed[dest];
                break;
            }
        }
    }
    std::erase_if(candidates, [&claimed](const Candidate& c) {
        auto it = claimed.find(c.planet->SystemID());
        if (it == claimed.end() || it->second == 0)
            return false;
        --it->second;
        return true;
    });
    // Projections are costly: only for the nearest few.
    int projected = 0;
    for (const auto& [planet, eta] : candidates) {
        if (static_cast<int>(result.size()) >= count || projected >= count * 6)
            break;
        float target = 0.0f;
        if (!outpost) {
            ++projected;
            target = ProjectedTargetPopulation(*planet, settler->SpeciesName(), empire_id, context);
            if (target <= 0.0f)
                continue;
        }
        godot::Dictionary row;
        row["planet_id"] = planet->ID();
        row["planet_name"] = ToGodot(planet->Name());
        row["system_id"] = planet->SystemID();
        const auto* system = objects.getRaw<System>(planet->SystemID());
        row["system_name"] = system ? ToGodot(system->Name()) : godot::String();
        row["eta"] = eta;
        row["outpost"] = outpost;
        row["target_population"] = target;
        result.push_back(row);
    }
    return result;
}
