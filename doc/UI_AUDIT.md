# UI and menu audit

Every screen, menu and dialog was captured in a real game at 1280×800:
- title, options and keyboard shortcuts, About, load, Connect, Pedia, the three setup steps;
- the map, system, planet and fleet panels, the map menu, messages;
- Production, Research (list and tree), Government, Design, Objects, Combat, Empires, Pedia;
- options, save, load and the game menu in game.

The visual goldens then checked the changes at 100%, 150% and 200%, and in German and Russian.

## Fixed

| Where | Problem | Fix |
|-------|---------|-----|
| Pedia from the title | The start page showed 2 of 13 kinds: its tiles were built before the game's content was read. | Tiles are rebuilt whenever the start page is shown (test added). |
| Title | An error at every start: the splash's drift read the viewport size before the title was in the tree. | The pivot follows the splash's own size. |
| Title | The "Continue" detail line sat left of the menu items. | Indented to line up with the items' text. |
| Front-end screens | Options, setup, saves, About, Connect and the Pedia stood on a flat dark texture. | They open over the title's splash, which shows through their glass. |
| Production queue | The "use the stockpile" toggle was a wide box with its icon off to the left. | A square toggle with the icon centred. |
| Government | Slots were plain grey boxes; section names in large title type. | Slots tinted in their category's colour; empty slots explain how to fill them; section captions in the caps style. |
| Options | Section names in large title type. | The caps style, as the rest of the UI. |
| Keyboard shortcuts | Symbol keys showed as "Equal" and "Minus" (also in tooltips and hints). | Shown as "=" and "−"; the saved bindings are unchanged. |
| Objects | "1 objects". | "1 object". |
| Combat | With no combats, one grey line in the top-left corner. | A centred empty state with the combat picture (new `ScreenKit.empty_state`). |
| Map menu | GG's option descriptions ("Galaxy map gas rendering", "Show or hide the minimap"). | Short labels: "Nebulae", "Minimap"... The options keep their descriptions. |
| Map | Fields out of sight have GG's scanlines, which read as a rendering fault. | The scanlines are lighter. |
| Load and save | Cards showed only a colour strip. | Each card shows the empire's flag. |
| Setup | The flag floated apart from the empire name. | The flag sits beside the name, with the species under them. |
| Setup | Rule tabs read "Balance:Misc". | "Balance: Misc". |
| Connect | The LAN list had no style. | Lists (`ItemList`) are styled like the tables. |

## Looked at and left

- The turn-1 event reads `**Greetings**` with the asterisks: that is the article's real title in the game data, and the event tells players to click that word.
- The bot's double-click on "Outpost Ship" fails only on turn 1, when it clicks as the screen first opens. Later turns queue fine, and a unit test covers the double-click.

# UX audit

The second pass looked at how the interface behaves rather than how it looks. A bot opened every screen, panel and menu in a real game at 1280×720, 1280×800 and 1920×1080. On each it checked every visible control for:
- icon-only buttons without a tooltip;
- disabled buttons that don't say why;
- text cut off with no tooltip giving all of it;
- controls off screen;
- targets too small to click;
- screens that Esc doesn't close.

It also hovered cards and the top bar to see real tooltips.

## Fixed

| Where | Problem | Fix |
|-------|---------|-----|
| Everywhere | With a tooltip showing, Esc only closed the tooltip: Godot's viewport keeps the key. Pointing at something and pressing Esc to close a screen needed two presses. | FOUi sees the Esc first and sends it on once the tooltip has gone (tests for plain and custom tooltips). |
| Everywhere | Long tooltips (policies, production items, techs) ran on one line up to 900 px wide. | Tooltips longer than about 420 px wrap (`FOUi.wrap_tooltip`). |
| Research, Production, Government lists | Cards didn't react to the pointer. | A card lifts when pointed at: a lighter fill and a stronger edge (`ScreenKit.card`). |
| Saves | Load and Delete were disabled with no reason. | Their tooltips say to pick a save first (or to type a name, to save). |
| Government | Revert was disabled with no reason. | Its tooltip says there's nothing to undo, or what it undoes. |
| Research and Production queues | When empty, a grey line at the top of a blank column. | The empty state with the screen's picture. |

## Checked and fine

- Every screen, the game menu and the menu screens close with Esc.
- Deleting a save or a design asks first; scrapping ships can be cancelled until the turn ends; quitting asks first.
- Saving says when the save is written.
- At 1280×720 the panels scroll rather than clip, and the designer fits.
- At 1920×1080 the research grid shows three columns.
- No icon-only button lacks a tooltip, and no clipped text lacks a way to read it.

# Late-game audit

The first two passes ran at turn 3, when lists are short and screens are mostly empty. This pass loaded a turn-40 save (150 systems, 7 empires, six colonies, adopted policies, a research queue) and went through:
- the map, zoomed in and out, and the home system's planet;
- the largest fleet and one of its ships;
- every screen, the tech tree, the Empires statistics, and each Objects tab;
- Pedia articles for a tech, a species and a planet;
- messages, the game menu and a delete confirmation.

The same per-control checks ran on each.

## Fixed

| Where | Problem | Fix |
|-------|---------|-----|
| Research, tree view | The one-line hint under the tree (760 px) widened the screen past a 1280 px window by 14 px. | The hint wraps (test added). |
| Confirmations | Delete dialogs started with the focus on the red button, so Enter deleted. | When the first choice destroys something, the focus starts on Cancel, as Esc does (test added). |
| Objects | "structure / max" was cut ("128 / 1…"), as were sorted number headers: number columns were capped at 84 px. | Number columns are as wide as their values and title, up to the text cap. |
| Empires statistics | Count charts (armed ships, planets) had ticks at 0.5 and 1.5. | Charts of whole numbers tick on whole numbers; the turn axis always does (test added). |
| Fleet panel | "Scrap Ship" was disabled without a reason. | Its tooltip says to tick the ships to scrap. |
| Pedia | Captions of long link lists ("Likes", "Dislikes") sat halfway down the list. | They sit at its top. |

## Looked at and left

- The research timeline's turns need not rise down the queue: a later tech can finish first when it gets more points (45, 44, 48). The marks show the real turns.
- Combat reports aren't kept in saves, so the combat screen wasn't seen with late-game data. Its golden covers a report with both sides.

# Menus

| Where | Before | Now |
|-------|--------|-----|
| Options | The right side was every engine option in one list: thread counts, log levels, ports and paths next to autosaves and scouts. | Three pages. **Gameplay** (first) has what players change, in plain words and groups: the end-of-turn check, scouts exploring, new fleets' stance (as a list, not a text field), designs in new games, autosaves. **Keyboard shortcuts** as before. **Advanced** has everything else, with a note that most players never need it. Glass panels and empire colours moved to the Interface switches on the left. |
| Options | Changing the new fleets' stance in Options took effect only in the next game. | Splitting fleets reads the setting each time. |
| Game menu | Quitting warned that progress since the last save is lost, without saying when that was. | The confirmation says when the game was last saved ("Last autosaved on turn 40, 2026-11-16 12:25") or that it never was. |
| Title | Entries had no explanation ("Quick start" does what?). | The entry pointed at or focused is explained under the menu. |
| Load | With no saves, a grey line at the top of an empty list. | The empty state, centred. |
| Galaxy setup | The numbers alone: what do 150 systems and 6 AIs make? | Under the preview: "150 systems · 7 empires · about 21 systems each", and whether that is crowded (early wars), balanced or spacious, as the counts change. Alone in the galaxy, it says so. |
| Connect | "Lan game at:" over an empty box. | "Games on your network" as a section caption; the empty list says how to look, that it is looking, or that nothing answered. |

# Menus, dialogs and overlays

Every popup menu was opened in a real game and captured, along with each dialog and overlay:
- **Menus:** the map, a fleet's "…", End turn's, the turn log's filters, a tech, the "+" categories, the Objects columns, rows and visibility, a hull, a part, part classes, and the build location.
- **Dialogs and overlays:** a hint, a toast, a battle card, the end-of-turn check, victory and defeat.

| Where | Before | Now |
|-------|--------|-----|
| Every menu and tooltip | A plain rounded box; the pointed item filled solid accent; the submenu arrow touching its text. | Cut corners and a shadow like the other floating chrome; the pointed item gets the menu items' tint and accent bar; separators as hairlines; more room between items. |
| Menus with check items | Godot's dark grey check squares, invisible when unchecked. | The check boxes' own outline and accent fill, and round radio marks for one-of-many lists (the build location). |
| End turn's menu | "Send 4 Orders and Start Turn 2" (during turn 2), "Revoke 4 Orders and Restart Turn 2". | "End turn 2" and "Undo this turn's orders (4)", with a tooltip saying what undo takes back. |
| Victory and defeat | A small dialog with one line. | The empire's flag, VICTORY in green or DEFEAT in red in the display face, the empire's name, the line, and what it came to (turn, planets, ships, population). |
| Dialogs | The focus started on the first button, even with a primary one ("Keep playing"). | It starts on the primary choice; on Cancel when the main choice destroys something. |

# Map widgets, screen details and the lobby

The bot captured each of these in a real game:
- **Map:** every map mode, the zoom slider, scale circle and detection ranges, a hovered system, and the map panned away from everything.
- **Screens:** the Objects conditions, a Pedia search, the designer's description, proposing peace, the production planet finder, and a ship's panel.
- **Lobby:** a hosted multiplayer lobby with an AI player added.

| Where | Before | Now |
|-------|--------|-----|
| Map modes | What a mode's colours mean was only in the picker's tooltip. | A small glass caption above the picker explains the mode while it is on (not in the standard map), as wide as the picker. |
| Pedia search | Names shared by two kinds of article showed twice, alike ("Armor Plating", "Armor Plating"). | Such names say their kind ("Armor Plating · Ship part", "Armor Plating · Technology"). |
| Lobby | "Players" and "Chat" in large title type; nothing said what the galaxy size meant. | Section captions as elsewhere; under the preview, the same room line as single-player setup, counting the players and AIs. |
| Hints | "Tip" in plain grey. | A section caption, like the other cards. |

Also captured and found fine: the About tabs (credits, vision, licence, Godot), hints anchored to their control, the turn log, a scout sent across the galaxy.

## The three captures that first failed

Loading the turn-40 save, the bot opened each of them properly. Two of the three hid real bugs.

| Where | Found | Fix |
|-------|-------|-----|
| System panel's list of systems (⌄) | It opened 1 pixel wide: its maximum size was set as (0, 480), and a 0 width caps rather than lifts. Players could never use it. | A real maximum (512 × 480 UI units); a test checks it opens wide enough to read. |
| Production: adding where it can't be built | Add did nothing and said nothing (Scout at a planet without a shipyard). | A note under the stockpile line says the item can't be built there now, and to pick another place or look under Unavailable; any refused change says so. It clears once an order goes through (test added). |
| Production queue item menu | Fine: move, duplicate, rally, show where, Pedia. | — |
| Off-screen pointers | Labels of two targets near the same edge overlapped. | A label that would cover another moves inward from the edge (test added). |

# Themes, small windows and the keyboard

The bot played the same screen tour in the high-contrast theme and in a 1024×640 window. It then walked every menu, dialog and screen with Tab, logging where focus went.

| Where | Found | Fix |
|-------|-------|-----|
| High contrast | Nothing broken. | — |
| Galaxy setup, Game rules step, at 1024 px | The rule-category tabs would not shrink, so the screen grew to 1263 px and Start game went off screen. | The categories scroll with arrows when they don't fit. |
| Title, at 640 px high | The menu column ran 55 px past the bottom and over the website link. | Below 760 px the logo and the gaps shrink; the column stops above the link. |
| Screens | Opening a screen left the focus behind (or nowhere), so Tab did nothing or walked the hidden map. | A screen takes the focus as it opens. Tab goes through its controls in order, then the top bar, never the map behind it. |
| Game menu and dialogs | Tab left them for the top-bar buttons hidden under the dimmed layer. | They keep the focus: Tab and Shift+Tab wrap inside. |
| Nothing focused | Tab did nothing. | Tab starts at the dialog on top, else the first control. |
| Sliders and links | Godot's faint default focus ring. | The theme's focus ring, as on every other control. |

Tests cover the screen focus, the menu and dialog wrapping both ways, and Tab staying off the map.

# Debugging

Five bots played 30 turns each (newcomer, warlord, economist, explorer and auto end turn; about 150 turns in all), and the test suite's log was combed for anything printed, not just failures.

**Fixed**
- The new deferred focus calls captured screens that tests could free first ("Lambda capture … was freed", four times a run). They now look the screen up when they run.
- A screen could try to grab focus after leaving the tree. The off-screen pointers measured a negative area in a tiny window ("Rect2 size is negative"). Both are guarded.
- An integration check crashed on an empty panel instead of failing cleanly.

The suite now runs with no errors in its log, beyond the engine's usual leak report at exit.

**Investigated, not bugs**
- In the long games: no script errors, engine errors or crashes. The only warnings are the container's missing audio device and vsync.
- "Right-click didn't send the colony ship": the bot right-clicked systems that sat under the side panels. With the target in clear map, the order goes through, as a dedicated check showed.
- "Double-clicking a research row didn't queue it" (turn 1 only): the bot clicks while the screen is still opening. A real double-click on a tech card queues it.
- The 18 anchor warnings in the tests come from tests sizing the game before adding it to the tree.

# Resolutions, settings, audio and the start menu

## Resolutions and UI scale

| Found | Fix |
|-------|-----|
| "Automatic" UI scale came only from the display's DPI. Linux and many monitors report 96, so a 4K screen got a tiny 100% interface. | Automatic also follows the window's resolution: 100% at 1920×1080, 135% at 2560×1440, 200% at 4K. It still never leaves less than 1280×720 of room. |
| A manual scale too large for the window (200% at 1280×800) left a 640×400 layout. | A manual scale is capped to what fits; the Options list greys out steps too large for the window and says why. |
| The window could be dragged smaller than the layouts support. | It can't go below 1024×640. |
| A window that fits a scale exactly (2560×1600 at 200%) got 195%: 2.0 / 0.05 is 39.999… in floating point. | The cap allows for the rounding (test added). |
| There was no way to pick a window size, frame-rate limit or vsync, and nothing slowed the game in the background. The original client has several of these options. | A Display page (below), using the original client's option names where they exist. |

## Settings

| Found | Fix |
|-------|-----|
| Changes applied at once but reached the config file only on Save, so leaving Options without Save lost them at the next start. | Every change is saved as it is made; the Save button is gone, and the header says "Saved.". |
| Interface and Sound sat in a fixed left column beside three tabs. On short or wide windows the column was cramped or stretched. | One column of six pages: **Display**, **Interface**, **Sound**, **Gameplay**, **Keyboard shortcuts**, **Advanced**. Each setting has its name, a line saying what it does, and its control. Content is capped at 960 px and centred on wide windows. |
| The **Display** page didn't exist. | Fullscreen; window size (the sizes that fit the screen, greyed out in fullscreen); screen (with more than one); UI scale (showing the automatic value, e.g. "Automatic (135%)"); vertical sync; a frame-rate limit (30, 60, 120, 144 or none); slowing down in the background; an FPS counter. |
| "Reduce motion" was described as "Turn off UI animations in the Godot client." | "Show changes at once, without sliding, fading or counting." |

## Audio

| Found | Fix |
|-------|-----|
| Volumes changed only when the slider was let go, and showed no value. | Volumes change as the slider moves and show a percentage; they are saved when it is let go. |
| The Sounds slider gave no idea of how loud the sounds would be. | Letting go plays a click at the new volume. |
| There was no overall volume. | A master volume (`audio.master.volume`), on the Master bus. |
| Music started at full volume and stopped dead. | It fades in and out over a second and a half. |

## Start menu

| Found | Fix |
|-------|-----|
| The mouse and the keyboard could light two entries at once. | Pointing at an entry focuses it, so one entry is lit and its description shows. |
| Load Game opened an empty list when there were no saves. | It is greyed out, with "No saved games yet" as its tooltip, until there is a save. |

The bot played its tour at 1366×768, 2560×1440, 3840×2160 and 2560×1080 (ultrawide): no errors and no controls off screen. At 4K automatic scale picks 200%, giving the same layout as 1080p; the ultrawide's research grid takes five columns. Along the way:
- The bot sent its clicks in logical coordinates where Godot expects window pixels, so it missed at any scale but 100%.
- The visual tests now hide GUT's own panel while capturing, since it can show at the edges after a scale change.

## Battles, the Pedia's kinds, designing, government, objects and the feed

The bot played until its first battle (turn 16, a scout lost at Thrax). It then went through:
- the combat report: the whole battle, bout 1, and scrolled to the log;
- one Pedia article of each of the 13 kinds;
- designing a ship from a hull and a weapon, then creating it;
- adopting a policy by drag and drop;
- the objects list under each of its four groupings;
- the feed's filter menu and an entry's menu.

It then loaded a turn-40 save to check the fixes.

| Found | Fix |
|-------|-----|
| After Create design, the designer was 1388 px wide in a 1280 px window: the header's status ("Created Deep Lancer. It can be built from the production screen.") would not wrap, so the parts column was pushed off screen. The same header is on 13 screens; Government's was 20 px too wide in its golden image. | A header's info line takes the spare width and wraps, right-aligned. |
| A combat in the list cut a long system name short, and the full name was not available. | The card's tooltip gives the system, the turn and the losses. |
| "Whole combat" was greyed out with no reason when the whole combat was already shown. | Its tooltip says so. |
| Government listed policies by name, so a greyed "no free slot" policy could come before ones you could adopt. | Policies you can adopt now come first, then the others, each group by name. |
| An empire's Pedia article had two rows called "Planets": a count, then the list. Slot counts read "1.00". All 50 species were listed with their opinion, most of them 0. | The planet list's caption counts it ("Planets (6)"), as any list of more than three links does. Whole numbers show without decimals. Only species with an opinion are listed, fondest first. |

Checked and left alone:
- Opening the Pedia puts keyboard focus on its first kind ("Technology"), as every screen focuses its first control. Starting in the search field instead would make Esc leave the field rather than close the screen.
- The bot's own policy drop asked for a slot that didn't exist: it chose "adoptable" without checking for a free slot. The screen showed "no free slot" and kept Adopt greyed out.

## Debug round: a long game, frame times, screen times and leaks

The bot can now report each turn's frame count, average and worst frame time, memory, object and node counts, stray (orphan) nodes, and any frame over 250 ms with the screen it was on (`PERF=1`). It played 100 turns as the economist. An AI took its capital at turn 100: the Defeat screen came up with the right summary ("Turn 100 · 0 planets · 0 ships · population 0.0") and Keep watching worked.

Over the 100 turns (software rendering under Xvfb, so absolute times are slow; the trend is what counts):
- Memory went from 107 MB at turn 2 to 117 MB, nodes from 1,666 to 2,371 and objects from 5,887 to 7,767, in step with what the empire knew of the galaxy.
- The average frame time held flat at 90–118 ms.
- The only frame spikes were turn arrival (250–480 ms) and opening production (260–390 ms).
- No stray nodes.
- No script errors or warnings, apart from the headless machine's lack of audio and vsync.

The bot then timed each screen's open and refresh three times on a turn-40 save:

| Screen | Before | After | Cause |
|--------|--------|-------|-------|
| Design | 170 ms every time | 60 ms | Symbols on buttons that neither UI font has ("⋯", "✕", "▲", "↺", "✓") made Godot search the system's fonts every time a button with one was shaped: about 2 ms a button, 40 rows × 2 buttons. DejaVu Sans (already shipped) is now the fonts' last fallback, so these never reach the system search. |
| Production | 57 ms | 25 ms | Each queue row's locate button ("⌖", which no shipped font has) did the same before it became an icon. `ScreenKit.small_button` now swaps a glyph for its icon before the button enters the tree. |
| Research | 55 ms | 35 ms | The same symbols. |
| Government | 22 ms | 17 ms | The same symbols. |
| Objects, Combat, Empires, Pedia | 1–15 ms | unchanged | |

Design rows' "⋯" menus are also filled only when opened, like production's.

Leaks:
- **Fixed:** selecting a system left one or two stray nodes per planet behind on every refresh: each planet row built a box for its output chips and one for its actions, and dropped them unfreed when they had nothing in them. Nine strays per refresh of the capital's panel, all game long. A new test refreshes a system with such planets and checks that nothing is left behind.
- **Not a leak:** the test suite's remaining orphans (three, in the audio and tooltip tests) are the tests' own nodes. FleetPanel and the map view, built and freed alone, leave nothing.

Not bugs:
- The bot's "Evacuate Planet didn't queue" was the confirmation the game asks for before a destructive item.
- "A research row didn't queue" was a double-click while the screen was still opening, as before.

## Menus and saving / loading

The bot loaded a turn-40 game and then:
- opened the game menu and saved under a new name;
- saved again under the same name typed in, picked an existing save to save over, and saved under the names "../weird:name/.sav" and "with extension.sav";
- opened Load, sorted it, picked a save and asked to delete it, then moved through the list with the arrow keys;
- asked to quit to the title, then loaded its own save from inside the game;
- went back to the title, with its Continue line and its Load screen.

A separate script loaded a save from inside a game twice (turn 40 to 25, and turn 25 to 40, from a save this client made) to check that loading during a game lands in the chosen game. It does: the bot's earlier turn-1 result was its own click on a scrolled-away card.

| Found | Fix |
|-------|-----|
| The loading screen's tip showed markup: "<encyclopedia OUTPOSTS_TITLE>Outpost</encyclopedia> … <metertype METER_SUPPLY>…". A tip's links were replaced by the names they stand for, and those names hold markup of their own. | Tips are plain text. A test reads every tip. |
| Typing the name of an existing save and pressing Save replaced it without a word. Only picking its card said "Saving will replace this save". | Typing an existing name picks its card and says so. Saving over a save, typed or picked, asks first ("Replace the save Audit save? This can't be undone.", with Cancel focused). |
| A name typed with its extension was saved as "name.sav.sav"; "../weird:name/.sav" became ".._weird_name_.sav.sav". | A typed ".sav" (or ".mps") is dropped before saving. The screen works out the file name the same way the save code does, so the name it checks for is the name that gets written. |
| Loading another game from inside a game ended the running one at once, though Quit to title asks first. | It asks the same question and says when the game was last saved. |
| Cancelling a dialog (Delete's, say) left nothing focused: the arrow keys did nothing until a click. | Dialogs give the focus back to what had it. |
| Times read "2026-11-17 01:47" even for a save made a minute ago. | "today 01:47" and "yesterday 23:41", then the date. The same in the quit confirmation ("Last saved on turn 40, today 02:02.") and on the title's Continue line, which now says when as well ("Terran Imperium · Turn 40 · today 02:02"). |
| Autosave cards showed their generated file name ("Autosave · FreeOrion_Human_Player_Terran_0002_20261117_014259.sav · …"). With an autosave a turn, they pushed named saves down the list. | "Autosave · today 02:01", with the file name in the tooltip (every card's tooltip starts with its file). An **Autosaves** toggle in the Load screen's header hides them; it only shows when there are autosaves. |
| A save could only be loaded by picking it and then pressing Load. | A double click loads it (or, when saving, saves over it, after asking). |

Checked and fine:
- Saving closes the screen with "Saved Audit save.sav.".
- The game menu's buttons, sort orders, the delete confirmation, the empty Load state and the multiplayer server listing were already in order.

## Galaxy setup and the multiplayer lobby

The bot went through galaxy setup:
- each step;
- three of the rule categories;
- the largest and smallest galaxies (5,000 systems with 40 AIs; 10 systems alone);
- blank names and a 70-character empire name;
- Tab from the player name.

Then it hosted a multiplayer game and in the lobby:
- added AI players, once and then three times quickly;
- chatted and changed the galaxy size;
- switched to a loaded game and picked a save;
- switched back, and shrank the window to 1024×640, the smallest it can be.

| Found | Fix |
|-------|-----|
| With both names blank, Start game was ready to go, and the identity card showed a flag with no name. | Start is greyed out with "Type a player name and an empire name first (Empire step)"; the card says "Unnamed empire", faintly. |
| The Empire and Galaxy steps' fields started at different x (each grid sized its own labels), so the form jumped sideways between steps. | Both steps' labels take the width of the widest. |
| A 10-system galaxy's preview drew 240 stars, as many as a 60-system one. | Four stars a system, at least 40. |
| Three quick clicks on "+ Add AI" added one AI (named AI_4: the server had numbered the lost ones). Each edit started from the lobby the server last sent, so an edit made before it answered dropped the one before. | Edits build on the last one sent until the server sends the lobby back. |
| "Unique names and colors required" stood under the players even when every name and colour was unique, in the same grey as everything else. | "All set: the game starts once every player is ready." When something is wrong it says what, in the warning colour: "Two empires are called Peace: each needs its own name.", "Unity and Region have the same colour: each needs its own.", "Bob's empire needs a name." |
| In a loaded game the condition read "Not enough human players" (the server's words) when the player had simply not picked their empire. | "Pick the saved empire you will play, next to your name." A greyed-out Start says the same in its tooltip, and greyed-out empire pickers say why. |
| Picking a save in the lobby widened it to 1376 px in a 1280 px window: the picker sized itself to the save's path ("auto/FreeOrion_Human_Player_Aristocracy_0002_20261115_234335.mps"). | The picker and the label above it cut the name short; the tooltip has it. |
| At 1024×640 the lobby needed 1114 px: player rows had fixed widths (name 140, species 170). | Narrower minimums. The spare width on bigger windows goes to names and species as well as empire names, so at 1280 every name shows in full, and at 1024 the longest are cut short with a tooltip. A test checks the lobby fits the smallest window, with a long save name too. |

## In-game screens at 1280 × 800 and at 1024 × 640

The bot loaded a turn-40 game and went through every in-game screen, panel and window at 1280 × 800 and at 1024 × 640, the smallest the window can be.

| Found | Fix |
|-------|-----|
| At 1024 × 640 the game drew at 100% on a 1024-px-wide screen, though its layouts need at least 1280 (the top bar alone 1200). Everything ran off the right edge: End turn and Menu were out of reach, and the minimap was cut in half. The bot's turn never ended. The automatic scale had a floor of 100%, so it never shrank below it. | A window smaller than the layouts draws them smaller, down to 75%: 80% at 1024 × 640, a logical 1280 × 800. The same cap applies to a chosen scale. Every screen then lays out as at 1280; the tour found nothing off screen. |
| A planet's Pedia article listed every meter, "Population: 0.00" through "Troops: 0.00": eight lines of zeros for an unowned planet. It had no picture, though every other kind of article has one. | Meters at 0 are left out, numbers have no needless decimals, and the article shows the planet as the map's panels draw it: its surface, atmosphere and star light. |
| A fleet between systems with no next stop had a blank Location in the objects list. | "Deep space". |

Checked and fine at both sizes: production, research (list and tree), government, design, objects (each tab), combat, empires (both tabs), the Pedia's tech, species, planet and empire articles, the map with the system, planet, fleet and ship panels, the Messages window, the game menu and dialogs.

### Debugging after the in-game pass

- **An 80-turn warlord game at 1024 × 640** (now drawn at 80%, with fleets fighting from turn 20 on): memory went from 125 to 128 MB and objects stayed around 9,500, nodes around 3,000, with no stray nodes. There were no script errors or warnings beyond the headless machine's audio and vsync. The only "bug" the bot reported was its own turn-1 double click while the research screen was still opening, as before.
- **Leaks at exit:** the bot's logs end with "ObjectDB instances leaked at exit". A verbose run that loads a game and leaves with the game menu's Exit, as a player does, leaks nothing; the warning comes from the bot stopping the engine mid-game, which no player can do.
- **Frame time at turn arrival:** the frame a turn arrives on took 300–640 ms, growing as the galaxy fills. Timing each turn listener on a turn-40 save, all of them together take under 15 ms. The frame after them is about 65 ms longer than a quiet one, and a map refresh adds nothing measurable. The rest is the client unpacking the server's turn update (C++), which grows with what the empire knows. No UI change helps there.

## Combat, research, diplomacy, settings and sound, with an 80-turn war

The bot loaded the warlord's turn-81 game (21 ships, at war with all five AIs) and went through:
- **combat:** reports with real battles, a bout, the shots, the log scrolled to its end, the oldest battle, and the summary options;
- **research:** each list filter and category, search with and without matches, each sort, the category and status menus, and the tree;
- **diplomacy:** proposing peace, then a turn later;
- **settings:** every options page, and the Advanced search with and without a match;
- **sound:** clicks, music and the new-turn chime.

| Found | Fix |
|-------|-----|
| The tech tree opened with a third of the view empty. It centred the first queued tech even when that left the view's left side beyond the tree's edge. And every column was stacked from the top, so beside research that is under way (row 18 or so) the 14 root techs' column had nothing. | Centring keeps the tree's edge at the view's edge. Each column is centred on the tallest, so a short column sits beside the middle of the next, where its links go. The tree now fills the view, the researched roots beside the frontier. |
| "Sent. Other empires answer as their turn is processed." still stood over the empires a turn later, when they had answered. | It clears once the turn has passed. |
| Gameplay and Advanced options were checkboxes while Display, Interface and Sound used switches. | Switches throughout. |
| The Advanced page's search, finding nothing, said "No articles found.", the Pedia's words. Searching "volume" there finds nothing because sound has its own page. | "No advanced setting matches "volume". Display, interface, sound and gameplay settings are on their own pages." |
| The master volume had no line saying what it does, unlike Music and Sounds below it. | "Everything the game plays, music and sounds together." |
| The game ships focus sounds (industry, research, farm, mining, balanced) that nothing played. | Changing a planet's focus plays its sound; foci without one get the balanced one. |

Checked and fine:
- **Combat:** battle cards, the hero line ("DEFEAT", "NO LOSSES"), the forces, the bars and line chart, the replay and the shot detail. A ship the player can't identify is called "Ship", in the forces and in the log alike: that is the game's own name for it (the original client shows the same).
- **Research:** the list's filters, search, sorting and menus.
- **Diplomacy:** a proposal turns its button into "Withdraw proposal" and the line into "You proposed peace". The AIs here left the proposals unanswered, which is theirs to do.
- **Settings:** every page lays out cleanly.
- **Sound:** clicks, opening and closing screens, and the new-turn chime all play; the music plays throughout.

## Graphics

The bot loaded a turn-40 game at 1280 × 800 and at 2560 × 1600 (133% automatic scale) and captured:
- the galaxy framed whole, then at zooms 0.5, 1, 2, 4 and 8 and at both limits;
- each map mode (political, supply, detection, resources, threat);
- the system, planet, fleet and ship panels;
- the designer, research, the Pedia's species, hull and tech articles, and the title screen.

Crops at native size checked icon and text sharpness at 200%.

| Found | Fix |
|-------|-----|
| The planet panel drew its planet as an oval, taller than wide, at every size. The sphere filled its view, which the panel row stretched taller than its width. | The sphere is drawn in the view's centred square, so a stretched view keeps it round. A test checks the square for tall and wide views. |

Checked and left as they are:
- **Scanlines** over fields out of sight are the original client's sign for a field not currently seen.
- **An orange sliver** inside a blue outline is a gap in the empire's supply range, the nebula showing untinted through it.
- **Zooming out** stops at half the framed galaxy, by design: room to see past its edges.
- **Zooming all the way in** fills the view with a blurred field texture: the field's art is meant for the system scale, not the planets'.
- **Sharpness:** stars, lanes, supply and detection ranges, orbits, labels, map modes and their captions, hull art, part and tech icons, species portraits and the top bar's icons are all clean at both sizes; at 200% the UI icons are drawn at the UI scale and are sharp.
- **Robotic Hull's "Where it can be built"** shows the content's raw condition text ("[ that is a Planet, and that belongs to source's owner empire … ]"): the game's own description, as the original client shows it.

### Graphics fixes: fields up close, holes in supply ranges

| Found | Fix |
|-------|-----|
| Zoomed in, a field (nebula, storm, cloud) turned into smooth blurred blobs that filled the screen: its painted art, soft to begin with, magnified several times. Hiding the map's layers one at a time showed the field layer drew them. | Fields have a shader (`map/shaders/field.gdshader`, with `magnified_detail.gdshaderinc`). It measures how far each pixel's art is magnified from the change of texture coordinates across the screen, so one material serves fields of every size. From 1.2× magnification, fine noise grows in, in the art's own space: its octaves step with the magnification in powers of two and blend across each step, so the grain stays 1 to 24 screen pixels however close the zoom and holds still while zooming. The field also fades by up to 30%, so at system scale it is a backdrop. Zoomed out, nothing changes; the golden images are untouched. |
| A thin orange sliver, outlined in the empire's colour, inside its supply range: a gap where the disks round its supplied systems didn't quite meet, showing the nebula behind untinted. | `MapDetails.supply_holes` fills such holes once per supply update. Each empire's supplied systems are triangulated. A side counts as a gap only when its two disks don't touch and no third disk covers the space between them. Triangles that open space reaches through gaps from outside stay empty. So do holes larger than 2.5 disk radii, and holes where a system the empire doesn't supply would show. The rest are filled in the empire's colour, under the same border. Saurak δ, unsupplied but already under the disks, no longer keeps the hole beside it open. Eight tests cover rings, open space, big holes, systems in holes and two empires. |

### Minimap and cards

| Found | Fix |
|-------|-----|
| The minimap showed lanes, stars and the view, but not who holds what or which system is selected. Nothing said what it does. | Supplied systems get a halo in the supplying empire's colour, the selected system a ring in the accent, and the minimap a tooltip ("The whole galaxy: click or drag to move the map there. Halos show each empire's supply."). |
| The research queue's timeline line ran through each card's turn number ("4│5"). | The line breaks around the number. |
| Production queue cards had no category band, though the same items in the catalogue beside them do (yellow buildings, blue ships). | They carry the catalogue's band. |

## Mechanics, systems and gameplay, through play

Four games were played through the UI by the bot:
- a warlord, 80 turns at 1024 × 640;
- an economist, 100 turns;
- a newcomer who follows the game's own prompts, 40 turns;
- an explorer, 30 turns.

Each notes what it can't do or finds awkward. Every note was then checked on its own with a script against a real save.

| Found | Fix |
|-------|-----|
| The newcomer ended 40 turns with empty production and research queues and heard about it twice: once a player ended a turn past a reminder, it stayed silent until the problem was solved, however long that took. | A reminder ended past comes back after five turns (`TurnReadiness.REMIND_TURNS`) if the problem still stands. The top bar's unspent-points warning was already there all along. |
| A planet too unhappy to grow (stability 5 or less: no industry or research growth, no settlers) said so only in its own planet panel. (The limit and the effect were wrong: see "The meters' articles".) One of these was the capital of a 40-turn game. | The end-of-turn check names it ("Saurak γ I is very unhappy …", or "3 planets are very unhappy, among them …") and opens its system. |
| Influence could fall towards zero, where every planet's stability drops, with nothing but the top bar's figure to show it. | When it will run out within ten turns: "Influence falls by 3.0 a turn and runs out in 4 turns; then every planet's stability drops. Put a planet on influence focus or drop a policy." It opens Government. |
| A bright empire colour washed the whole map: orange or yellow territory at the same opacity as a dark blue one, so near home everything sat in a brown-orange haze. | The territory fill is scaled by the colour's brightness (the border is not), so every empire's range reads about as strongly. |

Checked and not bugs:
- **Research double-click on turn 1:** the bot reported "double-clicking a research row didn't queue it" in every game. A script double-clicking a real card, 12 frames after the screen opened and again later, queued it both times: the bot had picked a card already queued (its filter compared the wrong label). The bot now picks a card whose button says Add.
- **Production double-click:** the same check queues an item. Evacuate Planet asks for confirmation first, as it should.
- **Fleet moves:** "right-click didn't set the destination" happened where the bot had to pan to an off-screen target, and its click then went nowhere. Ordering every one of the explorer's fleets to its nearest free system on the final save raised no problem; refused moves say why (`MoveOrders.move_refusal_text`).

## Regression sweep

Four personas were run against the turn-40 save after the recent passes:
- ux, at 1024 × 640 and 80 % scale;
- widgets;
- keys;
- tour.

| Found | Fix |
|-------|-----|
| On a screen's first visit its tip sat in the bottom right corner, over the catalogue's Add buttons: on Production the tip covered the last three rows, and double-clicking Outpost Ship there hit the tip instead. The earlier "production double-click works" check had turned tips off, so it missed this. | A screen's tip takes the spot that covers the least of the screen's buttons, fields and lists (`HintCoach.quiet_corner`, `busy_rects`). It ignores rows scrolled out of view, scroll bars, and the empty part of a table below its last row. It stays inside the screen, never over the top bar, and tries the corners first (bottom right on a tie). It leaves the corners only when a spot further in is clearly emptier, as on Design, where it now sits over the hull picture's title rather than the hull list it tells the player to use. It is placed once the screen has slid in and laid out, and stays hidden until then: a see-through card would still take clicks. Production, Research and Government now put it over the queue side, Objects below the table's rows. |

Checked and not bugs:
- **Tab from in-game Options reaches the top bar:** in-game Options is an overlay below the top bar, not a modal, so Tab moves on to the bar's screen buttons, as it does from Production or Research.
- **The title splash 1–6 px off screen:** this is its slow drift, on purpose.
- **"The game has ended" in the tour run:** a debug script started alongside the run stopped its server.
- **Turn-1 production double-click, after the tip fix:** at the moment of the click, Research was open. One of the bot's own research steps had switched screens between picking the row and clicking it. On turns 3 and 4 and on the turn-40 save, the double-click queues the item.

## Lint, wording and a play check

The CI checks (gdformat, gdlint, theme literals), the GUT suite, the visual goldens (100%, de, 150%) and a scripted 8-turn game through every screen were run.

| Found | Fix |
|-------|-----|
| gdlint failed in CI, and had for weeks: TopBar had 22 public methods (20 allowed), two functions had more than 6 returns, and Research kept an unused variable. | `with_key` moved to `FOHotkeys`, `is_compact()` became the read-only `compact`, the two functions return once, the variable is gone. |
| The influence warning said "runs out in 0 turns" with influence already spent, and "in 1 turns" a turn before. | It says "runs out next turn", or that influence is used up and still falling (test added). |
| "1 fleets here", "Takes at least 1 turns", "Queued at 1 planets". | Singular forms. |
| On the Pedia, the first index entry takes the focus as the screen opens, and its focus ring had its top edge cut off by the list. | That list leaves room for the ring (`ScreenKit.scrolling(content, true)`). Other lists are unchanged: their first row isn't focused on opening, and the goldens stay as they are. |
| The galaxy map tests sized a full-screen view before adding it, so Godot warned 18 times and overrode the size. | The tests drop its anchors first. |

Checked and fine:
- **Placeholders:** every string the client fills in gets all its `%N%`.
- **"A policy costs influence once":** right for this game: `InfluenceQueue::Update` charges a policy only on the turn it is adopted.
- **Reminders come back:** in play, the turn-1 reminders (empty queues, idle colony ship, free policy slots) were ended past and came back on turn 6.
- **Script errors:** none in the 8-turn game or the suite.

## Panels, menus and full queues

A second driver opened the map's system, planet and fleet panels, filled the research and production queues, and went through every screen, the game menu, in-game options, save and load, and a species article. It ran at 1280 × 800 and at 1024 × 640 (80 %), and then for 25 turns. There were no script errors.

| Found | Fix |
|-------|-----|
| The system panel showed "Hegira" for Hegira β. The ◀ ⌄ ▶ buttons shared the name's row and left the name field about 90 px, and a field can't shorten its text with an ellipsis. The golden had recorded the cut name. The overflowing row also widened the panel past its designed 340 px. | The name shares its row only with ✕. The step buttons sit beside the subtitle, which shortens with an ellipsis and has the whole text as its tooltip. A test checks the layout (headless, the buttons are narrower than in game). The goldens are updated. |
| Bold and italic text showed in the regular face everywhere: the theme set no rich-text faces, and the bundled Roboto Bold was never used. | Rich text uses Roboto Bold (DejaVu Sans Bold for symbols) and slants the upright faces for italics, as Godot's theme does. A test checks the faces. |
| A Pedia article's link lists (a species' likes and dislikes) wrapped at the width of their longest name, about 200 px. Names paired up at random, and most of the row stayed empty. | The lists take the article's width. |
| A queue item that can no longer be built where it is ("CANNOT be produced here"), or a long rally point name, widened the production queue. That pushed the catalogue off the right edge, hiding its search field and Unavailable tab. | The detail line wraps, and the item's text keeps room for the usual line (test added). |
| On the research cards, "Queued" was wider than "Add", so neighbouring cards' info buttons didn't line up. | The button is as wide for both. |
| "Show frames per second" was the only option on its page without a description. | It has one. |

Checked and left:
- **Text at 80 %** has slightly uneven letter spacing. No setting fixed it: subpixel positioning, hinting, or the `canvas_items` stretch mode. Part of it may be the software renderer.
- **Government's first policy card at 1024 × 640** looked cut off at its top in a scaled-down view. At full size its edge is there.
- **The focus ring on the Pedia's first entry** stays while an article is read. That is the keyboard focus, not a selection.

## Keyboard walk in German and Russian

A third driver played in German and in Russian. On the title, setup, map, panels, every screen, each options page and the game menu, it pressed Tab 30 times and logged any control that took the focus off screen or hidden. There were no script errors.

| Found | Fix |
|-------|-----|
| Tab moved the focus past the bottom of a list without scrolling it, so the focused control couldn't be seen: the designer's "Your designs" rows, and "Propose peace" on the lower empire rows. | The screens' lists, the side panel column, the fleet panel's ships, the turn events and the production locations dialog scroll to the focused control. A second walk found nothing off screen (tests added). |

Checked and left:
- **Longer German and Russian text** fits: the setup, readiness dialog, panels, screens and options pages show no overlap, and cut text ends in an ellipsis.
- **Translations are missing.** Of the 1035 strings the client uses, 821 have no German entry, 677 no Russian, 692 no French and 843 no Spanish. They show in English, so these screens mix two languages. (All four done since: see the last sections.)

## Designing, ordering and reloading

A fourth driver made a ship design, queued it, sent fleets to a near and an unreachable system, saved, loaded the save back from the game menu, and played six turns with the design in the production queue. There were no script errors.

| Found | Fix |
|-------|-----|
| After Create, the designer didn't check the bench again. Create stayed enabled, a second press made the same design again, and the new design could be below the visible part of Your designs. | Creating checks the bench again, so it says the design is a duplicate. Your designs shows the player's own designs and scrolls to the new one (test added). |
| A design whose hull or parts aren't researched was "Created … It can be built from the production screen", but it isn't in that list. | It says it can be built once its hull and parts are researched (test added). |

Checked and fine:
- **Move orders:** a right-click on a reachable system sets the route and its ETA. An unreachable one is refused, and the fleet panel says why.
- **Save and load in a game:** the suggested name, the "Saved …" message, the warning about progress since the last save, and the reloaded game on the same turn.
- **The new design** is in the production list and can be queued; after six turns it was still being built.

## Forty turns, map modes and searches

A fifth driver adopted a policy, opened the research tree, searched the Pedia, listed fleets in Objects, went through each map mode, and played 40 turns, queuing outposts, scouts and techs. A scout was lost in combat on turn 36. There were no script errors.

| Found | Fix |
|-------|-----|
| Searching the Pedia for "armor" listed "Armor · Article" twice: the ship part class and the armour techs overview. Nothing told them apart. | Same-named results of one kind show their category ("Ship Part", "Ship Engineering") (test added). |
| By turn 30 the idle fleets at the home system made a column of markers about 200 px long, down over the lanes. | Fleets at one place stack in columns of four, each still picked on its own (test added). |

Checked and fine:
- **Map modes:** each mode shows its legend beside the mode picker.
- **The combat report** for the lost scout: the defeat, both sides' forces and losses, and the damage bars.
- **Pedia search with no match** says that no articles were found.
- **Late-game screens** (production, research, government, objects, empires) at turn 41 show no overflow.

Left as they are:
- **Fleet names** such as "Colony Fleet 6993" for new outpost ships come from the game's own fleet naming, not from this client.

## Title screens and keyboard shortcuts

A sixth driver went through the screens outside a game at 1024 × 640 and 1920 × 1080: title, galaxy setup, options, load, About, Pedia, multiplayer connect, and a hosted lobby, which it then left. It walked each with Tab. In a game it pressed every keyboard shortcut and noted what changed. There were no script errors, and Tab didn't move the focus off screen.

| Found | Fix |
|-------|-----|
| Ctrl+Tab, the map-mode key, did nothing on the map. With no control focused, Godot read it as Tab, gave a button the focus, and the key never reached the shortcuts. The existing test called the handler directly and missed it. | The map-mode key is taken before Godot's focus moves, while no screen is open. A test sends the key through the viewport, and fails without the fix. |

Checked and fine:
- **F1–F10** open their screens, and Escape closes them. On the map, Escape opens the game menu.
- **Zoom keys, Ctrl+H (home), system, fleet and idle-fleet stepping** move the view and select the system or fleet.
- **Typing in a field** (the objects filter, the message box) doesn't pan or zoom the map.

Not checked in play: the pan keys and the map-aid toggles (Ctrl+L, Alt+C, Ctrl+M, Ctrl+D). The driver could read no change from them. Panning reads held keys, which its injected events don't set. The map aids have unit tests. The pan keys had none, so one was added: a held key moves the view, but not while a text field has the focus.

## Settings changed in a game, and first-visit tips

A seventh driver switched to the high-contrast theme in a game, asked for a 150 % UI scale, and switched the language to German. After each change it opened every screen. A second run opened each screen with its first-visit tip and logged where the tip went. There were no script errors.

| Found | Fix |
|-------|-----|
| The ship designer's tip covered the screen's title ("Ship De…"). Every corner of that screen holds controls, so the tip went to the top middle, and titles didn't count as taken space. | Headings count, by the width of their words. A tip that still clips one moves just past it when that covers nothing more. The designer's title now shows in full, and the other screens' tips are where they were (tests added). |

Checked and left:
- **High contrast** applies to the top bar, every screen and the game menu at once.
- **150 % in a 1280 × 800 window** stays at 100 %. The scale is capped so the layouts fit, and the options list greys out the sizes that don't fit, with a tooltip saying why.
- **Language changed in a game:** the lists the screens rebuild switch language, but the top bar, screen titles and menu keep the old one until a restart. The options screen says so when the language changes. Re-translating every screen live would be a larger change.

## Acting through the panels

An eighth driver changed the capital's focus from the system panel. It box-selected the four starting fleets and merged them, opened a ship from the fleet, split the fleet by design, and renamed one. It asked where a Military Command can be built, chose "Show on map", queued it by clicking the home system, and grouped the Objects list by each choice. Every order went through, and there were no script errors.

| Found | Fix |
|-------|-----|
| After a focus change, the top bar and the research queue kept the old focus's totals. Switching the Research capital to Industry left research at 9.0 RP and the queued techs at 3 and 11 turns. Industry caught up only once something was queued. The client updated the planets' projected meters but not the empire's resource pools, which the original client also updates. | The pools update with the meters. The top bar shows 6.0 RP at once, and the techs show 4 and 16 turns. The integration test checks the research total follows a focus change and returns with it, and it fails without the fix. |
| The map's first-visit tip sat over the banner that box selection and production placement show, so Merge into one, Clear and Done were hidden. Moving the tip below the banner put it over the systems to click. | While the banner shows, a map tip hides. It isn't dismissed, and it comes back when the banner goes (test added). |

Checked and fine:
- **Focus change:** the planet line and its picker update at once.
- **Merge and split:** the system panel's fleet count and the fleet panel follow, and the split fleets get the game's names.
- **"Show on map":** the system that can build is ringed, the banner counts what is queued, and Done ends placing.

Left as it is:
- **The placing banner** with a long item name and "1 queued" is wide enough to run a few pixels under the system panel's edge at 1280 × 800.

## Editing queues, diplomacy, the feed and the Pedia

A ninth driver edited both queues. In production it moved an item up, paused it and removed it. In research it moved techs up and down and removed one. It proposed peace to an AI, then withdrew the proposal. It opened notification links, filtered the feed, and walked the Pedia back and forward.

| Found | Fix |
|-------|-----|
| The research queue's ▼ did nothing. The engine places a tech before the one now at the given index, so asking for the next index left it where it was. Production corrects for this in its extension, but research didn't. | ▼ aims one further on, and `ResearchSource.move` states the convention. In game the first two techs swap. A unit test checks the index asked for, and it fails without the fix. |

Checked and fine:
- **Production edits:** a removed item shows "Removed this turn" with Restore, and pausing is shown on the row.
- **Research to the front and drag and drop** already use the "before this tech" convention.
- **Diplomacy:** proposing peace shows "At war · You proposed peace" and the button becomes Withdraw proposal.
- **Feed and Pedia:** links open the article, the filter menu hides and shows kinds, and Back is disabled at the first article.

## Government, the tech tree and the empires list

A tenth driver adopted Centralization from the government screen, read the top bar, opened the empires list, and reverted. A second one used the research tree with the mouse: it clicked a card, double-clicked it, right-clicked it and zoomed with the wheel.

| Found | Fix |
|-------|-----|
| After adopting a policy, the top bar's influence stayed at +3.0 a turn while the government screen was open. It changed to -10.0 only on going back to the map, though the bar is in view over the screen. | The screen says when it refreshes, and the shell updates the bar then. The chip reads -10.0 at once, and +3.0 again after Revert. A unit test checks the signal and its connection. |
| A blocked policy said "needs prerequisites or excluded" without saying which. Colonization, excluded by Centralization, showed only that. Military policies said "no free slot" though the category has no slots yet. | The row names what is in the way, for example "excluded by Centralization" or "needs Propaganda adopted first". A category without slots says "no slot for it yet". The game passes exclusions as a PackedStringArray, which has no `map()`, so the first try gave an empty reason in game while the tests passed. The fake source now passes the same type, and the test fails without the fix. |
| The tree's −, fit and + buttons were drawn over the cards, and the minus sign struck through a card's turn count. | They sit on an overlay panel, like the overview in the other corner. |

Checked and fine:
- **Revert** undoes the adoption, and the influence line and top bar follow.
- **Tree:** a click selects and shows the details, a double-click queues, and a right-click offers top, bottom, remove and Pedia. The wheel zooms around the pointer.
- **Queue rail:** the number under a queued tech's dot is the turn it finishes on, with a tooltip saying so.
- **Empires list:** each AI shows its stance, "Show on map" and "Propose peace".

Left as it is:
- **Tree and keyboard:** the tree takes focus only by click and can't be walked with the keyboard. The list view offers the same actions from the keyboard.

## Influence: what the top bar's figure is made of

Drivers read the influence chip before and after adopting a policy, checked whether a pending annexation reaches it, and clicked the industry chip while PP were going unspent. To find a planet to annex, one played 56 turns.

| Found | Fix |
|-------|-----|
| Adopting Centralization turns the chip from +3.0 to -10.0, but its tooltip gave only the stockpile and the change, not the reason. The original client's tooltip splits it into income and spending. | The tooltip adds this turn's income, and, when something is spent, what adopting policies and annexing planets costs: "+3.0 IP income this turn, less 13.0 IP for adopting policies and annexing planets". With nothing spent it gives the income alone. |
| No test checked that a falling stockpile is coloured red. A slip while making the change above removed the colour, and the tests still passed. | A unit test checks the colour. |

Checked and fine:
- **Industry chip with unspent PP:** a click selects the system wasting them and opens the production screen, which builds there, as in the original client.
- **Block reasons at 1024 × 640:** the longer reasons from the last pass, such as "excluded by Centralization", fit without widening the screen.

Left as it is:
- **Annexing and the projection:** the influence projection counts pending annexations only when it is recomputed. The government screen recomputes it after each order, but an annex order doesn't, and the original client doesn't either. This couldn't be checked: with an idle player no native planet came within supply in 56 turns, so all three stayed "restricted".

## The end-turn check, and the guides' titles

A driver adopted Centralization on turn 1, read the end-turn reminders, and ended four turns while noting the influence each time. A second opened the reminder dialog, then the Greetings article the first turn event links to, then the Pedia's list of articles.

| Found | Fix |
|-------|-----|
| Right after adopting Centralization, the end-turn check warned "Influence falls by 10.0 a turn and runs out in 2 turns". The 13 IP are paid on the turn of adoption only: the stockpile then went 10, 13, 16, 19. The check had taken next turn's change as the rate. | The check projects with the income, after this turn's one-off spending (adoptions and annexations). The false warning is gone in game, and the existing cases give the same answers. A test covers an adoption, and an adoption that does bring the end closer. |
| A new player's first turn event began "\*\*Greetings\*\*" and asked them to click on the word "\*\*Greetings\*\*". The Pedia showed "\*\*Greetings\*\*", "\*\*Quick Start Guide\*\*", "\*Interface\*" and "Category \*\*Guides\*\*". The stringtables wrap these titles in asterisks so they head the index, in every language. The original client shows them as they are too. | Rich text unwraps "\*\*" pairs, which the stringtables use only for these titles, and a link's label loses single asterisks as well. The Pedia shows titles, facts, links and its list the same way. Sorting still uses the asterisks, so the guides stay first (tests added). |

Checked and fine:
- **Reminder dialog:** five reminders fit at 1280 × 800 and at 1024 × 640, since the UI is laid out at 1280 × 800 and scaled. Each is a link, and "End turn anyway" and "Back to the game" are there.
- **Reminders after an adoption:** "free Social policy slot" goes away once the 7 IP left can't pay for any Social policy.

Left as it is:
- **The Greetings article** still says the Pedia opens from "the purple icon … in the upper right" and is navigated by "the arrows in the lower right corner". That describes the original client. The text is shared game data used by both clients, so it is not changed here.

## Raw markup sweep: every Pedia article and 20 turns of events

A driver converted every Pedia article (938: title, text, facts and requirements) and every turn event over 20 turns the way the client shows them. It looked for leftovers: "[[…]]" references, "%1%" placeholders, stray tags, "\*\*", and "ERROR".

| Found | Fix |
|-------|-----|
| 76 specials' articles began "ERROR: …", for example "ERROR: An old abandoned colony…". A special's description comes already translated, with its effects' descriptions added, and the article looked it up again as a stringtable key. Full-text search did the same, so searching "error" matched every special. | Specials' text is used as it comes, as the original client does. 76 of the 79 "ERROR" texts are gone. The integration test checks that article text isn't such a lookup, and fails without the fix. |

Checked and fine:
- **Turn events:** 20 turns of them showed no leftover markup.
- **"<" and "->" in articles** are prose ("Uninhabitable < Hostile < Poor", "Completed PP -> Projected next turn"), not tags.

Left as it is (gaps in the game data, shown the same way by the original client):
- **`UNSTEALTHED_STEALTH_SPECIAL`**, an internal stealth mechanic, has no name or description in any stringtable, so its article reads "ERROR: UNSTEALTHED_STEALTH_SPECIAL".
- **`DESC_VAR_NEXTBESTPLANETTYPE`** is missing, so the requirements of BLD_TERRAFORM_BEST end in "ERROR: DESC_VAR_NEXTBESTPLANETTYPE".

## Raw keys in the interface, and translations' placeholders

A driver opened every screen and every tab on it, the system, planet, fleet and ship panels, the research tree, the menu and the end-turn dialog, after three turns. It read every label, button, rich text (as shown), tooltip, placeholder, tab title, option and menu item, and looked for raw stringtable keys (`SOME_KEY`) and unfilled "%1%". It ran again looking for broken numbers ("-0.0", "nan", "inf", exponents), then checked the tooltips of all 206 techs and 52 policies. A script then compared every translation's placeholders with the English text's.

| Found | Fix |
|-------|-----|
| Fifteen translated texts the client shows had placeholders that had fallen behind the English text. The turn counter in Dutch and Swedish had no "%1%", so the top bar read "Beurt" or "Drag" with no number. Colonize (Czech, Danish, Italian, Dutch, Polish, Swedish) and Invade (German, Italian) dropped the planet's capacity or defending troops. The meter breakdown's special and species lines (Spanish, Finnish, Dutch, Swedish) named the planet where English names the special or species. | The placeholders were brought in line, and the translated words kept. CI's stringtable check still passes. |
| `en.txt` failed the stringtable format check that CI runs, over one doubled blank line. It predates this branch. | Removed. |

Checked and fine:
- **Interface text:** no raw keys or unfilled placeholders on any screen, tab, panel or menu. The one hit was a rule name, `RULE_ENABLE_SUPER_TESTER`, in a debug-only building's requirements, which is game data.
- **Numbers:** no "-0.0", "nan", "inf" or exponent notation anywhere, nor in any tech or policy tooltip.
- **German, Russian, French and Spanish:** after the German fix, no placeholder mismatches in text this client shows.

Left as it is:
- **36 placeholder mismatches** remain in text this client doesn't show, across eleven languages: condition descriptions, Spanish list formats, French combat log lines, and others. They need translators. A placeholder comparison in `check/st-tool.py check` would list them and stop new ones, but as an error it would fail CI on these at once, so it is left for a separate change.
- **Running `st-tool.py format` on translations** rewrites thousands of their lines, comments included, so translations were edited line by line. CI formats only `en.txt`.

## A growing empire: settling, and a translation checked in play

Earlier checks of colonising and annexing stalled because an idle player never grows. A driver played 80 turns as a modest empire: it kept research and outpost ships queued, adopted Propaganda and Planetary Infrastructure, sent scouts exploring, and settled wherever its fleets' places-to-settle lists pointed. It reached 11 planets. A second driver switched the language to Dutch and read the top bar.

| Found | Fix |
|-------|-----|
| The places-to-settle list offered asteroid fields that the empire saw only in outline, too stealthy for its detection strength ("obscured from sensors… never thoroughly scanned"). Settling needs a scan, so the order was refused every turn: from turn 61 two outpost fleets were refused at two such fields for ten turns. In the final save the top target of one fleet was such a field. | A planet whose system is seen in detail, but which is itself only outlined, is left out. On the final save that fleet's list drops the field and offers planets it can settle. Planets out of range now still count, as before, since they are scanned when a ship arrives. A first try, "only planets ever scanned", emptied lists that early colonies are settled from, and was dropped. |

Checked and fine:
- **Dutch turn counter:** after last pass's fix the top bar reads "Beurt 1".
- **Turn 1 colony ship:** nothing in reach is known yet, before and after the change. The fleet panel says so ("No known free planet these ships can settle is in reach. Explore further…").
- **Settling:** ten colonies and outposts were ordered from the list and founded, taking the empire from 1 planet to 11.

Left as it is:
- **Annexing:** in 80 turns no native planet came within this empire's supply, so the annex path and its influence projection are still unchecked in play.
- **Unspent influence:** with every slot full, influence piled up to over 450 IP with nothing to spend it on, and nothing says so. The original client doesn't either.

## Annexing, checked in play

The annex path was left unchecked last pass because no native planet came within supply. This time the galaxy was set up for it: 40 stars, high native frequency, high planet density, one AI player and no monsters. The same growing-empire driver ran (setup options were restored afterwards). By turn 72 it held 12 planets and had 423.6 IP, and a native planet, Lagash β III, could be annexed for 233.1 IP.

| Found | Fix |
|-------|-----|
| Ordering the annexation left the influence forecast as it was. The top bar went on reading "423.6 (+6.2)", and so did the end-turn check and the Government screen, while 233.1 IP would be gone next turn (it opened on 195.6). A policy adoption re-projects influence spending at once; an annex order didn't. | Ordering or cancelling an annexation re-projects the influence queue, as policy changes do, and the shell refreshes the top bar. Straight after the order the chip reads "423.6 (-226.9)", in red, and its tooltip lists the 233.1 IP spent. That forecast, 196.7, is off by 1.1 from what next turn opened on, probably the two new planets' upkeep. |

Checked and fine:
- **The annexation itself:** it went through next turn, and the empire went from 12 to 14 planets (an outpost was also founded that turn).
- **The free-slot reminder after the order:** it still says there is enough influence to adopt a policy. That is right: the engine adopts policies before annexing, so a policy is charged first, and its affordability doesn't count the annexation.
- **Cancelling, and saving:** cancelling puts the chip back to "+6.2". A pending annexation survives saving and loading, forecast included, and can still be cancelled afterwards.

## Invading, checked in play

From the annexing game's save, three troop ships (6 troops each) were built and sent to Shams β III, a native planet with 6.5 troops and no shield. One ship landed alone and failed, then another took the planet.

| Found | Fix |
|-------|-----|
| The Invade button's troops were those of ships the game would pick itself, while pressing it lands the ships ticked in the fleet panel. With one ship ticked it read "+12.0 / 6.5" and would have landed 6. Settling had the same mismatch between the ship offered and the ship sent. | The buttons describe what the order will do with the ticked ships, and follow the ticks as they change. |
| Ships stayed ticked after their fleet's panel closed, and unseen still decided who landed. | Closing the panel unticks them. |
| Nothing said that a landing was too small to work, though the ships are lost either way. | The button turns amber and its tooltip says that more troops must land than defend. The tooltip also gives the ships, troops and defenders, and stays on the Cancel button. Defenders are rounded up and troops down, so a near miss doesn't read as a draw (the original client rounds defenders up too). |
| The end-turn check called fleets idle, or colony ships without orders, when they were ordered to land or settle that turn. | Fleets whose every ship settles, lands, bombards or is being scrapped are left out, as are colony ships with such an order. |
| When a fleet's last ship had landed, its panel stayed open with 0 ships, offering to merge it. The ship's panel stayed too, and the map kept the fleet selected. | Both panels close and the selection clears. |

Left as it is:
- **Invading another empire's planet**, with shields to shoot down first, wasn't played (it was in the next pass, below).

## Invading another empire's planet

From the troop ships' save (turn 98) the capital switched to industry and built three cruisers. They and the starting warship sailed ten turns to Huachuca, the other empire's system: four planets, up to 88 shields each. Shields were down after the first turn of combat, and the troop ships were sent for then. On arrival two of them (12 troops) took Huachuca IV from 10.2 defenders. The third landed alone on Huachuca I, against its warning, and failed.

| Found | Fix |
|-------|-----|
| Troop ships at a planet with its shields up had no Invade button and no reason why. The text for it existed, but this panel never showed it. | The button shows greyed out, with "Its shields are up: bring them down before landing troops." The original client hides it. Checked at Lagash β III, a shielded native planet. |
| Troop ships waiting for warships were called "unarmed and idle" at the end of the turn, with the advice to set them to explore. | Fleets with troop ships are left out of that reminder. |

Checked and fine:
- **The siege:** the combat reports, the attacked planets in the feed, and the ground battle and capture alerts all appeared and named the right planets and empires.
- **After the capture:** the planet was listed as the player's, with its focus picker, and its defence, shields and troops grew again from the next turn.
- **Several targets:** once two ships were ordered to Huachuca IV, the other planets' buttons offered only the third ship's 6 troops, in amber.

## Defending against an attack

A game set up to be attacked: 16 stars, three AIs at the highest aggression, no natives or monsters (setup options were restored afterwards). A player who builds only outposts was first attacked on turn 30, and besieged at Ireta α from turn 67. It had lost all five planets there by turn 132, and nothing more by turn 260. From saves of that game the player then fought. With cruisers posted there before the siege the Dominion never came. Sent into the siege, one relief fleet was wiped out on turn 103, a second destroyed some attackers on turn 125, and its survivors were gone by turn 142.

| Found | Fix |
|-------|-----|
| A besieged planet looked defended. The system panel and the objects list gave next turn's estimate of defence, shields and troops, which regrows what attackers shot down: 6 and 8 where the planet had 0 and 0. Ship structure likewise included next turn's repairs. The same estimate made the objects list disagree with the Invade button (2.5 troops against 1.5). | These show what there is now. The planet panel still gives now and next. |
| The system panel didn't list a planet's shields, and a meter at 0 vanished. | Shields are listed on own planets. Defence, shields and troops that are down to 0 still show, in amber, with the maximum in the tooltip. |
| Other empires' fleets had no name in the system panel: "· 3 ships". | They are listed by empire: "Dominion · 3 ships". Elsewhere they are "Foreign fleet" or "Monsters", as in the original client. |
| Fleets last detected dozens of turns ago were listed and counted as if they were there. | They are dimmed and give the turn they were last detected, "Administration · 6 ships (turn 103)". The line above counts detected and undetected fleets apart. |

Checked and fine:
- **Alerts and the feed:** attacked planets, destroyed and damaged ships, ground battles and captures were all reported, with the right names.
- **After losing planets or a whole fleet:** no stale panels, and the top bar's ship count followed.

Left as it is:
- **Hidden attackers:** a ship too stealthy to detect shows itself only while it shoots, so it is listed with the turn before, among the fleets not detected now.
- **Losing the capital, or the game:** the AIs never got that far.

## Losing the capital and the game

Played to defeat by evacuating the capital and scrapping the last ships. An AI
capturing the capital was simulated client-side (owner changed, capital
cleared): no AI took one in over 180 turns.

- Fleets that fought in a system as the turn began but aren't detected now
  count as there, marked "(undetected)", from the combat log.
- Home did nothing without a capital. It goes to the most populous planet.
- End turn stayed active for an eliminated empire, whose turns run without it.
  It is greyed, with the reason as its tooltip.
- The defeat dialog said "1 planets"; its summary reads "planets: 1".
- Queue items at a lost planet say they can't be produced there, and every
  screen opens without a capital.

## A game played to victory

Played from turn 1 by a script giving a player's orders (15 systems, one
"Beginner" AI, default rules): expansion, research, own designs, a siege and
the capture of the rival's capital, won on turn 160. Two games against a
"Typical" AI before it weren't won; one was lost on turn 190, capital captured.

- The victory dialog, Keep playing, further turns, and saving and reloading a
  won game work; the dialog isn't repeated.
- Combat reports sorted planets by who owns them today, so a captured capital
  joined its captor's side of the battles for it. They go by the owner at the
  time, from the log's shots, and list unowned bystanders last.
- A fleet stopped by several blockading fleets had one identical line in the
  turn's events for each. Repeats are dropped.
- An empire's reports were cleared as it was eliminated, so the loser never
  read that the capital was captured. They are kept.

## Several AIs

Played by script against four "Beginner" AIs (40 systems, default rules, 290
turns, a stalemate) and against three (18 systems, ship costs at 0.2, about
270 turns). One rival of the three was eliminated, on turn 104; the others
outbuilt the script's fleets, so conquering several AIs hasn't been seen
through to victory.

- Peace with some and war with others, renewed peace, alliances, and battles
  with a third side are shown correctly. Turns took about 2 s by turn 200.
- One rival's elimination is announced, greys its row and doesn't end the game.
- Defeated among several AIs, the player keeps watching while they play on. The
  Empires screen still offered it "Propose peace"; it offers nothing now.

## Espionage: stealth and detection

The game's espionage is detection strength against stealth, the "Intelligence"
techs, and what each empire can see. Played by script against three "Beginner"
AIs for 49 turns at 0.3 tech cost, researching both sides of it.

| Found | Fix |
|-------|-----|
| Nothing said whom stealth hides from: the panels gave the player's stealth, the Empires screen each rival's detection. With SPY_STEALTH_2 the whole empire was hidden from all three rivals, unsaid. | The player's planets and ships say "Hidden from …", counting what rivals' allies see; a design's stealth says it as a tooltip. Nothing is shown when every rival can detect them. |
| A ship at stealth 0 lost its Stealth row, and with it the breakdown saying why (each own ship in the system takes 1 off). | The player's own ships always show it. |
| Tooltips said detection finds objects "whose stealth is lower"; equal is enough, and only in range. | Reworded, also on the Empires screen, where detection is now a whole number as in the top bar. |

Checked and fine: the text on planets out of range or last seen earlier, the
detection map mode, rivals' detection strengths, and ten Intelligence techs'
articles. Left as it is: SPY_CUSTOM_ADVISORIES' article describes hiding events
by double-clicking their icon, which is the original client's way.

## All features

A sweep of what no earlier pass had used: the production queue's remaining
actions, designs with odd names, loading from within a game, and multiplayer
with up to three real clients (host, player, moderator) and an AI on one server.

| Found | Fix |
|-------|-----|
| In a multiplayer game, opening the save screen, or the question on quitting or conceding, crashed the client: the server's list of saves went to the lobby, which is gone by then. | It goes to the lobby only while there is one. The list is asked for as the game starts, so the first question already says when it was last saved. |
| The server often crashed on exit (3 of 4 loaded games): connections were closed on a thread that could outlive what it used. | Closed directly, without lingering. |
| A host leaving a game that goes on killed the server for everyone: a child process left on its own was still ended with its parent. | It is detached. |
| Conceding left the player in a game the server had dropped them from, unsaid. | The server says so; the client returns to the title with "You conceded". |
| Two lobby changes at the same moment undid each other: a player's Ready was lost, or one who had just joined dropped. | The server keeps the other players' entries as it has them; only the host changes or drops them. |
| "… entered game" and "… left game" were sent to that player instead of the others. | Sent to the others. |
| In a loaded multiplayer game, a player could be ready without an empire, and entered the game with none. | The button waits for the pick. |
| A saved design with a double quote in its name or description couldn't be read again, listed or deleted. | Saved with a single quote; the file format has no way to write a double one. |
| A rally point at an unexplored system wasn't shown. | Shown as "(unexplored)". |

Checked and fine: block size, quantity, pause, split, duplicate, reorder and the
stockpile in production; pausing research; making, renaming, saving, reordering
and retiring designs; reverting orders; lobby and private chat; peace; taking
back an ended turn; gifts of fleets; a moderator's edits; saving on the server
and loading that save with each player picking their empire.

Left as it is:

- The host's rules don't apply to a multiplayer game: the server uses its own
  configuration (`setup.rules.*`), as with the original client. Conceding, off
  by default, can only be allowed there.
- Players who join may edit the galaxy until the host switches "All Can Edit
  Settings" on and off again: the server's default roles (`auth.py`) allow it.
- If the host and a player pick their saved empires in the same instant, the
  player's pick can be undone and has to be made again.
- Not tried: observers, passwords, finding servers on the network, bombardment.


## Observers, passwords, finding servers, bombardment

Played by script: a host, a player whose name needs a password, an observer and
an AI on one server; and a single-player game bombarding natives.

| Found | Fix |
|-------|-----|
| An observer's Objects screen was empty: "Only mine" was on, and nothing is theirs. | Everything is listed, without that box. |
| Double-clicking a system took an observer to an empty production screen. | Screens only an empire has don't open. |
| The observer's menu named no one and offered to concede; quitting warned of a game never saved. | It says "Observer", without either. |
| In a game with AIs, "… left game" was shown as said by an AI. | The server's messages have no sender. |
| Ships that could bombard or invade a planet too stealthy to detect got no button and no reason. | The button is shown disabled, saying why. |
| Bombard had no explanation, and "Cancel Bombarding" stayed after the ships left. | A tooltip says how many ships, and until when. Only ships still there count. |

Checked and fine: a server on the network is found and fills in the address; a
wrong password is refused with the reason and can be tried again; an observer
sees all empires on the map, their planets and fleets, can chat, leave, and join
a running game again; bombarding, cancelling it, and its effect each turn.

Left as it is:

- Bombarding goes on over a planet whose population is gone, until cancelled,
  and the attacker isn't told: the game's content only tells the owner.
- Bombard ships carry no detector of their own: without another ship or planet
  of the player's in range, even an easily seen planet is out of their sight.
- Finding servers was tried with the server on the same computer only.

## Single player: every people, odd galaxies, saves after defeat

Played by script: a game started with each of the 15 playable species, in seven
galaxy shapes; galaxies of 10 to 700 systems with 0 to 6 AIs, empty and full
ones; 40 turns against two maniacal AIs; and games with costs at a tenth, for
many technologies, buildings and policies in few turns.

| Found | Fix |
|-------|-----|
| A game saved after a defeat could never be loaded: the save left out the player, the server gave up without a word, and the title said "Loading" for good. | The save keeps the defeated player, who goes on watching. A save without one (made before this) is refused with a message. |
| The rules of the last game played, loaded or joined were used for the next new game; Quick start didn't show it. | Back on the title they are the defaults again, as in the original client. |
| A save that couldn't be loaded was announced as "The game has ended". | "The game couldn't start". |
| Setup without AIs didn't say that the game counts as won at once. | The room line says so. |

Checked and fine: a game saved and loaded comes back with the same resources,
queues, policies, fleets and planets; scrapping ships and taking it back;
splitting and merging fleets; no screen or panel showed an error text or an
unfilled placeholder every tenth turn; automatic turns stop at a battle and say
why.

Left as it is: watching after a defeat, the turns run on without a pause, also
right after loading such a game.

## Every technology

All 206 researchable technologies were researched in four games by script, with
the rules for cheap and fast research and production on. For each: its name,
descriptions, tooltip, details and Pedia page, its icon and those of what it
unlocks, and whether the unlocked part, hull, building and policy were there
once it was done.

| Found | Fix |
|-------|-----|
| With everything researched, the research screen still asked for techs to be added; the points stayed amber as wasted, and ending the turn warned of them. | It says that every technology has been researched, without the warnings. |
| Reasons why something can't be built read "between 1 and 2147483647 ...". | "between 1 and ∞ ...". |
| The details of a ship with a flux lance (or another weapon whose damage depends on the target's shields) wrote errors with stack traces to the log. | Computed against an unshielded stand-in, as in combat; the numbers are the same. |
| The description of Singularity of Transcendence didn't say that it wins the game. | It does. |

Checked and fine: no missing text; 34 of 37 hulls and nearly all parts were
built; the weapon refits and fighter techs give the content's values; policy
slots, planet cloaks and detection grow; mines damage and destroy monsters and
report it; the last technology brings the victory screen on the next turn. 15
technologies and two buildings have no picture of their own in the content:
technologies show their category's.

Trans-Organic Sentience moves influence a point faster; four ships with robotic
interface shields get +18 each. Psychogenic Domination takes enemy ships over:
seen with its exception for empires that know the technology themselves lifted
for the test, as the opponent did.

## Policies, reports and the rest of the technologies

Games with the palace's influence at its highest, adopting each policy for a
turn or more; every report was checked by script for broken text.

| Found | Fix |
|-------|-----|
| A fleet stopped by monsters gave no report: its text names the blockading empire, there is none, and the client drops texts it can't fill in. | "... was forced to halt by monsters."; a report that is dropped is noted in the client's log. |
| The gas giant generator reminder was called "Custom_2" in the filter and right-click menus of the reports. | "Gas Giant Generator Reminder". |
| The Empire Intelligence Agency's description named a file that doesn't exist and told to click on report icons. | The right file, and the reports' own double-click and right-click menu. |

Checked and fine: all policies were adopted; names, descriptions and Pedia pages of
all policies, buildings, parts and hulls; the last three hulls can be ordered, at a red star
turned into a black hole; Microgravity Industry (+2 industry), Force-Energy
Structures (meters grow by 3 more) and Force-Energy Camouflage (+20 stealth for
buildings). Six monster parts have no picture of their own.

## Every playable species, and the sound

A game as each of the 15 playable species (cheap and fast rules, one beginner
opponent, about 20 turns): settling, building, all or nearly all technologies,
every focus on offer, all screens. No script errors, no broken texts.

| Found | Fix |
|-------|-----|
| The population tooltip listed internal tags as species traits ("Pedia Artistic", "Average Supply"). | Only the traits in the content's census list, as GG. |
| The Sly, who live only on gas giants, were told each turn that each of their homes would be a good place for a gas giant generator. | Not for planets the Sly live on. |

The sound was measured by recording the Master bus while each sound played.

| Found | Fix |
|-------|-----|
| The files' loudness differs by over 40 dB: the new-turn chime was 35 dB above a click and clipped, every turn; the alert was quieter than the chime by 20 dB; the hover tick couldn't be heard. | A gain for each sound: signals at -23 to -29 dB (loudest 50 ms), clicks around -31, hover ticks at -40, music around -35. Nothing clips. |
| Four players shared all sounds, so moving the mouse over some buttons cut off the chime, a battle or an alert. | Signals have players of their own. |
| The music grew tense with a battle and never settled: it was looked at only when battle reports came, and peace brings none. It also stayed tense on the title screen. | Looked at each turn, and calm after leaving a game. |
| A battle was silent unless there were more new ones than the turn before. | Each turn with new battles sounds. |
| The chime couldn't be switched off alone (GG can). | A switch on the Sound page. |

Not heard by ear: the container has no audio device, so levels are measured,
not judged.

## What each policy does

Every policy's script was read against its description, then two games with a
rotation of policies logged each change a policy made to planets and ships, and
the production and research costs before and after.

| Found | Fix |
|-------|-----|
| "Terraform to best type" ignored the building cost rule and Environmentalism's 3x: both had slipped into its discount for several steps, so Environmentalism made long projects cheaper. | Both multiply the whole cost, as for the other terraform projects; seen at 3x. |
| Augmentation gave outposts a target population. | Only planets with a species. |
| Martial Law's text says per maximum troops; the game uses the troops there now. | Text (en, fr, ru). |
| Terraforming's text multiplies its research bonus by the square root of population; the game doesn't. The 40% lower cost was not mentioned. | Text (en, fr, ru; the cost in en). |
| Insurgency also unsettles natives, Capital Markets' debt penalty spares Exobots, Necessity stops below 0 stability; none was mentioned. | Text (en). |
| "Decreases ... by -10" in seven texts. | "Decreases ... (-10)", as other texts do. |

Measured as described: all others but those below. Propaganda's -1 to enemies
needs them to see something of the adopter now; seen with the capital's
detection range raised for the test. Charge was seen with its speed limit lowered from
120 to 70, as no ship in the game reached it.

The last six needed situations that seldom arise, set up with temporary effects
(colonies of two species, a luxury, natives, a debt, damaged ships at a dock):

| Policy | Seen |
|--------|------|
| Allied Repair | No repair before adoption; afterwards full repair of the player's ship at the ally's drydock and of the ally's ships at the player's. A battle in the system blocks it, as for own ships. |
| Black Markets | +2 influence on influence-focused planets at stability 7 that like the luxury. |
| Capital Markets | +2 stability from the exported luxury; -4 stability at a debt of 80. |
| Feudalism | +10.39 industry beside 12 natives of the same species (3 x the square root of 12). The text now says that several planets in a system share it. |
| Bureaucracy | -3 influence on the turn a focus is changed. |
| Racial Purity | Research and influence can't be chosen for other species, but a planet already set to one keeps it. The text now says so (en, fr). |

## What each building does

Every building's script was read against its description. Then several short games
had most of them built, most through the production queue and some by temporary effects,
logging each accounting line, map change and report they caused.

| Found | Fix |
|-------|-----|
| A Genome Bank didn't protect from bioterror: the check spared only empires with two or more. | One is enough. Seen: the enemy capital's target population goes from 27 back to 31 on the turn its bank appears. |
| The Starlane Bore and Nexus could be built on any planet in sight, also natives' and enemies'. | Own planets only, outposts included. The Xenoresurrection Lab and Field Repellor check it too. |
| The Space Elevator left gas giants at +2 supply where every other size gets +3. | +3 for all. |
| Artificial Factory World ignored the building cost rule for most of its cost. No change at the default rule. | The rule covers the whole cost. |
| An evacuation went on after the planet was conquered, against the script's own comment. | It ends when the planet changes hands (by script, not played). |
| The Independence Decree was offered for outposts. | Only for planets with a population. |
| Nothing said what a planet focus does; three of them had no text at all. | The focus picker's tooltips say it, and the three texts exist. |
| "On X: a Abandon Outpost has been produced", "linking to a nearby systems". | Reworded without the article. |

Descriptions that differed from the game (en; de, fr and ru for the first two):

| Building | Now says |
|----------|----------|
| Bioterror Projector | Target population -4, not 2 population each turn. |
| Planetary Cloaking Device | Stealth +15 through a focus, so not on outposts; it read "a huge bonus". |
| Imperial Palace | +5 stability on all planets of the capital's species, not only its own. |
| Military Command | Also adds defense and troops. |
| Collective Thought Network | Needs no supply connection. |
| Megalith | The troops also go to outposts. |
| Regional Admin | At least 6 jumps from the palace and other centres. |
| Planetary Starlane Drive | The lighthouse must be near the planet before it moves, not near the target. |
| Black Hole Collapser | Destroys its own system and pulls in others. |
| Transformer, Xenoresurrection Lab | Can also cloak a planet; also revives the Kraken in the Ice. |

The others work as described. Read but not played this time: the Regional Admin,
rebuilding a palace, the Cultural Library, Nest Reserve, Nova Bomb Activator,
terraforming (played with the policies), the neutronium and shipyard buildings
(which only unlock hulls and parts), capturing a planet with an evacuation or a
camp on it, and a planet drive without a lighthouse.

## What each special and field does

The scripts of all planet and system specials and of the space fields were read
against their descriptions. Two games then gave most of them to colonies,
outposts and systems, and laid the fields over the capital and its ships.

| Found | Fix |
|-------|-----|
| A nebula that became a star should leave its system an accretion disc (-1 supply). The special went to the dying nebula itself, so nothing happened, though the map showed the disc and its text claimed the penalty. | The system gets it. Seen: the new star's four planets have -1 supply. |
| Studying the planet-wide glyphs could fall to a monster in orbit, so the empire's ship beside it got nothing. | Only empires' ships are picked. Seen: +2 for the scout with a Floater beside it. |
| Burrowing monsters lower a planet's target population by 4. No text said so, and the figure's breakdown calls it "Unknown", as the empire can't see the cause. | The rift's text says it (en). The breakdown stays, not to give the monsters away. |
| Missing in texts: the disc a nebula leaves, the Head on a Spike's +1 shield and defense, Khakturians gaining nothing from the World Tree. A note to the author stood in "Void". "This dimensional integrity". | Text (en). |

Measured as described: Ancient Ruins and their excavation, Asteroid Coating,
Computronium, Eccentric Orbit, Fortress (its shields by script only), Fruit,
Minerals and Spice, Gaia, Honeycomb, Panopticon's detection range, Philosopher
Planet, Polar Vortex, Resonant Moon, Temporal Anomaly, Tidal Lock, World Tree;
the derelicts; ion storm, molecular cloud, nanite swarm, void rift, meteor
blizzard and nebula.

A derelict with troops gives one troop ship for each ship in the system, not one
in all. No text says which is meant, so it was left alone.

Read but not played: the monster nests' hatching, Equatorial Modons, the
Panopticon's +10 detection strength and the supernova's leftovers.

## What each hull and part does

Every hull and part an empire can build was read against its English text, and
21 hull and part combinations were flown in a game with the meter accounting logged.

Faults fixed:

- **Designs missing from the ordering list were dropped.** The check in
  `LoadShipDesignsAndManifestOrderFromParseResults` was inverted: listed designs
  were added twice and unlisted ones never. All shipped designs are listed, so
  this only hit designs added later.
- **Robotic Interface: Shields** compared a count of ships with a shield strength
  that already had the damage factor in it, so beside a Defense Grid (18) it did
  nothing until there were many more ships. Five ships now give 24, as the text says.
- **Solar Concentrator** worked on any hull. Now only on organic (and snowflake)
  hulls, as its text says. At a blue star a laser goes from 30 to 57 on a Symbiotic
  Hull and stays at 30 on a Robotic one.
- **Chaos Wave** ordered on an outpost no longer reports lost population there.
- Texts: Solar Concentrator (1.5 to 4.5 was before the damage factor; it is 9 to 27),
  Scattered Asteroid Hull (13 external slots and a core slot, not 15), Bio-Adaptive
  Hull (0.3 fuel, only while stationary), Protoplasmic Hull (stealth and
  regeneration), Endomorphic and Static Multicellular (they do get the ordinary
  fuel regeneration), slots of the Energy Frigate, and typing errors.

Left as it is: one Ash, Dim Rift or Void monster turns the weaker cloud specials of
every planet in the galaxy into its own kind, not only those in its system. No text
says whether that is meant.

Read but not played: the asteroid and energy hulls other than those in the list above.

## What each weapon does in combat

Three games: one of each weapon against a shielded ship and a carrier; the same
weapons with average, great and bad pilots before and after the upgrade techs, and
against an enemy capital; and Chaos Waves in both directions.

As described, with the combat log read shot by shot: mass driver, laser, arc
disruptor, arc concentrator (round 3 on), flux lance (fighters from round 2, ships
from round 3), graviton pulse (round 2 only), spinal antimatter, flak and the four
armed fighter hangars, whose damage ignores shields. Read from the ships' meters:
plasma and death ray strengths, pilots' effect on each weapon and the upgrades'.

| Found | Fix |
|-------|-----|
| An outpost lost to a Chaos Wave gave its owner no report: the script took the planet first and then told "the owner", by then nobody. | Told first. Seen for both outposts lost to a Black Kraken. |
| A monster's Chaos Wave could lower a colony's population without a report, or report population lost on an outpost. The random target is drawn separately for the report and for the population, and outposts were among the candidates. | Only inhabited planets are drawn, as with the other bombard parts. A colony that shares its system with outposts is therefore hit every turn, no longer now and then. |
| Fighters and Launch Bays 3 and 4 both promised "laser weaponry" again. | Plasma and death ray (en, fr), as the Russian text had it. |
| Three slips in the flux lance's and arc concentrator's texts. | Text (en). |

Left as it is: a carrier with nothing but decoys never launches them, as the engine
lets only armed ships act. No tech unlocks the decoy hangar, so no player can meet it.

## What each monster does

Read: every monster hull and design against its text. Played, with sped-up ageing:
a Dampening Cloud, a Vacuum Dragon, tame Kraken nests, five krill swarms, a Psionic
Snowflake beside human crews, and an evacuation.

| Found | Fix |
|-------|-----|
| The Dampening Cloud drained one ship and reported another; bombard parts used by monsters and the evacuation building could do the same with planets. The server evaluates effects twice a turn, and a random target was drawn each time. | One draw for the whole turn (`macros/random_pick.macros`, `random_pick.py`). On each of seven turns with the cloud the ship reported was the ship emptied. Python scripts can now use `%`. |
| The experimentors' planet was drawn the same way, so that species and population could land on different planets. | The same draw. Not played. |
| Merging krill: every swarm in a system removed its own random pair, so three could vanish for one larger swarm, and four or more for none. | The same two for all, and no upper limit. Five small swarms became 3 + 1 medium, 1 + 2 medium, 1 + 1 large. |
| A Psionic Snowflake took ships without a word to their owner. | A report (en, de, fr, ru), and its text names the reach and what protects against it. |
| The Objects screen listed fuel as next turn's estimate, so it disagreed with the fleet panel. | What the ship, or the fleet's emptiest ship, has now. |
| Nebulous Body had no description; the krill, drone, factory and maintenance hulls only repeated their names; all snowflakes were "formidable". | Texts (en). |

Left as it is, being questions of balance: a snowflake's beam gains power with age
without the weapon damage factor that juggernauts and krakens get, and Kraken nests are
handed out up to turn 2, where the other two kinds are only handed out before turn 1.

Played in a second round, sped up: a Floater founding a Dyson Forest and the forest
sending out Floaters, the experimentors' launches in all four stages, a Cosmic Dragon's
nova over three outposts, and scouts taken between systems.

| Found | Fix |
|-------|-----|
| The experimentors' warnings never reached a player who had not heard of their system yet: the report could not name it and was dropped. | "... at an unexplored system". Seen from the first launch on. |
| A Cosmic Dragon's nova removed planets without a report, and the star shone on. The mark it sets was only read by the half of the script that destroys. | Both halves read it. Reported to all who lose a planet there, and their map shows the star gone. |
| A ship that changed owner out of its old empire's sight stayed on that empire's map as its own, at its last known place. | The old owner sees it go. |
| A ship that changed owner between systems stayed in its old fleet as well, and the new fleet lost its course (path errors in the server log). | It leaves the old fleet and continues to the next system. |
| The Psionic Snowflake's report was dropped when the snowflake was between systems, and named the ship only by its design. | No system in the text; the ship's own name (en, de, fr, ru). |

Left as it is: a Floater is not used up by the forest it founds and goes on to found more.

## Winning by capture or by technology

One game: the experimentors' planet taken with troop ships, ships taken by a planet on
domination focus, outposts lost to Black Krakens, and the last learning tech.

| Found | Fix |
|-------|-----|
| Capturing the experimentors never won the game. The script asked for the species of the building, which has none. | It asks for the planet's. Report and victory dialog on the turn of the capture. |
| Psychogenic Domination took the ships of allies and of empires at peace, though its text says enemy ships. | Only ships of empires at war, and unowned ones. Not played with an ally. |
| Its report was dropped for unowned ships, and told the loser neither the ship's name nor who had taken it. | One report for each side (en, de, fr, ru). The gaining side's seen in play. |
| Buildings on an outpost lost to a Chaos Wave were left with the old owner (found by reading). | They are lost with it. Seen with a monster's wave; the ordered kind uses the same rule. |

The technology victory works: report and dialog on the turn after the tech is learned.

## Unrest and rebels

One game: two colonies pushed to stability -7, then an influence debt of 280. One fell to
rebels, the other held its garrison and recovered.

| Found | Fix |
|-------|-----|
| The report on a rebellion said only "there was a ground battle". | It names the rebels, with their strength and the garrison's (en, de, fr, ru). |
| The end-turn check said only that an unhappy planet won't grow, even on the turn before it was lost. | It warns of rebels on a planet, and says so when they outnumber the garrison: that planet falls this turn. |
| The Objects list showed next turn's rebels, and so 0 while a battle was still to come. | It shows the rebels that fight this turn, as it does troops. |
| A planet becoming independent had no alert card; rebels stopped automatic turns as "a ground battle". | A card, and a reason of its own. |
| The Pedia called rebels "occupying troops", and said nothing of what stability below 0 does. | Both explained. |

Fine as it is: rebels rise afresh each turn, their number from stability and population, and a
tie holds the planet. Influence debt lowers stability on every planet but the capital, by half
the square root of the debt. Not played: rebels and an invader on one planet.

## A capital in revolt, a new palace, regional centres, and reports that never came

Two games: the capital lost to its own rebels, a palace built elsewhere, a Regional Admin on
far colonies, an outpost abandoned and a Thenian die-off. Then every scripted report's
placeholders were compared with the values its script passes, in all four languages, and every
label the scripts name with the texts.

| Found | Fix |
|-------|-----|
| "Outpost was abandoned" and the Thenian die-off asked for a value the scripts didn't pass, so the reports were dropped. | Both arrive. |
| In German no report on a biological attack arrived, for the same reason. | It has the planet, weapon and losses, as in English. Checked by comparison, not played. |
| Labels without a text: medium planets' stability, offensive troops, stockpile focus, endless fuel, the abandoning reports. | Added or corrected. |
| Three alert cards fit, in the order of the reports: small fights could crowd out the loss of a planet. | Losses come first. |
| The Pedia's stability list left out the -10 for colonies cut off from the capital. | Listed. |

Works as described: losing the capital keeps the policies; the palace can then be built on any
other populated planet, which becomes the capital; a Regional Admin turns the -10 of a
cut-off colony into +5. Of several queued within its 6 jumps only the first is built, the
others wait in the queue.

## The game rules

Each group of rules was changed and the same 30-system galaxy started again (90 systems for
the Experimentors), then costs, meters, designs, lanes, monsters and what is known were
compared with a game on default rules. Rules that need many turns, a combat or several human
players were compared with the code only.

| Found | Fix |
|-------|-----|
| With diplomacy forbidden, the Empires screen still offered "Propose peace", which was then refused. | No such buttons; the empire's line says that the game rules forbid diplomacy. |
| "Aggressive ships combat visible" named the wrong stance. | It names "Initiate Combat", the only stance it applies to. |
| "Nests always spawn wild monsters" read as if nests were otherwise safe once outposted. | It says what the rule does: no tame monsters. |
| "Starlanes everywhere" promised lanes between all systems and a map without lanes. | Only between systems near enough, and the map does draw them. |
| The Experimentors' turn left out planet density, and that AIs of Cautious aggression or below delay it by over 1000 turns. | Both said; the outpost's text adds that capturing it wins. |
| Conceding: "if false, ships are set to unowned" stood under colonies (en, fr). | Colonies. |

Seen to work: the cost and strength factors, stability, opinion and habitable size, the CHEAP
rules, visibility of objects and systems, part-based upkeep, the stockpile limit, monster
distance, Experimentors on and off, repeated species, production overcommitment, hidden
policies (a rival's vanish from its Pedia article). Experimentors
switched on may still be missing from a galaxy (in two of three with 90 systems): the
generator picks one kind of monster per system at random.

Compared with the code only: annexation costs, nest rates, wandering monsters, detection
between systems, close combat range, conceding, shared victory, reseeding, hidden techs.

## What each species is good and bad at

The skills of all 50 species: tags, effects and texts compared, every Pedia article read, and
Egassem, Fulver and Abaddoni started to compare the numbers.

| Found | Fix |
|-------|-----|
| No screen showed a species' skills: the Pedia had only its story, the pickers for a new game and in the lobby only name and portrait. | The Pedia lists them above the story, with whether it builds ships and colonizes, and its default focus; the galaxy setup shows them under the portrait, both pickers as tooltips. The Pedia's search finds them. |
| Values taken from the rules read "-5.00". | "-5". |
| "Bad detection: -20" is -9 on ships. | Both said (en, de, fr, ru). |
| Species without a stockpile, and the Fulver's Confederation policy, went unsaid. | Listed. |
| Celestephytes claimed fast colonizing, but can't colonize. | Removed. |
| Eaxaw and Taeghirus listed one dislike twice. | Once. |

Matching: the percentages of every skill, the planet types each prefers, starting techs and
policies.

## Planet focus

Every focus's availability, effect and texts compared, then a capital moved through research,
protection, stockpile, growth, influence, logistics and industry, with a second Human planet
and a Scylior one beside it.

| Found | Fix |
|-------|-----|
| A planet keeps a focus that is no longer on offer (another species' research under Racial Purity). The picker then showed the first option as chosen, and choosing that one did nothing. | The focus it has shows, greyed, and its tooltip says that it can't be chosen again. |
| With a single option left, there was no picker at all. | There is one, unless that option is the current focus. |
| "Set focus" on several planets in Objects offered only what the first could take, and planets that couldn't were passed over in silence. | It offers what any of them can take, says what each focus does, and how many took it. |
| The Pedia called the cost of a change "a small penalty that diminishes over time". | The old output falls by 2 or more at once, then turn by turn; the new one rises by at most 1 per turn (en, fr, ru). |

As described: protection doubles troops, defence and shields; stockpile distribution +3, and
0.04 per population on other planets of the homeworld's species; logistics +3 supply; growth on
the homeworld raises the target population of its species' other planets.

## The Pedia's articles

The 128 articles read, and their figures and claims compared with the scripts and the engine.

| Found | Fix |
|-------|-----|
| The guides described the original client: a Turn button at the top left, a red cogwheel, eye and fist symbols, filters at the bottom. That included Greetings and the Quick Start Guide, which every new player is sent to. | The Pedia shows this client's own versions: greetings, quick start, research, events, designer, fleets, settings, map, production and fields. They are the texts whose key ends in `_GODOT`; the originals stay as they were. Search looks in them too. In English only, so French and Russian show them in English. |
| Four of the 22 hints did the same. | Reworded (English). |
| Fleet Upkeep: costs also rise with ships being built, and colony costs only with populated planets, not outposts. | Said (en, de, fr, ru). |
| Xenophobes two jumps away take 0.6 times the habitable size from the population, not 0.7. | Corrected (en, fr). |
| System Blockade said that only aggressive fleets blockade; those set to block do too. | Corrected (English). |

As described: policy slots, fuel efficiency, starlight for phototropes, self-sustaining species,
drydock repairs, evacuation, gifts.

Left: the Configuration Guide still names the original client's button for a persistent
configuration file.

## The meters' articles

The 35 articles on meters, compared with the scripts and the engine.

| Found | Fix |
|-------|-----|
| The end-of-turn check and the planet status called planets of stability 5 or less very unhappy, and said their industry and research won't grow. By the rules growth is at full speed and settlers can leave at 5; below 5 it slows in proportion, and it stops at 0. | Both speak up below 5 only, and say what happens (en, fr, ru, es). |
| New colonies were said to start at a stability of 1 to 5, depending on the environment. | They start at 0 and move towards the target by 1 a turn (en, fr, ru). |
| The list of what affects stability left out the protection focus, the largest bonus of all; in French and Russian also the penalty for a colony that is cut off. | Added (en, fr, ru). |
| Confederation was said to cancel the effect of the distance to the capital; it cancels only the penalty. | Corrected (English). |
| Influence was said to depend on the distance to the palace. It depends on the connection, and on the number of colonies. | Corrected (English). |
| Supply and Detection Range described the original client's map and options. | This client's own versions (English). |

As described: the order in which supply is contested, ranges by star colour, unspent research,
fuel and refuelling, planets' shields and defence, invasions.

## French, Russian and Spanish

The client's own texts in three more languages. Before, about 750 of the 1202 texts that the client
names directly were missing in French and in Russian, and about 950 in Spanish; more are put together
from parts. Now they are all there, except a few names that are the same in every language.

- 864 new texts in French, 865 in Russian and 1182 in Spanish, the 12 rewritten Pedia guides and
  meter articles included. A script compared each with the English: the same placeholders, links and
  tags. `st-tool.py check` finds every reference.
- Older translations that described the original client or had wrong rules are corrected: four
  beginner hints (fr, ru, es), system blockade, stability and influence (fr, ru).
- The translations were not written or reviewed by native speakers. Corrections are welcome.
- Not translated: about 1580 texts of the game's content in Spanish (see the next section), 140 in
  French and 90 in Russian, and German, where some 930 of this client's texts were missing (done since: see the last
  section).

The longer words showed faults in the layout, seen at 1280x800:

| Found | Fix |
|-------|-----|
| Objects ran off the right edge, close button included. | The filters go below the tabs where both don't fit side by side. |
| On the map, the map mode covered the event list. | It goes above the minimap where there is no room beside it. |
| In the lobby, the columns didn't line up between people and AIs. | They do. |
| "Find a planet" was cut off in Production. | Shorter words. |

The screens with variants, now Objects too, are also compared in French and Spanish.

## Playing in French, Russian and Spanish

Three real games of 20 turns each, visiting the screens at the start and the end, and noting every
text and tooltip that was in English, cut off or outside the 1280x800 window.

| Found | Fix |
|-------|-----|
| In French and Russian, the top bar was wider than the window from the first turn, so Menu and every screen ran off the right edge. | It shows the screens by icon where the window is too narrow, also when the bar had already widened what is around it (test added). |
| In the Russian ship designer, the parts column ran off the right edge. | Its two filters go below each other where both don't fit (test added). |
| Production cut most names in the catalogue to a few letters. | The name has a line of its own, in every language. |
| Production's "Unavailable" tab was hidden behind arrows in all three. | The tabs use the small font where they would not all fit (test added; Research too). |
| In Spanish, most turn events and the names of policies, technologies, buildings and ship parts were in English. | About 1530 texts translated: events, names, short descriptions, combat log, statistics, specials, reasons for meter values, and the long descriptions seen in these games. |
| In Spanish, a system without a star was named "Rheims εEspacio profundo". | No words are added to the name, as in English. |
| The star's colour began in lower case in the Spanish system panel. | It begins with a capital. |

Also translated: 56 more texts in French and 44 in Russian. In the last Spanish game, no English was
left on the screens visited. What is still in English in Spanish are mostly long descriptions of species,
technologies, buildings and hulls, encyclopedia articles, and names that stay as they are.

## German

About 960 of the texts that the client names directly were missing in German, more than in the other
three languages. 2078 texts are added, long guides, policies, meter articles, turn events, hints and
combat log included. A script compared each with the English, and `st-tool.py check` finds every
reference. Two German games of 25 turns then visited every screen at the start and the end.

| Found | Fix |
|-------|-----|
| Stability was called "Gesundheit" (health). | "Stabilität". |
| Reports of an arriving fleet left out how many ships it has, and some the owner. | They have both, as in English. |
| Eleven names of technologies and hulls, and one title, were in English or misspelt. | Translated. |
| Production and Research share the button that adds to the queue, so a word for "build" would be wrong in Research. | "Einreihen" (queue). |
| In every language, the names in the policy and production lists touched the top edge of their cards. | The policy text is centred, and the production name has a margin above it. |

In the last game, no English was left on the screens visited, and nothing ran off the window. Long
names in lists end in an ellipsis. At that point about 1520 texts of the game's content were still in English: mostly
long descriptions of species and options, and names that stay as they are. The
translation was not reviewed by a native speaker.

## Outdated rules in translations

Older translations described rules that have changed since. A script compared every translated text
with the English: the values and links it inserts, and the plain numbers.

| Found | Fix |
|-------|-----|
| German planetary defence technologies promised 5, 15 and 25 defence instead of 30, 90 and 150, and advanced damage control 25% repair instead of 10%. | 134 German texts corrected, among them nine that were partly in English and the names of the target and maximum meters. |
| Spanish descriptions named rules that are gone (health, farming), and nine list formats lacked a "%", so an entry showed as "%3". | 50 texts corrected. |
| French and Russian gave old growth numbers for living hulls, and an old rule for the Design Simplicity policy. | 28 French and 39 Russian texts corrected. |
| Italian and Polish texts gave old numbers or left values out. | 33 and 2 texts corrected. |

164 long German descriptions of technologies, buildings, hulls and parts are new. The values and links
now match the English in all six languages, apart from an example word in Russian. Plain numbers were
compared in German, French, Russian and Spanish only, and rules told in words alone were not compared.
A game of 20 to 25 turns in German, Spanish, French, Russian and Italian showed no broken reference.
Most of the client is still in English in Italian and Polish. No native speaker has reviewed this.

## Spanish descriptions, and rules told in words

About 660 long Spanish texts are new: policies, technologies, buildings, hulls, parts, specials,
articles and the design window. About 750 are still in English, mostly species lore, client options,
game rules and AI texts.

Rules told in words were compared next, by the technologies, buildings and other content each text
links to, in all six languages.

| Found | Fix |
|-------|-----|
| 46 older Spanish descriptions gave wrong numbers or named content that is gone, and one described another building. | Rewritten. |
| Three Spanish condition texts lacked their "not", so they said the opposite. | Corrected. The other five languages were checked for the same fault, and have none. |
| Spanish used several names for one thing: outposts, carriers, specials, hulls, and the short form of research points. | One name each. |
| Italian ship repair promised 1 structure and 25% per turn instead of 10%, and a troop ship one brigade instead of three. | Corrected, with 24 more changes in Italian and 14 missing names that those texts link to. |
| Several rules were missing: policy slots in Italian and Polish, who is safe from the Psionic Snowflake, the Kraken in the Ice at the Xenoresurrection Lab, and what the Black Hole Collapser destroys. | 28 changes in German, 13 in French, 24 in Russian and 2 in Polish. |

A game of about 23 turns in Spanish, German and Italian showed no broken reference. A rule that a text
tells without any link or number can still be out of date. No native speaker has reviewed this.

## Game rules and species traits

The rules page of galaxy setup was read tab by tab, in German, Spanish, French and Russian.

| Found | Fix |
|-------|-----|
| In every language, the tooltips of some rules showed raw markup, such as `<u>If On</u>`. So did the tooltip of End Turn. | They show plain text. |
| Most rules, and the short profiles of the species, were in English in Spanish and German. | Translated: about 160 Spanish and 200 German texts. |
| German species traits were half in English ("Good Influence: 125%"). | About 200 German texts added: traits, fields, specials, luxury goods, hull and part categories. |
| German used two or three names for infrastructure, stability and detection range. | One name each. |
| A Spanish rule said that ships outside systems are detected. It means that they detect. | Corrected. |

The long species stories followed: about 50 texts in each language, with the last ship parts that were
still in English. All 50 species articles were opened in a game in both languages. The Hidden Gardener is
switched off in the game rules, so its text was not seen. No native speaker has reviewed the stories.

An earlier pass had missed the turn reports. All English texts were then compared again with what each
language lacks:

| Found | Fix |
|-------|-----|
| About 60 turn reports were in English in Spanish, and about 45 in German: ancient ruins, repairs, mines, terraforming, monsters. | Translated. |
| So were the messages of the AI empires, their ship and capital names, and in German the errors of a multiplayer server and ten Pedia articles. | Translated. |
| French lacked 22 texts and Russian 4, among them three planet specials. | Translated. |
| The German report of a finished ship had a stray quotation mark. | Corrected. |
| In every language, the Configuration Guide left out the folder that holds the settings file. | It names the folder. |
| In Russian, two reports said the opposite: a fleet destroyed the Gateway to the Void, and sightings reported an outpost. | The gateway destroys the fleet; monsters are sighted near the outpost. |
| In French and Russian, the Gas Giant Generator reminder said none was being built there. | It says the planet is inhabited, as in English. |
| Links to the Interstellar Lighthouse (French report) and to two focus articles (Russian specials) led nowhere. | They open their articles. |
| The report of an arriving fleet the server no longer knows had no text in any language. | It has one. |
| The 55 reports the server writes itself, shown the same way: English words in a German one, and many German and Russian ones put an empire's name where the grammar needs another form. | Reworded so that names stand on their own. |
| A planet whose population died out was headed "Planet Destroyed", in English too. | "Planet Depopulated". |
| In German and Spanish the explanations of the options, and what the Advanced page says of each setting, were in English. | Translated, 61 texts in German and 39 in Spanish. |
| "Where it can be built" and the reasons an item can't be built were partly in English in German and Spanish, and here and there in French and Russian. Much of the German was no sentence ("was ein Einfache Werftsbau ist"). | All the texts conditions are made of exist in the four languages, and the German ones are written so names fit in. |
| "Where it can be built" was one long sentence in brackets, with "source's owner empire", "Population of at most 0.000000", an empire left out ("where empire  has between 1 and ∞") and "in the universe" for parts that can be built anywhere. | One line for each thing that must hold, "your empire", plain numbers, the empire's name, "no objects" for none, and nothing where nothing is asked. The same words in the reasons an item can't be built. (`client/godot4/ConditionText.h`) |
| The Spanish "more than 3 jumps from" said the opposite, and failed conditions were green like the ones that hold. | Put right. |
| The German Pedia articles on supply and detection range, and two refusals to concede, were in English. | Translated. |
| The tooltip of a planet that can't be annexed said its people won't join now, then listed eight conditions of the rules, met or not ("when candidate's turns since annexation > 1"), and the opinion of "Unowned". | It says only what is missing, in plain words: not connected by supply, not seen, only just settled, at peace with its owner, rebels, or that its people never join. No opinion of an owner that isn't there. |
| A Russian planet with the protection focus had "ERROR" as a cause in the breakdown of its stability, defense and shields (a `%1` for `%1%`). | Put right; no other text of the breakdowns or combats has a broken placeholder. |
| In the breakdowns names ran into the text in German, French and Russian ("Menschen Forschung Fokus"), and in Spanish a planet with a building others like was said to like it itself. | "Menschen: Forschungsfokus", "Le gusta el edificio … (…)". |
| The breakdown of an empire's ship whose name isn't known said "Ship  Hull …". | It names the design. |
| Combat reports in Russian ("X damages Y receives 54 damage") and two in French were ungrammatical. | Put right. |
| Changing the "Stealthy Blockader Visibility" rule in galaxy setup was refused: it was offered as a number, and the engine reads only its name. | A choice of visibility levels; a test sets every rule to all it lists. |
| The Pedia's game rules read "1", "6.000000", "VIS_PARTIAL_VISIBILITY". | "Yes", "6", "Partial". |
| Build requirements named a rule "RULE_ENABLE_SUPER_TESTER" and had stray spaces. | The rule's title, single spaces. |
| A special's Pedia article said "ERROR: UNSTEALTHED_STEALTH_SPECIAL_DESC"; German and Russian texts ended with two full stops. | Text written in five languages; one full stop. |
| Three of four loading screens had "ERROR: BEGINNER_HINT_57" for a tip: the picker didn't notice where the hints end. | Only hints that exist; the test looks for errors too. |
| Lists, trees and planet panels moved to another parent played their sounds once more for each move, and logged an error. | Hooked up once. |
| Tab bars gone before their deferred fitting logged "Lambda capture … was freed". | Looked up by id. |
| Titles missing: reports of blockades by monsters or nobody's ships and of settling stopped by them, three causes in monsters' breakdowns, and "Unknown". | Written in five languages. |
| Key names ("F2", "W") were logged as missing texts at every start. | Left as they are. |
| English texts with names put in said "a Orbital Drydock", "a Inferno environment", "a Outpost Ship". | "an" before a vowel sound in reports, the Pedia and requirements, in English only. |
| "1 extra shots", "reduces damage by -4", "1 jumps", "been been" and a dozen misspellings in the English texts. | Put right after a dictionary check. |
| Every start logged that there were no species: the Pedia's start page was filled before the content was parsed. | It waits for the content. |
| A search for servers that ended at once never showed that it was looking. | It shows for a frame at least. |
| The Spanish, French, Russian and German texts had misspellings ("sitemas", "boléenne", "маста", "Spielressoucen"), and Russian spelled neutronium in several ways. | A dictionary check found them; they are corrected. |
| The invade button counted only the garrison, though a landing also has to beat the planet's rebels: it promised wins that lost every ship. | It counts the stronger of the two, sends enough ships for it, and its tooltip tells of the rebels. |
| When others invaded a planet with rebels, its owner was not told of the rebels. | Both fights are reported. |
| The AI, too, counted only the garrison when it planned a landing. | It counts the stronger of the garrison and the rebels. |
| A stealthy blockader was revealed only every other turn, and its reports went from naming its empire to naming nobody. | It is revealed on each turn it blockades. |
| Each fleet halted by a blockade got its own line, once per blockading fleet. | One line per system and blockading empire, with how many fleets. |
| After a defeat in single player the turns ran on by themselves, about one a second: the report on how the empire fell was gone before it could be read. Automatic turns also ran on behind the victory dialog | Fixed: the server waits for the defeated single player's End turn (also in a loaded game), automatic turns stop when the game is won or lost, and the end-of-turn check no longer warns about an empire that is gone. In multiplayer the turns still go on without the defeated |
| "Keep watching" after a defeat showed nothing: an empire without planets and ships sees none of the others | Fixed for single player: the whole galaxy is shown to the defeated player, and the defeat dialog says so. In multiplayer they still see nothing, as they could tell others |
| Title screen: nine alike entries, Continue said little about the game, another game was only reached through the load list, new players got no pointer to the guide, the logo jumped when loading, a raw build string as version | Overhauled: Continue is a card (flag, empire, turn, time); the newest save of up to three other games loads with one click at the bottom right, or, without saves, a way to the Quick Start Guide; Pedia, Options, About and Exit are smaller, apart from playing; the logo stays put; the short version copies the whole one when clicked; Continue is right after deleting saves |
| The menu screens (setup, load, options, multiplayer, About, Pedia) took no keyboard focus, and Esc left the title without any: arrows and Tab had nothing to work from | Fixed: each screen starts at a useful control (the newest save, Start game, Join), and the title goes back to the entry it was left from |
| Multiplayer lobby: changing one AI player changed (or dropped) them all, as they share one id; any change dropped the keyboard focus and closed the list someone was picking from; Tab never left the chat; every added AI was of the first species | Fixed: AI players are told apart by empire name and row; the focus, half-typed names and open lists survive changes; Tab leaves the chat unless it completes a word; added AIs get a random species nobody has yet |
| Loading a saved multiplayer game: players had to find and pick their own empire, and picking it could be refused without a word, as the placeholder names and colours of players without an empire counted as taken | Fixed: the host's lobby gives players the empire they played (they can still pick another); placeholders no longer count, on the server either |
| The lobby's ready button read "Accept" and "Decline" | Now "Ready" and "Not ready", as the messages about it say, in all five languages |
| Two observers in one lobby: the second was refused, as both have no empire name or colour | Fixed on the server |
| Multiplayer: one player's dropped connection ended the game for everyone | Fixed: a hosted game waits (server option `network.server.unconn-human-empire-players.max` 0), the top bar and Empires say for whom, and the dropped player is offered to rejoin, with their empire. The server stops once only AIs are left. Tested with Toxiproxy (lag, cut and dead lines) and killed clients |
| Multiplayer: orders given since the last ended turn were lost when the connection dropped | Fixed: the client gives the server new orders every 2 seconds, and gets them back on rejoining |
| Multiplayer: a line that went dead without closing went unnoticed for hours | Fixed: both sides notice within about a minute (TCP keep-alive), and the player is offered to rejoin. Played with a firewall dropping one player's traffic |
| Multiplayer chat: private messages were marked "((Whispers))"; AI players greeted only the first player | One pair of brackets; every human player is greeted |
| Multiplayer: the server took diplomatic messages in any empire's name | It ignores those not from the sender's own empire |
| When the host left, the others were told a player had lost their connection | The message names both causes |

The Pedia articles and the AI's replies to a greeting and to a peace offer were read in a game. All 74
reports sent by the game rules were then shown in the client in German, Spanish, French and Russian, with a
scratch copy of the rules that sends them all on turn 2; that turned up the next faults.

Client options and texts that only the original client shows are still in English in both languages.

## Spelling and one name per thing

All six translations went through a spell-checker. After that, each game term was checked for a single
name within its language, and each English name for a single translation.

| Found | Fix |
|-------|-----|
| About 360 misspelled words, mostly in older texts in Russian, Spanish, French and German. | Corrected. |
| Spanish had three names for a starlane, two for armor and two for stealth. Two technologies had the same name, the Mind and the Enclave of the Void. | One name each, and two names for the two technologies. |
| Russian called the Infrastructure meter "buildings" and the Species article "artifacts", and mixed up defense and protection. | Corrected. |
| In German, Russian and Spanish, a technology and the part or building it unlocks could have different names. | About 50 names now match. |
| German had two names each for the capital, fuel, fighters and hulls. | One name each. |
| The Artificial Planet was labelled "Black Hole" in English and French. | Corrected. |
| In Spanish and Russian, the ship designer and the hull descriptions used different words for a slot. | One word each. |
| Counts of slots were ungrammatical in Spanish and French ("2 externo"). | They read "externo: 2". Russian keeps the short form, as the longer one was cut off. |
| Russian called a ship part both "часть" and "модуль". | One word. |
| The Spanish text of the Heavy Asteroid Hull technology promised three internal slots instead of two. | Corrected. The slot counts of all 37 hulls that a player can build were compared in English, German, Spanish, French and Russian. The German Logistics Facilitator had seven external slots instead of six. |
| French allowed six Interspecies Academies instead of seven. Russian asked for a stability above 5 at the drydock, where 5 is enough. | Corrected, after comparing small numbers, also those written as words, with the English in German, Spanish, French and Russian. |
| A Spanish error message was half in English, and a few texts had broken markup or punctuation. | Corrected. |

A spell-checker does not find a wrong word that is spelled correctly. No native speaker has reviewed this.
