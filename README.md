# RELIC RUSH

Original Roblox exploration + extraction tycoon. You start with a field scanner and a hand
excavator in the Meadowlands, follow signals, dig relics out by hand, and decide what each find
becomes: cash, research, or a place in your outpost museum.

This repository contains **Milestones 1 to 5** and the **M6 first-session polish**, built as one
playable project.

| Milestone | Scope | Status |
| --- | --- | --- |
| M1 | Meadowlands, tutorial, scanner, sites, extraction, relic generation, sell/research/display, cash, first upgrades | **Built** |
| M2 | 96-relic catalogue, research tree, field contracts, outpost upgrades, more site types | **Built** |
| M3 | Five more regions, region unlocks, transport, region contracts and progress | **Built** |
| M4 | Co-op, visits, leaderboards | **Built** |
| M5 | Prestige, server events, daily and weekly goals | **Built**; `PurchaseService` (optional monetization) is still an unwired stub |
| M6 | First-session polish: tutorial arrow, objective chain, interface sounds, settings, loading cover, camera intro | **Built**; final art, music and launch config are still open |

No stub is connected to a remote action or a button. Nothing in the game claims that the remaining
M5 monetization or M6 features are running.

## Build

Rojo **7.4.4** (pinned). Luau **0.679** for the logic tests.

```bash
./tools/install_rojo.sh                 # downloads the pinned binaries into tools/
./tools/rojo build default.project.json -o RelicRush.rbxlx
```

`default.project.json` maps:

- `src/ReplicatedStorage/{Shared,Config,DataDefinitions,UIAssets}` + `Remotes` (Request RemoteFunction, Push RemoteEvent)
- `src/ServerScriptService/Main.server.lua`, `Services/`, `World/`
- `src/StarterPlayer/StarterPlayerScripts/ClientMain.client.lua`, plus `Controllers/` mapped into
  `ReplicatedStorage/Client/Controllers` so every built place carries the controller tree
- `StarterGui` with the eleven ScreenGuis (`MainHUD`, `MapUI`, `ScannerUI`, `ExtractionUI`, `CatalogueUI`, `EquipmentUI`, `ResearchUI`, `OutpostUI`, `ContractUI`, `ProfileUI`, `SettingsUI`)
- `Workspace` with `Terrain` (`Clouds`), `Regions`, `DiscoverySites`, `OutpostTemplates`, `NPCs`, `EventLocations`, StreamingEnabled
- `Lighting` with Future technology, Sky, Atmosphere, Bloom and ColorCorrection

Built place: `RelicRush.rbxlx`, **420,443 bytes (410.6 KB)**, **60 scripts** (58 ModuleScripts,
1 Script, 1 LocalScript). A rebuild from the committed sources produces a byte-identical file.
The client creates a missing ScreenGui in PlayerGui itself, so the UI still loads if the
StarterGui copy does not arrive.

Open it in Studio with **File → Open from File**, or use `./tools/rojo serve` with the Rojo plugin.

## What is in the build

**World.** Six part-built regions, 780-800 studs square, each with its own palette, five real
landmarks, a spawn pad with a sign, a return gate, a route between them, a border ridge and 20
discovery sites. The five expansion regions have their own art pass: dunes and a collapsed caravan,
snow and ice masts, jungle roots and a fallen statue, lava cracks and metal pylons, or floating
stones and a star field. Fog, atmosphere colour and density change when the player travels, and
the outpost mood returns on the way back. Meadowlands keeps its 24 hand-placed
sites, outpost and two zones. Dustfall Desert has dunes and buried ruins and a sandstorm that cuts
scan range; Frostline has ice spires and huts and needs a Thermal Field Suit past the far cliffs;
Overgrown Ruins hides a wall maze with a Vine Gate that opens after two surveys; Voltic Basin drains
coolant unless heat gear is worn; Astral Crater has a low-gravity bowl and needs the Anomaly Lens
for the Crater Core. Five transport pads at the outpost show each region, its cost and its unlock
requirement before travel. Sites deplete and come back after 180 seconds.

**Loop.** Scan (server checks range, battery, cooldown, zone and distance) → walk to the claimed
site → dig (3 timing rounds, optional 2 careful rounds) → the server rolls rarity, relic, quality
and condition → sell, research or display → unlock the next zone → upgrade gear.

**Content.** 145 relics (8 families, all 8 rarity tiers) across six regional pools, 7 site types,
36 equipment upgrades in 7 lines, 19 research projects in 5 branches, 23 contract templates
(15 regional) with 3 active slots, 8 outpost stations with 4 levels each, 8 personal outpost plots.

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

- `verify_place.py`: **PLACE OK** - 60 scripts, none with an empty Source, all six services, all 32
  required instance paths, 410.6 KB. It walks the require graph from `ClientMain` and `Main.server`,
  checks that every ScreenGui the client builds exists and has no bare `WaitForChild`, and checks
  that `Clouds` sits under `Workspace.Terrain`.
- `generated_tests.luau`: **2756 checks, 0 failures.** Covers catalogue counts and uniqueness, family
  and rarity coverage, every region pool (10+ relics, 6+ families, a candidate for every published
  tier at every site type), odds summing to 10000 with rarer tiers growing by depth, rarity
  accuracy from 300,000 simulated rolls, luck shifting weights upward without adding tiers the
  region does not hold, region site plans (count, bounds, landmark keep-out, blocked ground, a gate
  within 320 studs of spawn), heavy relics, transport and hazard gear, research reveals, regional
  contracts, weather, coolant, region progress, fallback picking, quality/condition bounds,
  valuation monotonicity, stats aggregation and the tutorial order.
- `check_wiring.py`: **WIRING OK** - 53 modules, all requires resolve, 23 remote actions all handled,
  every service with `Start()` is started, and the four milestone stubs are not wired to anything.
- Syntax: all 53 Lua files compile with `luau-compile`.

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
src/ReplicatedStorage/Shared      Util, Theme, Signal, Net, Stats, Valuation, RelicRoll,
                                  RegionPlanner, RegionProgress, Weather, Coolant
src/ReplicatedStorage/Config      Balance, Equipment, Research, Contracts, Regions, Outpost, Tutorial
src/ReplicatedStorage/DataDefinitions  Relics (145), Rarities (8), Families (8), SiteTypes (7)
src/ReplicatedStorage/UIAssets    UIBuild (panels, buttons, bars, chips)
src/ServerScriptService/Services  Security, PlayerData, Scanner, Extraction, Relic, Economy,
                                  Equipment, Research, Contract, Outpost, Region, Tutorial,
                                  Gravity, Prestige*, Event*, Leaderboard*, Purchase*
src/ServerScriptService/World     WorldState, MeadowlandsBuilder, RegionBuilder, RegionArt,
                                  LandmarkKit, TravelHub, SiteBuilder, OutpostBuilder,
                                  BuildKit, DetailKit (paving, walls, arches, props), WorldPalette
src/StarterPlayer/.../Controllers App, HUD, Scanner, Extraction, Atmosphere, Panels (mapped to ReplicatedStorage)
tools/                            install_rojo.sh, verify_place.py, make_tests.py, check_wiring.py,
                                  make_art_check.py (outpost + five regions)
```

`*` = clearly marked, unwired milestone stubs.

## Owner setup checklist (Roblox dashboard)

1. **Publish** the place as an Experience before testing saving. Studio needs *Game Settings → Security
   → Enable Studio Access to API Services* for DataStore to work in Studio.
2. **DataStore**: the game uses `RelicRush_Profiles_v2`. No extra setup is needed on production, but
   check the DataStore limits for your player count.
3. **Audio**: every cue uses a sound that ships inside the Roblox client (`rbxasset://sounds/...`),
   so there is nothing to upload and no permission to configure. Sound has a mute toggle in
   Settings, saved with the profile.
4. **Monetization**: `PurchaseService.PRODUCTS` is empty on purpose. Create real developer products
   and fill that table with real IDs; until then every receipt returns `NotProcessedYet` and no
   Robux is taken.
5. **Players**: 10-12 is a sensible maximum for this build. StreamingEnabled is on.
6. **Test order**: open the place, check the tutorial, scan, dig, decide, buy an upgrade, unlock
   Creek Dig, open every panel, rejoin and confirm cash and relics persisted.

### Playtest list that still needs a human

- Tutorial from a fresh profile to step 7, plus Skip and Replay.
- Scan, dig and finish on a phone-width screen; check no button is under the Roblox controls.
- Buy an upgrade, unlock Creek Dig, upgrade a station, place and remove a museum display.
- Sell a find above $2,500 (confirm step), lock and unlock a relic.
- Rejoin; confirm inventory, cash, research, settings and tutorial state.
- Two players at once; confirm one claim belongs to one player.

## Look pass (materials, shapes, light)

A look-only rebuild. No balance, odds, relic table, price, save value, remote, HUD layout,
tutorial step or control changed.

- `World/DetailKit` is the shared look kit: paving with joints, brick walls with a cap course
  and panel bays, pillars, round arches, door and window frames, crates, barrels, lamp posts,
  banners, rope, rubble and contact shadows.
- Outpost: brick walls, cobble paving, a lit gate arch, a hero relic display over the door,
  crates, barrels, rope, banners and rubble. The plot has a walled cobble yard and a glowing
  relic machine on a dais under an iron gantry.
- Regions: the flat inner plate is now a jointed surface built from repeating detail
  (sand ripples, snow crust and ice sheets, mossy flagstones, cracked basalt with glowing
  seams, dark plates with crystal dust), plus 18 clutter pieces per region from 5 kinds,
  shaped gates and spawn approaches, and one lit landmark each.
- Lighting: `Future` technology, a warm key, a cool fill and one coloured rim per region
  (amber, ice blue, green, red-orange, violet). Bloom is on light sources only.
- Budgets: shared outpost 580 parts, personal plot 502, regions 1,544 to 1,640 parts each
  (cap 6,000), 22 lights at the outpost and 9 to 12 per region (cap 20). StreamingEnabled on.

The art check now proves, per region: 120+ ground detail parts in 3+ materials and 2+ tints,
12+ clutter parts in 3 to 5 kinds, under 3,600 parts, under 20 PointLights, a light on every
landmark, plus the outpost material and hero-shot rules.

## Juice pass (feedback and motion)

Feedback only: no rule, odd, price, relic table, save value, remote or HUD layout changed.

| Effect | What happens | Budget |
| --- | --- | --- |
| Dig | One dirt puff and a short mound shake per round, a 12-segment progress ring around the mound, a sparkle burst at the finish | dust 16, sparks 24, ring 12 segments |
| Loot | The relic rises out of the ground, spins in its rarity colour with a light, then flies to the player in 1.3 s. A tap skips it | relic 2 |
| Rarity | Burst colour, 1-5 stars and one quiet cue per rarity | 3 cue steps |
| Machines | One looping motion per station (gear spin, hammer pump, lamp pulse) and a dust puff at the end of each cycle | machine dust 8 |
| Travel | Short fade and a region name card on arrival, under 1 s, plus a soft whoosh | UI only |
| Counter | Coin pop and a gold flash on the cash counter when a sale pays | coin 6 |

- One shared tick: `Controllers/Motion.lua` owns the only `Heartbeat` connection in the game. Every
  motion registers a step there.
- Every prop is built once at boot in a fixed pool (`Shared/EffectPool.lua`, caps in
  `Shared/Juice.lua`). A full pool reuses the next item; it never builds one.
- The client prints `[RelicRush Effects] boot: pools ... tick 1` on join.
- `tools/check_wiring.py` proves the cap and the rule: each pool reads its cap from `Juice.limits`,
  the caps total 57, and no `Instance.new` sits outside a boot-time builder.

## Known limits

- The extraction tap is validated against server elapsed time with a 0.3 bar tolerance. Rewards are
  server-rolled; a modified client cannot choose its relic, but timing input is inherently client-side.
- Museum collection milestones, daily/weekly goals and achievements are not implemented (M5).
- Outpost decoration placement, rotation and visiting other players' plots are not implemented (M4).
- No offline progress.
- Region unlocks gate on cash, gear and a research route node. Travel between regions has a
  cooldown that only the Route Chart upgrade shortens.
- Sandstorms, coolant and low gravity are server rules. They are not tested in Studio yet.
