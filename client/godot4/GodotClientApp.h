#ifndef _GodotClientApp_h_
#define _GodotClientApp_h_

#include "../ClientApp.h"

#include <chrono>
#include <queue>
#include <string>

#ifndef FREEORION_ANDROID
#  include "../../util/Process.h"
#endif

class GodotClientApp : public ClientApp {
public:
    GodotClientApp();

    GodotClientApp(const GodotClientApp&) = delete;
    GodotClientApp(GodotClientApp&&) = delete;
    ~GodotClientApp() override;

    const GodotClientApp& operator=(const GodotClientApp&) = delete;
    GodotClientApp& operator=(const GodotClientApp&&) = delete;

    void StartParsingContent();
    int EffectsProcessingThreads() const override;
    bool SinglePlayerGame() const;  ///< returns true iff this game is a single-player game

    void SetSinglePlayerGame(bool sp = true);

    /** Start a server and a new game; "" or why not (a stringtable key). */
    std::string NewSinglePlayerGame();
    /** Whether the game can be saved now, as GG's CanSaveNow: in
      * multiplayer only by the host, and not while AIs play their turns. */
    bool CanSaveNow() const;
    /** Back to the lobby from a game, still connected: the game's state is
      * dropped, the player and host IDs are kept. */
    void ReturnToLobby();
    /** Asked a server for a game that hasn't started yet. */
    bool AwaitingGame() const noexcept { return m_awaiting_game; }
    void SetAwaitingGame(bool awaiting) noexcept { m_awaiting_game = awaiting; }

    /** Starts a local server and loads the single-player save \p filename. */
    bool LoadSinglePlayerGame(const std::string& filename);

    /** Asks the server to save the game to \p filename; saves queue up if
      * one is in progress. Returns false when no game can be saved. */
    bool SaveGame(const std::string& filename);

    /** The server finished the oldest pending save; sends the next one. */
    void SaveGameCompleted();

    /** AUTO_QUIT: --auto-quit's save once the auto-advanced turns are done
      * (always made, as GG's). */
    enum class AutosaveMoment { TURN_START, TURN_END, EXIT, AUTO_QUIT };

    /** Saves to the "auto" save directory if the save.auto.* options ask
      * for it at \a moment, keeping only the newest autosaves. Single
      * player only, as the GG client. */
    /** Returns whether a save was asked of the server. */
    bool Autosave(AutosaveMoment moment);

    /** Asks the server for the contents of combat logs the client only
      * knows by ID, in batches, as the GG client does each turn. */
    void RequestCombatLogs();

    /** Starts leaving the game: asks the local server to shut down. Call
      * UpdateQuitting() each frame until it returns true; the client is then
      * back at its pre-game state, ready for a new or loaded game. */
    void StartQuitting(bool dropped_by_server = false);

    /** Advances a quit started by StartQuitting() without blocking: waits up
      * to a few seconds for the server to disconnect, then terminates it and
      * clears the game data. Returns true once done (or if not quitting). */
    bool UpdateQuitting();

    /** True from the game's start until leaving it. */
    bool GameStarted() const noexcept { return m_game_started; }

    /** True from StartQuitting() until UpdateQuitting() completes. */
    bool Quitting() const noexcept { return m_quitting; }

    int  AutoTurnsLeft() const;     ///< returns number of turns left to execute automatically
    void InitAutoTurns(int auto_turns); ///< Initialize auto turn counter
    void DecAutoTurns(int n = 1);       ///< Decrease auto turn counter

    /** \p is_new_game should be true for a new game and false for a loaded game. */
    void StartGame(bool is_new_game);

    static GodotClientApp* GetApp();

    /** Starts a server process on localhost.

        Throws a runtime_error if the server process can't be started.

        Throws LocalServerAlreadyRunningException (derived from runtime_error
        in HumanClientApp.cpp) if another server is already running. */
    void StartServer();

    /** Frees (relinquishes ownership and control of) any running server
      * process already started by this client; performs no cleanup of other
      * processes, such as AIs. */
    void FreeServer();

private:
    /** Clears the game: universe, empires, orders, players, turn. */
    void ResetClientData();
#ifndef FREEORION_ANDROID
    Process m_server_process;   ///< the server process (when hosting a game or playing single player); will be empty when playing multiplayer as a non-host player
#endif
    bool m_single_player_game = true;   ///< true when this game is a single-player game
    bool m_game_started = false;
    bool m_awaiting_game = false;       ///< a game was asked for and hasn't started        ///< true when a game is currently in progress
    int  m_auto_turns = 0;              ///< auto turn counter
    bool m_quitting = false;            ///< leaving the game: waiting for the server to disconnect
    std::chrono::steady_clock::time_point m_quit_start;

    /** Filenames of all in progress saves.  There maybe multiple saves in
        progress if a player and an autosave are initiated at the same time. */
    std::queue<std::string>             m_game_saves_in_progress;
};

#endif

