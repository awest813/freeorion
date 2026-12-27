#include "FreeOrionNode.h"
#include "../../util/SaveGamePreviewUtils.h"
#include "pedia/FOPedia.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/os.hpp>
#include <godot_cpp/classes/translation_server.hpp>
#include <godot_cpp/classes/window.hpp>
#include <godot_cpp/variant/callable.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

#include "GodotClientApp.h"
#include "GodotI18n.h"
#include "designer/FODesigner.h"
#include "multiplayer/FOMultiplayer.h"
#include "orders/FOExplore.h"

#include <boost/uuid/uuid_io.hpp>
#include <boost/algorithm/string/replace.hpp>

#include "../ClientNetworking.h"
#include "../../Empire/Empire.h"
#include "../../util/ranges.h"
#include "../../combat/CombatLogManager.h"
#include "../../util/Directories.h"
#include "../../util/GameRules.h"
#include "../../util/i18n.h"
#include "../../util/OptionsDB.h"
#include "../../util/Version.h"

#include <chrono>
#include <cmath>

namespace {
    /// Maximum time spent dispatching queued server messages per frame. At least one
    /// message is always dispatched per frame, so a slow message (e.g. a large turn
    /// update) delays only the messages queued after it, never reorders them.
    constexpr std::chrono::milliseconds MESSAGE_DISPATCH_BUDGET{8};
}

void FreeOrionNode::_bind_methods() {
    godot::ClassDB::bind_method(godot::D_METHOD("get_version"), &FreeOrionNode::get_version);
    godot::ClassDB::bind_method(godot::D_METHOD("get_user_data_dir"), &FreeOrionNode::get_user_data_dir);
    godot::ClassDB::bind_method(godot::D_METHOD("get_user_config_dir"), &FreeOrionNode::get_user_config_dir);
    godot::ClassDB::bind_method(godot::D_METHOD("get_resource_dir"), &FreeOrionNode::get_resource_dir);
    godot::ClassDB::bind_method(godot::D_METHOD("get_current_turn"), &FreeOrionNode::get_current_turn);
    godot::ClassDB::bind_method(godot::D_METHOD("get_single_player_game"), &FreeOrionNode::get_single_player_game);
    godot::ClassDB::bind_method(godot::D_METHOD("parsing_thread"), &FreeOrionNode::parsing_thread);
    godot::ClassDB::bind_method(godot::D_METHOD("start_network_thread"), &FreeOrionNode::start_network_thread);
    godot::ClassDB::bind_method(godot::D_METHOD("start_parsing_thread"), &FreeOrionNode::start_parsing_thread);
    godot::ClassDB::bind_method(godot::D_METHOD("new_single_player_game"), &FreeOrionNode::new_single_player_game);
    godot::ClassDB::bind_method(godot::D_METHOD("start_turn"), &FreeOrionNode::start_turn);
    godot::ClassDB::bind_method(godot::D_METHOD("is_turn_auto_ended"), &FreeOrionNode::is_turn_auto_ended);
    godot::ClassDB::bind_method(godot::D_METHOD("set_view", "center", "zoom"), &FreeOrionNode::set_view);
    godot::ClassDB::bind_method(godot::D_METHOD("get_saved_view"), &FreeOrionNode::get_saved_view);
    godot::ClassDB::bind_method(godot::D_METHOD("quit_game"), &FreeOrionNode::quit_game);
    godot::ClassDB::bind_method(godot::D_METHOD("revise_turn"), &FreeOrionNode::revise_turn);
    godot::ClassDB::bind_method(godot::D_METHOD("is_quitting"), &FreeOrionNode::is_quitting);
    godot::ClassDB::bind_method(godot::D_METHOD("options_get_bool"), &FreeOrionNode::options_get_bool);
    godot::ClassDB::bind_method(godot::D_METHOD("emit_start_game", "is_new_game"), &FreeOrionNode::emit_start_game);
    godot::ClassDB::bind_method(godot::D_METHOD("options_get_string"), &FreeOrionNode::options_get_string);
    godot::ClassDB::bind_method(godot::D_METHOD("options_find_options", "prefix", "allow_unrecognized"), &FreeOrionNode::options_find_options, DEFVAL(false));
    godot::ClassDB::bind_method(godot::D_METHOD("options_exists"), &FreeOrionNode::options_exists);
    godot::ClassDB::bind_method(godot::D_METHOD("options_add_string"), &FreeOrionNode::options_add_string);
    godot::ClassDB::bind_method(godot::D_METHOD("options_set_string"), &FreeOrionNode::options_set_string);
    godot::ClassDB::bind_method(godot::D_METHOD("options_commit", "only_if_dirty", "only_non_default"),
                                &FreeOrionNode::options_commit,
                                DEFVAL(true),
                                DEFVAL(true));

    ADD_SIGNAL(godot::MethodInfo("parsing_completed"));
    ADD_SIGNAL(godot::MethodInfo("start_game", godot::PropertyInfo(godot::Variant::BOOL, "is_new_game")));
    ADD_SIGNAL(godot::MethodInfo("turn_update"));
    ADD_SIGNAL(godot::MethodInfo("game_ended"));
    ADD_SIGNAL(godot::MethodInfo("combat_logs_updated"));
    ADD_SIGNAL(godot::MethodInfo("diplomacy_changed"));
    ADD_SIGNAL(godot::MethodInfo("turn_partial_update"));
    ADD_SIGNAL(godot::MethodInfo("auto_quit"));
    ADD_SIGNAL(godot::MethodInfo("turn_progress",
                                 godot::PropertyInfo(godot::Variant::STRING, "phase"),
                                 godot::PropertyInfo(godot::Variant::STRING, "text")));
    ADD_SIGNAL(godot::MethodInfo("server_error",
                                 godot::PropertyInfo(godot::Variant::STRING, "message"),
                                 godot::PropertyInfo(godot::Variant::BOOL, "fatal")));
    ADD_SIGNAL(godot::MethodInfo("game_aborted", godot::PropertyInfo(godot::Variant::STRING, "message")));
    // Multiplayer (FOMultiplayer holds what they are about).
    ADD_SIGNAL(godot::MethodInfo("mp_joined", godot::PropertyInfo(godot::Variant::INT, "player_id")));
    ADD_SIGNAL(godot::MethodInfo("lobby_changed"));
    ADD_SIGNAL(godot::MethodInfo("server_saves"));
    ADD_SIGNAL(godot::MethodInfo("returned_to_lobby"));
    ADD_SIGNAL(godot::MethodInfo("mp_disconnected", godot::PropertyInfo(godot::Variant::STRING, "message")));
    ADD_SIGNAL(godot::MethodInfo("chat_received"));
    ADD_SIGNAL(godot::MethodInfo("auth_requested", godot::PropertyInfo(godot::Variant::STRING, "player_name")));
    ADD_SIGNAL(godot::MethodInfo("players_changed"));
    ADD_SIGNAL(godot::MethodInfo("turn_timeout", godot::PropertyInfo(godot::Variant::INT, "seconds")));
    ADD_SIGNAL(godot::MethodInfo("save_completed",
                                 godot::PropertyInfo(godot::Variant::STRING, "filename"),
                                 godot::PropertyInfo(godot::Variant::INT, "bytes_written")));
}

FreeOrionNode::FreeOrionNode()
{ }

FreeOrionNode::~FreeOrionNode()
{ }

void FreeOrionNode::_ready() {
    if (godot::Engine::get_singleton()->is_editor_hint())
        return;

    std::string executable_path = godot::OS::get_singleton()->get_executable_path().utf8().get_data();
#ifdef FREEORION_MACOSX
    InitDirs(executable_path, true);
#else
    InitDirs(executable_path);
#endif

#ifdef FREEORION_WIN32
    GetOptionsDB().Add<std::filesystem::path>("misc.server-local-binary.path", UserStringNop("OPTIONS_DB_FREEORIOND_PATH"),   GetBinDir() / "freeoriond.exe");
#else
    GetOptionsDB().Add<std::filesystem::path>("misc.server-local-binary.path", UserStringNop("OPTIONS_DB_FREEORIOND_PATH"),   GetBinDir() / "freeoriond");
#endif

    GetOptionsDB().SetFromFile(GetConfigPath(), FreeOrionVersionString());
    GetOptionsDB().SetFromFile(GetPersistentConfigPath());

    std::vector<std::string> args;
    args.emplace_back(std::move(executable_path));
    const godot::PackedStringArray wargs = godot::OS::get_singleton()->get_cmdline_args();
    for (const godot::String &warg : wargs) {
        const std::string arg = warg.utf8().get_data();
        // Exclude Godot's options
        if (arg != "-s" && arg.rfind("-g", 0) != 0) {
            InfoLogger() << "Command line " << arg;
            args.emplace_back(std::move(arg));
        }
    }
    const godot::PackedStringArray uwargs = godot::OS::get_singleton()->get_cmdline_user_args();
    for (const godot::String &uwarg : uwargs) {
        const std::string arg = uwarg.utf8().get_data();
        // Exclude Godot's options
        if (arg != "-s" && arg.rfind("-g", 0) != 0) {
            InfoLogger() << "User command line " << arg;
            args.emplace_back(std::move(arg));
        }
    }
    // override previously-saved and default options with command line parameters and flags
    GetOptionsDB().SetFromCommandLine(args);

    CompleteXDGMigration();

#if !defined(FREEORION_ANDROID)
    // Handle the case where the resource.path does not exist anymore
    // gracefully by resetting it to the standard path into the
    // application bundle.  This may happen if a previous installed
    // version of FreeOrion was residing in a different directory.
    if (!std::filesystem::exists(GetResourceDir()) ||
        !std::filesystem::exists(GetResourceDir() / "credits.xml") ||
        !std::filesystem::exists(GetResourceDir() / "data" / "art" / "misc" / "missing.png"))
    {
        DebugLogger() << "Resources directory " << PathToString(GetResourceDir()) << " from config.xml missing or does not contain expected files. Resetting to default.";

        GetOptionsDB().Set<std::filesystem::path>("resource.path", std::filesystem::canonical("../default")); // Temporary default for Godot client prototype development

        // double-check that resetting actually fixed things...
        if (!std::filesystem::exists(GetResourceDir()) ||
            !std::filesystem::exists(GetResourceDir() / "credits.xml") ||
            !std::filesystem::exists(GetResourceDir() / "data" / "art" / "misc" / "missing.png"))
        {
            DebugLogger() << "Default Resources directory missing or does not contain expected files. Cannot start game.";
            throw std::runtime_error("Unable to load game resources at default location: " +
                                     PathToString(GetResourceDir()) + " : Install may be broken.");
        }
    }
#endif

    m_app = std::make_unique<GodotClientApp>();

    if (godot::Window* window = get_window()) {
        window->set_auto_translate_mode(godot::Node::AUTO_TRANSLATE_MODE_DISABLED);
        window->set_title("FreeOrion " + get_version());
    }

    godot::String locale = godot::String::utf8(Language().c_str());
    godot::Ref<GodotI18n> translation;
    translation.instantiate();
    translation->set_locale(locale);
    godot::TranslationServer::get_singleton()->add_translation(translation);
    godot::TranslationServer::get_singleton()->set_locale(locale);

    m_parsing_thread = godot::Ref<godot::Thread>();
    m_parsing_thread.instantiate();

    // Message dispatch is enabled by start_network_thread()
    set_process(false);
}

void FreeOrionNode::_process(double) {
    if (!m_app)
        return;

    if (m_app->Quitting()) {
        // Leaving the game: drop what the server still sends until it's gone.
        while (m_app->Networking().GetMessage()) {}
        if (m_app->UpdateQuitting()) {
            FOMultiplayer::ClearSession();
            emit_signal("game_ended");
        }
        return;
    }

    const auto deadline = std::chrono::steady_clock::now() + MESSAGE_DISPATCH_BUDGET;
    do {
        auto msg = m_app->Networking().GetMessage();
        if (!msg)
            break;
        HandleMessage(std::move(*msg));
    } while (m_app && !m_app->Quitting() && std::chrono::steady_clock::now() < deadline);

    SendNewOrders();

    // The server went away mid-game (crashed or was killed).
    if (m_app && m_app->GameStarted() && !m_app->Quitting() && !m_app->Networking().IsConnected())
        AbortGame(UserString("SERVER_LOST"));
    // ... or before the game it was asked for began.
    else if (m_app && m_app->AwaitingGame() && !m_app->Quitting() && !m_app->Networking().IsConnected()) {
        m_app->SetAwaitingGame(false);
        emit_signal("game_aborted", godot::String::utf8(UserString("SERVER_LOST").c_str()));
    }
    // ... or while in a multiplayer lobby.
    else if (m_app && !m_app->GameStarted() && FOMultiplayer::InSession() &&
             !m_app->Networking().IsConnected())
    {
        FOMultiplayer::ClearSession();
        emit_signal("mp_disconnected", godot::String::utf8(UserString("SERVER_LOST").c_str()));
    }
}

// The game began (deferred from GAME_START): unless the server went away
// in between and the client was reset, which would build the game's screens
// over nothing.
void FreeOrionNode::emit_start_game(bool is_new_game) {
    if (m_app && m_app->GameStarted() && !m_app->Quitting())
        emit_signal("start_game", is_new_game);
}

void FreeOrionNode::AbortGame(const std::string& message, bool dropped_by_server) {
    ErrorLogger() << "FreeOrionNode::AbortGame: " << message;
    m_app->StartQuitting(dropped_by_server);
    emit_signal("game_aborted", godot::String::utf8(message.c_str()));
}

void FreeOrionNode::_exit_tree() {
    if (godot::Engine::get_singleton()->is_editor_hint())
        return;

    DebugLogger() << "FreeOrionNode::_exit_tree(): Stopping freeorion node";
    set_process(false);
    if (m_parsing_thread.is_valid() && m_parsing_thread->is_started())
        m_parsing_thread->wait_to_finish();
    m_app.reset();
    DebugLogger() << "FreeOrionNode::_exit_tree(): Freeorion node stopped";

    ShutdownLoggingSystemFileSink();
}

godot::String FreeOrionNode::get_version() const
{ return godot::String::utf8(FreeOrionVersionString().c_str()); }

godot::String FreeOrionNode::get_user_data_dir() const
{ return godot::String::utf8(PathToString(GetUserDataDir()).c_str()); }

godot::String FreeOrionNode::get_resource_dir() const
{ return godot::String::utf8(PathToString(GetResourceDir()).c_str()); }

godot::String FreeOrionNode::get_user_config_dir() const
{ return godot::String::utf8(PathToString(GetUserConfigDir()).c_str()); }

int FreeOrionNode::get_current_turn() const
{ return m_app ? m_app->CurrentTurn() : INVALID_GAME_TURN; }

void FreeOrionNode::AutoAdvance() {
    m_turn_auto_ended = m_app->AutoTurnsLeft() > 0;
    if (m_turn_auto_ended) {
        SaveGameUIData ui_data;
        m_app->StartTurn(ui_data);
        m_app->DecAutoTurns();
    } else if (GetOptionsDB().Get<bool>("auto-quit") && !m_auto_quit_saving) {
        m_auto_quit_saving = true;
        // Quit once the save is made; at once if this client can't save.
        if (!m_app->Autosave(GodotClientApp::AutosaveMoment::AUTO_QUIT))
            call_deferred("emit_signal", "auto_quit");
    }
}

bool FreeOrionNode::is_turn_auto_ended() const
{ return m_turn_auto_ended; }

bool FreeOrionNode::get_single_player_game() const
{ return m_app ? m_app->SinglePlayerGame() : false; }

void FreeOrionNode::parsing_thread() {
    DebugLogger() << "FreeOrionNode::parsing_thread(): Freeorion parsing started";
    m_app->StartParsingContent();
    m_parsing_done = true;
    FOPedia::ContentReady() = true;
    call_deferred("emit_signal", "parsing_completed");
    DebugLogger() << "FreeOrionNode::parsing_thread(): Freeorion parsing stopped";
}

void FreeOrionNode::start_network_thread() {
    DebugLogger() << "FreeOrionNode::start_network_thread(): dispatching server messages on the main thread";
    set_process(true);
}

void FreeOrionNode::start_parsing_thread()
{ m_parsing_thread->start(godot::Callable(this, "parsing_thread")); }

godot::String FreeOrionNode::new_single_player_game() {
    const auto error = m_app->NewSinglePlayerGame();
    return error.empty() ? godot::String() : godot::String::utf8(UserString(error).c_str());
}

void FreeOrionNode::start_turn() {
    m_app->Autosave(GodotClientApp::AutosaveMoment::TURN_END);
    // The empire's designs and those put aside, so a save keeps both.
    auto& designs = m_ui_data.ordered_ship_design_ids_and_obsolete;
    designs.clear();
    if (const auto* empire = m_app->GetEmpire(m_app->EmpireID())) {
        const auto& known = empire->ShipDesigns();
        for (const int id : FODesigner::Ordered({known.begin(), known.end()}))
            if (!FODesigner::ObsoleteDesigns().contains(id))
                designs.emplace_back(id, std::pair{false, 0});
    }
    for (const int id : FODesigner::ObsoleteDesigns())
        designs.emplace_back(id, std::pair{true, 0});
    m_ui_data.obsolete_ship_parts.clear();
    for (const auto& part : FODesigner::ObsoleteParts())
        m_ui_data.obsolete_ship_parts.emplace(part, 1);
    m_ui_data.ordered_ship_hull_and_obsolete.clear();
    for (const auto& hull : FODesigner::ObsoleteHulls())
        m_ui_data.ordered_ship_hull_and_obsolete.emplace_back(hull, std::pair{true, 1});
    m_ui_data.fleets_exploring = FOExplore::Exploring();
    m_app->StartTurn(m_ui_data);
    // The server has them all now: none left for SendNewOrders().
    m_app->Orders().ExtractChanges();
}

void FreeOrionNode::SendNewOrders() {
    constexpr auto INTERVAL = std::chrono::seconds(2);
    if (!m_app || !m_app->GameStarted() || m_app->SinglePlayerGame() || m_app->Quitting())
        return;
    const auto now = std::chrono::steady_clock::now();
    if (now - m_orders_sent < INTERVAL)
        return;
    m_orders_sent = now;
    m_app->SendPartialOrders();
}

// The GG client stores the map window's screen offset in map_left/top; this
// client stores the camera's world centre there. Zoom steps mean the same in
// both: zoom = 2^(steps / 4).
void FreeOrionNode::set_view(godot::Vector2 center, double zoom) {
    m_ui_data.map_left = static_cast<int>(std::lround(center.x));
    m_ui_data.map_top = static_cast<int>(std::lround(center.y));
    m_ui_data.map_zoom_steps_in = zoom > 0.0 ? 4.0 * std::log2(zoom) : 0.0;
}

godot::Dictionary FreeOrionNode::get_saved_view() const {
    godot::Dictionary view;
    if (!m_loaded_ui_data)
        return view;
    view["center"] = godot::Vector2(static_cast<float>(m_loaded_ui_data->map_left),
                                    static_cast<float>(m_loaded_ui_data->map_top));
    view["zoom"] = std::pow(2.0, m_loaded_ui_data->map_zoom_steps_in / 4.0);
    return view;
}

namespace {
    // Stringtable key naming a turn processing phase, as the GG message window uses.
    std::string TurnPhaseKey(Message::TurnProgressPhase phase) {
        switch (phase) {
        case Message::TurnProgressPhase::FLEET_MOVEMENT:      return "TURN_PROGRESS_PHASE_FLEET_MOVEMENT";
        case Message::TurnProgressPhase::COMBAT:              return "TURN_PROGRESS_PHASE_COMBAT";
        case Message::TurnProgressPhase::EMPIRE_PRODUCTION:   return "TURN_PROGRESS_PHASE_EMPIRE_GROWTH";
        case Message::TurnProgressPhase::WAITING_FOR_PLAYERS: return "TURN_PROGRESS_PHASE_WAITING";
        case Message::TurnProgressPhase::PROCESSING_ORDERS:   return "TURN_PROGRESS_PHASE_ORDERS";
        case Message::TurnProgressPhase::COLONIZE_AND_SCRAP:  return "TURN_PROGRESS_COLONIZE_AND_SCRAP";
        case Message::TurnProgressPhase::DOWNLOADING:         return "TURN_PROGRESS_PHASE_DOWNLOADING";
        case Message::TurnProgressPhase::LOADING_GAME:        return "TURN_PROGRESS_PHASE_LOADING_GAME";
        case Message::TurnProgressPhase::GENERATING_UNIVERSE: return "TURN_PROGRESS_PHASE_GENERATING_UNIVERSE";
        case Message::TurnProgressPhase::STARTING_AIS:        return "TURN_PROGRESS_STARTING_AIS";
        default:                                              return "UNKNOWN";
        }
    }
}

void FreeOrionNode::revise_turn() {
    if (m_app && m_app->Networking().IsConnected())
        m_app->Networking().SendMessage(UnreadyMessage());
}

void FreeOrionNode::quit_game() {
    if (m_app)
        m_app->StartQuitting();
}

bool FreeOrionNode::is_quitting() const
{ return m_app && m_app->Quitting(); }

bool FreeOrionNode::options_get_bool(godot::String option) const
{ return GetOptionsDB().Get<bool>(option.utf8().get_data()); }

godot::String FreeOrionNode::options_get_string(godot::String option) const
{ return godot::String::utf8(GetOptionsDB().Get<std::string>(option.utf8().get_data()).c_str()); }

godot::PackedStringArray FreeOrionNode::options_find_options(godot::String prefix, bool allow_unrecognized) const {
    godot::PackedStringArray options;
    for (const auto& option : GetOptionsDB().FindOptions(prefix.utf8().get_data(), allow_unrecognized))
        options.push_back(godot::String::utf8(option.data(), option.size()));
    return options;
}

bool FreeOrionNode::options_exists(godot::String option) const
{ return GetOptionsDB().OptionExists(option.utf8().get_data()); }

void FreeOrionNode::options_add_string(godot::String option, godot::String description, godot::String value) {
    GetOptionsDB().Add<std::string>(option.utf8().get_data(),
        description.utf8().get_data(),
        value.utf8().get_data());
}

void FreeOrionNode::options_set_string(godot::String option, godot::String value)
{ GetOptionsDB().Set<std::string>(option.utf8().get_data(), value.utf8().get_data()); }

bool FreeOrionNode::options_commit(bool only_if_dirty, bool only_non_default)
{ return GetOptionsDB().Commit(only_if_dirty, only_non_default); }

// Client-side state derived from a new turn's data, as the GG client's
// HumanClientFSM and MapWnd::InitTurn compute it.
void FreeOrionNode::InitTurnState() {
    // Pathfinding (fleet move orders, routes) needs the client's system graph
    GetUniverse().InitializeSystemGraph(Empires(), GetUniverse().Objects());
    GetUniverse().UpdateCommonFilteredSystemGraphsWithMainObjectMap(Empires());

    // Meter estimates for next turn, with the effect accounting that explains
    // them, as MapWnd::InitTurn does. Orders loaded with a saved game are
    // re-applied first so the estimates include them.
    auto& context = m_app->GetContext();
    GetUniverse().InitMeterEstimatesAndDiscrepancies(context);
    m_app->Orders().ApplyOrders(context);
    GetUniverse().UpdateMeterEstimates(context);
    GetUniverse().ApplyAppearanceEffects(context);

    // Resource pools: available PP/RP/IP and the projected queues
    for (auto& empire : Empires() | range_values) {
        empire->UpdateResourcePools(context,
                                    empire->TechCostsTimes(context),
                                    empire->PlanetAnnexationCosts(context),
                                    empire->PolicyAdoptionCosts(context),
                                    empire->ProductionCostsTimes(context));
    }
}

void FreeOrionNode::HandleMessage(Message&& msg) {
    try {
        switch (msg.Type()) {
        case Message::MessageType::SET_AUTH_ROLES: {
            ExtractSetAuthorizationRolesMessage(msg, m_app->Networking().AuthorizationRoles());
            break;
        }
        case Message::MessageType::HOST_SP_GAME: {
            try {
                int host_id = boost::lexical_cast<int>(msg.Text());

                m_app->Networking().SetPlayerID(host_id);
                m_app->Networking().SetHostPlayerID(host_id);
            } catch (const boost::bad_lexical_cast& ex) {
                ErrorLogger() << "FreeOrionNode::HandleMessage : (HOST_SP_GAME) Host id " << msg.Text() << " is not a number: " << ex.what();
            }
            break;
        }
        case Message::MessageType::GAME_START: {
            bool loaded_game_data;
            bool ui_data_available;
            SaveGameUIData ui_data;
            bool save_state_string_available;
            std::string save_state_string; // ignored - used by AI but not by human client
            OrderSet orders;
            bool single_player_game = false;
            int empire_id = ALL_EMPIRES;
            int current_turn = INVALID_GAME_TURN;
            m_app->Orders().Reset();
            try {
                ExtractGameStartMessageData(msg,                 single_player_game,             empire_id,
                                            current_turn,        Empires(),                      GetUniverse(),
                                            GetSpeciesManager(), GetCombatLogManager(),          GetSupplyManager(),
                                            m_app->Players(),    m_app->Orders(),                loaded_game_data,
                                            ui_data_available,   ui_data,                        save_state_string_available,
                                            save_state_string,   m_app->GetGalaxySetupData());
            } catch (...) {
                return;
            }

            DebugLogger() << "Extracted GameStart message for turn: " << current_turn << " with empire: " << empire_id;

            m_app->SetSinglePlayerGame(single_player_game);
            m_app->SetEmpireID(empire_id);
            m_app->SetCurrentTurn(current_turn);

            GetGameRules().SetFromStrings(m_app->GetGalaxySetupData().GetGameRules());
            InitTurnState();

            m_app->RequestCombatLogs();

            // Keep the saved UI data (the view, design lists) to send back
            // with the next orders; the view is restored by GameShell.
            m_loaded_ui_data.reset();
            m_ui_data = SaveGameUIData{};
            FODesigner::ObsoleteDesigns().clear();
            FODesigner::DesignOrder().clear();
            FODesigner::ObsoleteParts().clear();
            FODesigner::ObsoleteHulls().clear();
            FOExplore::Exploring().clear();
            if (loaded_game_data && ui_data_available) {
                m_loaded_ui_data = ui_data;
                m_ui_data = ui_data;
                FOExplore::Exploring() = ui_data.fleets_exploring;
                // Designs the player put aside, as the GG client saves them.
                // ... and the order of the others.
                for (const auto& [design_id, obsolete] : ui_data.ordered_ship_design_ids_and_obsolete) {
                    if (obsolete && obsolete->first)
                        FODesigner::ObsoleteDesigns().insert(design_id);
                    else
                        FODesigner::DesignOrder().push_back(design_id);
                }
                for (const auto& [part, event] : ui_data.obsolete_ship_parts)
                    FODesigner::ObsoleteParts().insert(part);
                for (const auto& [hull, obsolete] : ui_data.ordered_ship_hull_and_obsolete)
                    if (obsolete.first)
                        FODesigner::ObsoleteHulls().insert(hull);
            }

            bool is_new_game = !(loaded_game_data && ui_data_available);
            m_app->StartGame(is_new_game);
            FOExplore::dispatch();
            if (is_new_game)
                m_app->Autosave(GodotClientApp::AutosaveMoment::TURN_START);
            call_deferred("emit_start_game", is_new_game);

            AutoAdvance();

            break;
        }
        case Message::MessageType::TURN_PROGRESS: {
            Message::TurnProgressPhase phase_id;
            ExtractTurnProgressMessageData(msg, phase_id);
            m_app->HandleTurnPhaseUpdate(phase_id);
            const auto key = TurnPhaseKey(phase_id);
            call_deferred("emit_signal", "turn_progress", godot::String::utf8(key.c_str()),
                          godot::String::utf8(UserString(key).c_str()));
            break;
        }
        case Message::MessageType::TURN_PARTIAL_UPDATE: {
            ExtractTurnPartialUpdateMessageData(msg, m_app->EmpireID(), GetUniverse());
            // Fleets moved (before combat): the map shows them, as GG's
            // mid-turn update.
            call_deferred("emit_signal", "turn_partial_update");
            break;
        }
        case Message::MessageType::TURN_UPDATE: {
            int current_turn = INVALID_GAME_TURN;
            m_app->Orders().Reset();
            ExtractTurnUpdateMessageData(msg,                   m_app->EmpireID(),   current_turn,
                                         Empires(),             GetUniverse(),       GetSpeciesManager(),
                                         GetCombatLogManager(), GetSupplyManager(),  m_app->Players());
            m_app->SetCurrentTurn(current_turn);
            InitTurnState();
            FOExplore::dispatch();  // exploring fleets go on to their next systems
            m_app->RequestCombatLogs();
            m_app->Autosave(GodotClientApp::AutosaveMoment::TURN_START);
            call_deferred("emit_signal", "turn_update");

            AutoAdvance();
            break;
        }
        case Message::MessageType::SAVE_GAME_COMPLETE: {
            std::string save_filename;
            int bytes_written = 0;
            ExtractServerSaveGameCompleteMessageData(msg, save_filename, bytes_written);
            m_app->SaveGameCompleted();
            call_deferred("emit_signal", "save_completed",
                          godot::String::utf8(save_filename.c_str()), bytes_written);
            if (m_auto_quit_saving)
                call_deferred("emit_signal", "auto_quit");
            break;
        }
        case Message::MessageType::DISPATCH_SAVE_PREVIEWS: {
            PreviewInformation previews;
            ExtractDispatchSavePreviewsMessageData(msg, previews);
            FOMultiplayer::SetServerSaves(std::move(previews));
            call_deferred("emit_signal", "server_saves");
            break;
        }
        case Message::MessageType::DISPATCH_COMBAT_LOGS: {
            std::vector<std::pair<int, CombatLog>> logs;
            ExtractDispatchCombatLogsMessageData(msg, logs);
            auto& manager = GetCombatLogManager();
            for (auto& [log_id, log] : logs)
                manager.CompleteLog(log_id, std::move(log));
            call_deferred("emit_signal", "combat_logs_updated");
            break;
        }
        case Message::MessageType::ERROR_MSG: {
            int player_id = Networking::INVALID_PLAYER_ID;
            std::string problem_key, unlocalized_info;
            bool fatal = false;
            ExtractErrorMessageData(msg, player_id, problem_key, unlocalized_info, fatal);
            ErrorLogger() << "FreeOrionNode::HandleMessage : server error " << problem_key
                          << (fatal ? " (fatal) " : " ") << unlocalized_info;
            m_app->InitAutoTurns(0);
            const auto& text = UserStringExists(problem_key) ? UserString(problem_key) : problem_key;
            if (fatal && m_app->GameStarted())
                AbortGame(text);
            else
                emit_signal("server_error", godot::String::utf8(text.c_str()), fatal);
            break;
        }
        case Message::MessageType::END_GAME: {
            Message::EndGameReason reason = Message::EndGameReason::UNKNOWN;
            std::string player_name;
            ExtractEndGameMessageData(msg, reason, player_name);
            std::string text;
            // The server names this player only when they conceded.
            const auto empire = m_app->GetEmpire(m_app->EmpireID());
            const bool conceded = reason == Message::EndGameReason::PLAYER_DISCONNECT &&
                empire && !player_name.empty() && empire->PlayerName() == player_name;
            if (conceded) {
                AbortGame(UserString("MP_GAME_ENDED_CONCEDED"), true);
                break;
            }
            switch (reason) {
            case Message::EndGameReason::LOCAL_CLIENT_DISCONNECT:
                text = UserString("SERVER_LOST");
                break;
            case Message::EndGameReason::PLAYER_DISCONNECT:
                // The server doesn't always say who left.
                text = player_name.empty() ? UserString("MP_GAME_ENDED_PLAYER_LEFT") :
                    boost::io::str(FlexibleFormat(UserString("PLAYER_DISCONNECTED")) % player_name);
                break;
            default:
                text = UserString("UNKNOWN");
            }
            AbortGame(text);
            break;
        }
        case Message::MessageType::DIPLOMACY: {
            DiplomaticMessage diplo_message;
            ExtractDiplomacyMessageData(msg, diplo_message);
            m_app->Empires().SetDiplomaticMessage(diplo_message);
            call_deferred("emit_signal", "diplomacy_changed");
            break;
        }
        case Message::MessageType::DIPLOMATIC_STATUS: {
            DiplomaticStatusUpdateInfo update;
            ExtractDiplomaticStatusMessageData(msg, update);
            m_app->Empires().SetDiplomaticStatus(update.empire1_id, update.empire2_id, update.diplo_status);
            call_deferred("emit_signal", "diplomacy_changed");
            break;
        }
        // Multiplayer: joining, the lobby, chat, passwords, players.
        case Message::MessageType::HOST_MP_GAME: {
            const int host_id = boost::lexical_cast<int>(msg.Text());
            m_app->Networking().SetPlayerID(host_id);
            m_app->Networking().SetHostPlayerID(host_id);
            call_deferred("emit_signal", "mp_joined", host_id);
            break;
        }
        case Message::MessageType::JOIN_GAME: {
            int player_id = Networking::INVALID_PLAYER_ID;
            boost::uuids::uuid cookie = boost::uuids::nil_uuid();
            ExtractJoinAckMessageData(msg, player_id, cookie);
            if (!cookie.is_nil()) {
                // Remember the server's cookie, as the GG client does, so
                // rejoining gets the player their seat back.
                std::string option = boost::replace_all_copy(m_app->Networking().Destination(), ".", "_");
                boost::replace_all(option, ":", "_");
                option = "network.known-servers._" + option + ".cookie";
                if (!GetOptionsDB().OptionExists(option))
                    GetOptionsDB().Add<std::string>(option, "OPTIONS_DB_SERVER_COOKIE", "");
                GetOptionsDB().Set(option, boost::uuids::to_string(cookie));
                GetOptionsDB().Commit();
            }
            m_app->Networking().SetPlayerID(player_id);
            call_deferred("emit_signal", "mp_joined", player_id);
            break;
        }
        case Message::MessageType::HOST_ID: {
            m_app->Networking().SetHostPlayerID(boost::lexical_cast<int>(msg.Text()));
            call_deferred("emit_signal", "lobby_changed");
            break;
        }
        case Message::MessageType::LOBBY_UPDATE: {
            MultiplayerLobbyData lobby;
            ExtractLobbyUpdateMessageData(msg, lobby);
            const bool in_game_lobby = lobby.in_game;
            FOMultiplayer::SetLobby(std::move(lobby));
            // In a game, a lobby update means the server went back to its
            // lobby (a dedicated server whose host left): so does the client,
            // keeping its connection, as GG's PlayingGame::react(LobbyUpdate).
            if (m_app->GameStarted() && !in_game_lobby) {
                m_app->ReturnToLobby();
                call_deferred("emit_signal", "returned_to_lobby");
            }
            call_deferred("emit_signal", "lobby_changed");
            break;
        }
        case Message::MessageType::PLAYER_CHAT: {
            int sender = Networking::INVALID_PLAYER_ID;
            boost::posix_time::ptime timestamp;
            std::string text;
            bool pm = false;
            ExtractServerPlayerChatMessageData(msg, sender, timestamp, text, pm);
            ChatHistoryEntity entry;
            entry.text = std::move(text);
            entry.timestamp = timestamp;
            // The sender's name: from the game's players, else the lobby's. The
            // server's own messages have none (nor do AIs in the lobby an ID).
            if (sender == Networking::INVALID_PLAYER_ID) {
            } else if (const auto it = m_app->Players().find(sender); it != m_app->Players().end()) {
                entry.player_name = it->second.name;
                if (const auto* empire = m_app->GetEmpire(it->second.empire_id))
                    entry.text_color = empire->Color();
            } else {
                const godot::Dictionary lobby = FOMultiplayer::get_lobby();
                const godot::Array players = lobby["players"];
                for (int64_t i = 0; i < players.size(); ++i) {
                    const godot::Dictionary player = players[i];
                    if (int(player["player_id"]) == sender)
                        entry.player_name = godot::String(player["player_name"]).utf8().get_data();
                }
            }
            if (pm)
                entry.text = "(" + UserString("MESSAGES_WHISPER") + ") " + entry.text;
            FOMultiplayer::AddChat(std::move(entry));
            call_deferred("emit_signal", "chat_received");
            break;
        }
        case Message::MessageType::CHAT_HISTORY: {
            std::vector<ChatHistoryEntity> history;
            ExtractChatHistoryMessage(msg, history);
            for (auto& entry : history)
                FOMultiplayer::AddChat(std::move(entry));
            call_deferred("emit_signal", "chat_received");
            break;
        }
        case Message::MessageType::AUTH_REQUEST: {
            std::string player_name, auth;
            ExtractAuthRequestMessageData(msg, player_name, auth);
            FOMultiplayer::SetAuthPlayerName(player_name);
            call_deferred("emit_signal", "auth_requested", godot::String::utf8(player_name.c_str()));
            break;
        }
        case Message::MessageType::CHECKSUM: {
            // Content must match the server's (only checkable once parsed).
            if (m_parsing_done && !m_app->VerifyCheckSum(msg))
                emit_signal("server_error", godot::String::utf8(UserString("ERROR_CHECKSUM_MISMATCH").c_str()), false);
            break;
        }
        case Message::MessageType::PLAYER_INFO: {
            ExtractPlayerInfoMessageData(msg, m_app->Players());
            call_deferred("emit_signal", "players_changed");
            break;
        }
        case Message::MessageType::PLAYER_STATUS: {
            Message::PlayerStatus status = Message::PlayerStatus::WAITING;
            int empire_id = ALL_EMPIRES;
            ExtractPlayerStatusMessageData(msg, status, empire_id);
            m_app->SetEmpireStatus(empire_id, status);
            call_deferred("emit_signal", "players_changed");
            break;
        }
        case Message::MessageType::TURN_TIMEOUT: {
            int seconds = 0;
            try {
                seconds = boost::lexical_cast<int>(msg.Text());
            } catch (const boost::bad_lexical_cast&) {}
            call_deferred("emit_signal", "turn_timeout", seconds);
            break;
        }
        default:
            ErrorLogger() << "FreeOrionNode::HandleMessage : Not implemented reacting to message of type\""
                          << msg.Type() << "\".";
        }
    } catch (const std::exception& e) {
        ErrorLogger() << "FreeOrionNode::HandleMessage : Exception while reacting to message of type \""
                      << msg.Type() << "\". what: " << e.what();
    }
}
