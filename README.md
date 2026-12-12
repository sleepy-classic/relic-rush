# RELIC RUSH

Original Roblox exploration + extraction tycoon. You start with a field scanner and a hand
excavator in the Meadowlands, follow signals, dig relics out by hand, and decide what each find
becomes: cash, research, or a place in your outpost museum.

This repository contains **Milestone 1 and Milestone 2**, built as one playable project.

| Milestone | Scope | Status |
| --- | --- | --- |
| M1 | Meadowlands, tutorial, scanner, sites, extraction, relic generation, sell/research/display, cash, first upgrades | **Built** |
| M2 | 96-relic catalogue, research tree, field contracts, outpost upgrades, more site types | **Built** |
| M3 | Five more regions, region unlocks, transport | Data exists, all five marked `available = false`; the server refuses travel and the map says so |
| M4 | Co-op, visits, leaderboards | `LeaderboardService` is an unwired stub |
| M5 | Prestige, events, daily goals, monetization | `PrestigeService`, `EventService`, `PurchaseService` are unwired stubs |
| M6 | Audio, final art, launch config | Not started; there is no audio in this build |

No stub is connected to a remote action or a button. Nothing in the game claims that M3-M6 features
are running.

## Build

Rojo **7.4.4** (pinned). Luau **0.679** for the logic tests.

```bash
./tools/install_rojo.sh                 # downloads the pinned binaries into tools/
./tools/rojo build default.project.json -o RelicRush.rbxlx
```

`default.project.json` maps:

- `src/ReplicatedStorage/{Shared,Config,DataDefinitions,UIAssets}` + `Remotes` (Request RemoteFunction, Push RemoteEvent)
- `src/ServerScriptService/Main.server.lua`, `Services/`, `World/`
- `src/StarterPlayer/StarterPlayerScripts/ClientMain.client.lua` and `Controllers/`
- `StarterGui` with the eleven ScreenGuis (`MainHUD`, `MapUI`, `ScannerUI`, `ExtractionUI`, `CatalogueUI`, `EquipmentUI`, `ResearchUI`, `OutpostUI`, `ContractUI`, `ProfileUI`, `SettingsUI`)
- `Workspace` with `Regions`, `DiscoverySites`, `OutpostTemplates`, `NPCs`, `EventLocations`, StreamingEnabled
- `Lighting` with Atmosphere, Bloom and ColorCorrection

Built place: `RelicRush.rbxlx`, **277,974 bytes (271.5 KB)**, **46 scripts** (44 ModuleScripts,
1 Script, 1 LocalScript), sha256 `264b8b4b389d06b2ef950bf6b3dd34c2bcab3f61082639c57ec303b9d2ee20f7`.
A rebuild from the committed sources produces a byte-identical file.

Open it in Studio with **File → Open from File**, or use `./tools/rojo serve` with the Rojo plugin.

## What is in the build

**World.** Meadowlands is a 760 x 760 part-built region: grass ground, hills, a creek, four field
ruins, trees, border posts, a central outpost (tent, workbench, crates, shelf, beacon) and Ranger
Arden with a Talk prompt. Two zones: Survey Fields and Creek Dig. 24 hand-placed discovery sites
across all seven site types, each with its own part silhouette and a beacon tag. Sites deplete and
come back after 180 seconds.

**Loop.** Scan (server checks range, battery, cooldown, zone and distance) → walk to the claimed
site → dig (3 timing rounds, optional 2 careful rounds) → the server rolls rarity, relic, quality
and condition → sell, research or display → unlock the next zone → upgrade gear.

**Content.** 96 relics (12 in each of 8 families, all 8 rarity tiers), 7 site types, 30 equipment
upgrades in 5 lines, 14 research projects in 4 branches, 8 contract templates with 3 active slots,
8 outpost stations with 4 levels each, 8 personal outpost plots.

**Systems.** Server-authoritative cash, research, relics, rarity, quality, purchases, unlocks and
contract rewards. DataStore with retry/backoff, session locking, autosave every 120 s, save on
leave, BindToClose, data versioning and migration. A failed load never overwrites the cloud save;
the session plays without saving and says so.

## Tests run

```bash
python3 tools/verify_place.py     # place structure, services, non-empty sources, size
python3 tools/make_tests.py       # wraps the pure modules for the Luau CLI
./tools/luau tools/generated_tests.luau
python3 tools/check_wiring.py     # requires resolve, actions have handlers, stubs stay unwired
```

Last run (2026-12-12):

- `verify_place.py`: **PLACE OK** - 46 scripts, none with an empty Source, all six services, all 28
  required instance paths, 271.3 KB.
- `generated_tests.luau`: **1614 checks, 0 failures.** Covers catalogue counts and uniqueness, family
  and rarity coverage, Meadowlands pool size, rarity weight sums, published-odds accuracy from
  300,000 simulated rolls (58/24/12/4.5/1.5 with tolerance), luck shifting weights upward without
  adding tiers the region does not hold, fallback picking, quality/condition bounds, valuation
  monotonicity, stats aggregation, equipment/research/contract/station data integrity and the
  tutorial order.
- `check_wiring.py`: **WIRING OK** - 46 modules, all requires resolve, 22 remote actions all handled,
  every service with `Start()` is started, and the four milestone stubs are not wired to anything.
- Syntax: all 46 Lua files compile with `luau-compile`.

**Not tested:** I could not run Roblox Studio or the game client in this environment. Nothing here
has been played. The world layout, UI fit on a real phone, and the extraction feel need a Studio
playtest (see the playtest list below).

## Controls

- Touch: tap buttons. During extraction tap the big TAP bar.
- Keyboard: `M` map, `C` catalogue, `E` gear, `R` research, `O` outpost, `K` contracts, `P` profile,
  `Escape` closes, `Space` taps during extraction.
- Gamepad: D-pad/stick selects, `(A)` taps during extraction. The scan button is preselected.

## Economy and published odds

Starting cash $250, plus $200 and 15 research on tutorial completion. Meadowlands base odds:
Standard 58%, Unusual 24%, Rare 12%, Exceptional 4.5%, Legendary 1.5%. Luck multiplies the weight of
each tier above Standard by `(1 + luck)^(tier - 1)`; a region can only give tiers it lists, so
Meadowlands never produces Mythic or above. The map screen prints the same table the roll uses.

Sale price = `base x (0.55 + quality/100 x 0.85) x (0.50 + condition/100 x 0.80) x upgrade multiplier`.
Research points = `base research x (0.70 + quality/100 x 0.60) x upgrade multiplier`. The server and
the reveal card call the same `Shared/Valuation` function. Sells above $2,500 require a second press.

## Project layout

```
src/ReplicatedStorage/Shared      Util, Theme, Signal, Net, Stats, Valuation, RelicRoll
src/ReplicatedStorage/Config      Balance, Equipment, Research, Contracts, Regions, Outpost, Tutorial
src/ReplicatedStorage/DataDefinitions  Relics (96), Rarities (8), Families (8), SiteTypes (7)
src/ReplicatedStorage/UIAssets    UIBuild (panels, buttons, bars, chips)
src/ServerScriptService/Services  Security, PlayerData, Scanner, Extraction, Relic, Economy,
                                  Equipment, Research, Contract, Outpost, Region, Tutorial,
                                  Prestige*, Event*, Leaderboard*, Purchase*
src/ServerScriptService/World     WorldState, MeadowlandsBuilder, SiteBuilder, OutpostBuilder
src/StarterPlayer/.../Controllers App, HUD, Scanner, Extraction, Panels
tools/                            install_rojo.sh, verify_place.py, make_tests.py, check_wiring.py
```

`*` = clearly marked, unwired milestone stubs.

## Owner setup checklist (Roblox dashboard)

1. **Publish** the place as an Experience before testing saving. Studio needs *Game Settings → Security
   → Enable Studio Access to API Services* for DataStore to work in Studio.
2. **DataStore**: the game uses `RelicRush_Profiles_v2`. No extra setup is needed on production, but
   check the DataStore limits for your player count.
3. **Audio**: none exists in this build, so there are no audio assets or permissions to configure.
   Region music and SFX are scheduled for M6.
4. **Monetization**: `PurchaseService.PRODUCTS` is empty on purpose. Create real developer products
   and fill that table with real IDs; until then every receipt returns `NotProcessedYet` and no
   Robux is taken.
5. **Players**: 10-12 is a sensible maximum for this single-region build. StreamingEnabled is on.
6. **Test order**: open the place, check the tutorial, scan, dig, decide, buy an upgrade, unlock
   Creek Dig, open every panel, rejoin and confirm cash and relics persisted.

### Playtest list that still needs a human

- Tutorial from a fresh profile to step 7, plus Skip and Replay.
- Scan, dig and finish on a phone-width screen; check no button is under the Roblox controls.
- Buy an upgrade, unlock Creek Dig, upgrade a station, place and remove a museum display.
- Sell a find above $2,500 (confirm step), lock and unlock a relic.
- Rejoin; confirm inventory, cash, research, settings and tutorial state.
- Two players at once; confirm one claim belongs to one player.

## Known limits

- The extraction tap is validated against server elapsed time with a 0.3 bar tolerance. Rewards are
  server-rolled; a modified client cannot choose its relic, but timing input is inherently client-side.
- Museum collection milestones, daily/weekly goals and achievements are not implemented (M5).
- Outpost decoration placement, rotation and visiting other players' plots are not implemented (M4).
- No offline progress.
- Only one region is playable; the five others show their real names and lore but are locked.
