# RELIC RUSH — build spec (from the owner's master prompt)

Build a complete, original, playable Roblox experience called RELIC RUSH. Not a design doc, not a mockup: the actual project with world, gameplay, UI, scripts, progression, saving, multiplayer features, effects and tests.

It must have its own identity. Do not copy another game's maps, models, UI, names, branding, animations or exact mechanics.

Genre: exploration simulator + extraction tycoon + collection + incremental progression.
Core fantasy: start with a tiny field kit, end with a huge relic research and extraction empire. Fun on mobile first, PC and console supported.

## 1. Core loop
1. Travel to a dig site or exploration zone.
2. Use a tool or machine to scan, locate, excavate or recover relics.
3. Choose during extraction: quick recovery for a smaller reward, or a longer careful recovery for better quality and condition.
4. Bring relics back to the outpost.
5. Choose to sell for cash, research for permanent progress, or display in the collection.
6. Spend cash on better tools, machines, storage, transport, outpost upgrades.
7. Unlock new regions with different terrain, hazards, relic families and extraction challenges.
8. Complete research sets, contracts and collections.
9. Reset selected progression through Expedition Prestige for permanent bonuses and specializations.

The differentiator is player-driven extraction and relic decisions — not egg opening, pet rolling or standing beside an automatic money generator. Every system must connect to this loop.

## 2. First 10 minutes (tutorial)
Arrive at a small starter outpost -> meet a friendly field researcher NPC -> receive a basic scanner and hand excavator -> follow a short signal trail -> scan the ground and identify a buried object -> complete a simple extraction -> return to the outpost -> choose sell, research or display the first relic -> buy the first meaningful tool upgrade -> unlock the first extra dig zone.
Clear objective text, world markers, highlights, short dialogue, visible progress tracker. Tutorial can be replayed or skipped. Never trap the player in dialogue.

## 3. Exploration and scanning
- Each region has multiple discoverable signal locations.
- Scanner shows signal strength and direction; strength changes as the player moves.
- Different relic families have different signal patterns.
- Some sites need upgraded scanner range or specialist modules.
- Scanning uses a small battery charge or short cooldown — convenient, not frustrating.
- Clear visual and audio cue on a valid signal.
- The server validates discovery location and reward.
- Site types: surface finds, buried deposits, ancient structures, crystal seams, fossil beds, damaged research caches, unstable anomaly sites. Varied and recognizable, not identical points.

## 4. Extraction gameplay (signature interaction)
Short, skill-based, readable on a phone: scan and identify -> pick a tool or method -> complete a timing, alignment, pressure or stability interaction -> decide to finish fast or spend more time for better recovery -> receive a relic with generated quality and condition.
Accessible: alternate simplified controls and settings for players who need them.
Outcomes affect condition, research value, sale value, bonus materials, contract progress. Do not make it unfairly reflex-dependent; upgrades make extraction more forgiving without guaranteeing the rarest finds.

## 5. Relic catalogue — at least 80 original relics
Families: ancient instruments, lost expedition equipment, fossils and preserved specimens, meteor fragments, crystal artifacts, mechanical devices, forgotten cultural objects, anomaly fragments.
Each relic: original name and description, original icon and 3D model, regions and site types, rarity tier, base sale value, research points, quality and condition range, collection-set membership, visual identity and a small effect where appropriate.
Rarity tiers: Standard, Unusual, Rare, Exceptional, Legendary, Mythic, Exotic, Unknown.
Publish clear discovery odds or probability ranges. Do not misrepresent probabilities. Luck and equipment improve odds inside a balanced server-calculated system.
Catalogue shows: found relics, unfound silhouettes, region of origin, best known quality, total discoveries, collection completion, research status, favourites.

## 6. Sell, research, display
- Sell: immediate cash; price from rarity, quality, condition and upgrades; show the full calculation before confirming a valuable find.
- Research: awards research points and permanent progress; unlocks scanner modules, site information, recipes, region access; state clearly whether the relic is consumed or kept.
- Display: places the relic in the outpost museum with name, rarity, quality and discovery details; collection milestones give cosmetics, titles and modest bonuses.
Lock or favourite important relics to prevent accidental selling. Confirm high-value items.

## 7. Equipment — at least 30 upgrades
Scanners: Field Scanner, Echo Scanner, Deep Signal Scanner, Spectral Scanner, Quantum Array, Anomaly Tracker.
Extraction tools: Hand Excavator, Precision Pick, Powered Drill, Stabilized Extractor, Resonance Cutter, Deep-Core Rig.
Support: Field Backpack, Reinforced Storage, Portable Generator, Survey Drone, Recovery Cart, Advanced Transport Vehicle.
Each upgrade: price and unlock requirement, clear stat changes, visible model or appearance change where appropriate, comparison before purchase, server-side validation.
Stats: scan range, signal clarity, scan cooldown, extraction stability, extraction speed, carry capacity, battery capacity, relic condition bonus, transport capacity.
Show the most important benefit in plain language.

## 8. Outpost tycoon
Every player owns a personal outpost: start with a tent, workbench, storage crate and display shelf; grow it into a research base.
Upgradeable stations: Research Lab, Relic Appraisal Desk, Storage Vault, Tool Workshop, Power Station, Transport Garage, Museum Gallery, Expedition Planning Room.
Players can place and rotate approved decorations, expand rooms and display areas, visit other players' outposts, inspect public collections, show off rare finds, and pick themes and cosmetic styles.
Not a passive-income-only system: its purpose is to support, organize and showcase active exploration.

## 9. Regions — at least six, visually distinct
Each with unique layout, atmosphere, music, site types, relic family, progression gate and challenge.
1. MEADOWLANDS — green hills, old ruins, surface finds and basic buried relics, tutorial and beginner contracts, accessible paths, central starter outpost.
2. DUSTFALL DESERT — dunes, buried structures, dry canyons; fossils, ancient instruments, sealed caches; sandstorm event changes scan conditions.
3. FROSTLINE — snowy cliffs, frozen caves, abandoned research huts; preserved specimens and ice-locked artifacts; cold-weather equipment progression.
4. OVERGROWN RUINS — dense vegetation, collapsed temples, hidden chambers; mechanical relics and ancient devices; navigation challenges.
5. VOLTIC BASIN — volcanic rock, mineral fields, geothermal facilities; crystal relics and heat-resistant materials; readable, non-graphic hazards.
6. ASTRAL CRATER — meteor landscape, low-gravity sections, glowing minerals; anomaly fragments and exotic relics; endgame equipment.
Regions must be explorable, with landmarks, shortcuts, secrets and optional challenge sites — not small rooms with shops.

## 10. Contracts, research, long-term goals
Field contracts: recover a relic family, survey N locations, recover items above a quality, complete a region expedition, deliver materials to an NPC.
Research projects: complete family records, unlock scanner modules, reveal site types, improve appraisal knowledge, unlock region access.
Collection milestones: find a percentage of a region's relics, discover one of each rarity, complete museum sets, recover an exceptional-quality relic.
Daily and weekly objectives, but core progression must not depend on logging in daily.

## 11. Expedition events (server-scheduled, with timers, rules, rewards)
Meteor Shower (temporary anomaly sites), Sandstorm Survey (special desert signals), Research Convoy (co-op shared shipment), Ancient Site Opening (limited-time group area), Double Research Weekend.
Events add variety without making ordinary play pointless.

## 12. Multiplayer and co-op
Solo and co-op: join a friend's expedition, shared site objectives, group survey contracts, public outpost visits, player profiles, global leaderboards, server events, optional co-op recovery bonuses.
Trading, if built, is a later milestone and must be secure: both players add items, both see the exact final offer, both confirm, items locked during the transaction, server validates ownership and completes atomically, disconnects cancel safely, completed trades logged. Do not build trading before ownership and saving are reliable.

## 13. Economy and balancing
Cash (sell relics, contracts), Research Points (researching), optional prestige tokens.
Cash buys equipment, outpost upgrades, transport, region access. Research Points unlock permanent knowledge and specialist modules.
One balancing config module for relic values, discovery probabilities, region unlock costs, upgrade costs, contract rewards, research requirements, prestige requirements.
Avoid exponential prices that stall progression. Test the first 30 minutes, the first hours, and long-term. Rare finds must not be the only way to earn money; common finds and contracts stay useful.

## 14. Expedition Prestige
Optional long-term reset. Before confirming, show exactly what resets, what stays, what permanent bonuses are awarded, what new content opens.
Rewards: research efficiency, scanner specialization points, cosmetic badges, new contract categories, extra outpost customization.
Never reset paid entitlements or permanent cosmetics. Optional and worthwhile, not mandatory.

## 15. UI and UX
Premium, readable, exploration-tech identity: deep charcoal and slate surfaces, warm amber and teal accents, subtle map-grid and instrument details, clear typography, restrained glow, strong contrast, consistent icons, quick transitions.
HUD: cash, research points, current region, scanner status, backpack capacity, active objective, event indicator.
Navigation: Map, Equipment, Relic Catalogue, Research, Outpost, Contracts, Profile, Settings.
Complete functional screens: HUD, map and region select, scanner interface, extraction interaction, relic discovery reveal, appraisal and sell/research/display choice, equipment shop, upgrade comparison, relic catalogue, research tree, outpost building, contracts, event details, profile and leaderboards, settings.
Every visible button must work. No decorative controls that look interactive. Loading, empty, error and confirmation states.
Support iPhone, Android, tablet, PC and console. Respect safe areas, avoid overlapping Roblox controls, large touch targets, alternate controls for minigames.

## 16. Art, animation, audio
Original coherent style: recognizable silhouettes for relics and machines, strong region landmarks, optimized outposts, clear rarity and quality presentation, distinct discovery effects.
Animations: scanner pulse, signal lock-on, excavation and recovery, relic reveal, appraisal, machine upgrades, outpost construction, region travel.
Audio: unique ambient music per region, scanner pings that change with signal strength, extraction feedback, relic reveal sounds, purchase feedback, UI sounds, event announcements. Original or properly licensed assets only.

## 17. Fair monetization
Full core loop playable free. Optional: outpost cosmetic themes, extra cosmetic display options, additional saved equipment loadouts, VIP title and effects, convenience that does not dominate progression. Show exact duration and effect before any temporary boost purchase.
Do not sell paid random relic rolls. Do not promise guaranteed rare items. Disclose purchase contents. Use MarketplaceService securely. Placeholder product IDs until the owner configures real ones — never invent IDs.

## 18. Data saving and reliability
Persist: cash, research points, relic inventory and discovery records, best quality, equipment and upgrades, region unlocks, research progress, outpost layout and upgrades, contracts and achievements, prestige progress, settings and tutorial status, timestamps for offline calculations.
Automatic periodic saves, save on exit, BindToClose, retry with backoff, data versioning and migration, session locking, never overwrite valid data with defaults after a failed load, handle throttling, keep critical transactions atomic or recoverable.
Offline progress limited, transparent, from trusted timestamps, capped, never awarded twice.

## 19. Security
Server-authoritative for cash, research points, relic generation, rarity and quality, inventory ownership, equipment purchases, region unlocks, contract rewards, prestige, trading, marketplace receipts.
Validate every remote: argument types and ranges, player state and distance, cooldowns, rate limits, costs and requirements on the server, no duplicate reward claims, log suspicious patterns. Do not expose server-only data or secret probability math.

## 20. Performance
Mobile first: StreamingEnabled where appropriate, efficient models, limited particles, reusable UI components, event-driven UI updates, sensible server intervals, minimal remote traffic, efficient region loading, cleanup of temporary objects and connections. No expensive per-frame loops where not needed.

## 21. Structure
ReplicatedStorage: Shared, Config, DataDefinitions, Remotes, UIAssets, Client/Controllers.
ServerScriptService/Services: PlayerDataService, DiscoveryService, ScannerService, ExtractionService, RelicService, EconomyService, EquipmentService, ResearchService, OutpostService, ContractService, RegionService, PrestigeService, EventService, LeaderboardService, SecurityService, PurchaseService.
StarterPlayer/StarterPlayerScripts: ClientMain only; Controllers map into ReplicatedStorage/Client/Controllers. StarterGui: MainHUD, MapUI, ScannerUI, ExtractionUI, CatalogueUI, EquipmentUI, ResearchUI, OutpostUI, ContractUI, ProfileUI, SettingsUI.
Workspace: Regions, DiscoverySites, OutpostTemplates, NPCs, EventLocations.
Keep config and content data separate from service logic. Clear naming, comments on complex systems, consistent error handling.

## 22. Testing and acceptance
A release candidate must show: a new player joins and completes the tutorial; scanning finds valid sites; extraction works on touch and mouse; the server generates and validates rewards; sell/research/display work; cash and research awarded once; equipment purchases validate and persist; regions unlock; outpost upgrades and displays work; contracts and milestones award; prestige shows accurate reset info; data persists after rejoin; offline progress capped and not double-claimed; multiple players explore together; remotes cannot create currency or items; mobile UI usable without overlapping controls; no critical output errors.
Edge cases: disconnect during extraction, disconnect during a transaction, DataStore failure or throttling, server shutdown during save, invalid or repeated remote requests, two players on one shared event, selling a locked or nonexistent relic. Fix critical issues before calling it complete.

## 23. Build order (each milestone playable and tested)
M1 Playable core: starter region, tutorial, scanner, discovery sites, extraction, relic generation, sell/research/display, cash and basic equipment upgrades.
M2 Progression: relic catalogue, research tree, contracts, outpost upgrades, more relics and site types.
M3 World expansion: more regions, region unlocks, transport upgrades, region-specific relics and challenges.
M4 Multiplayer: co-op expeditions, shared objectives, outpost visits, leaderboards.
M5 Long-term: prestige, events, daily and weekly goals, achievements, optional monetization.
M6 Polish and release: final art and audio, mobile optimization, security review, data reliability, regression testing, launch config.
Do not build six empty regions before the core loop works. A small, polished, fully playable first region is the required foundation.

## 24. Final delivery
Actually build it. Do not claim a feature is complete unless implemented and tested. Report: what was built, how to open and run it, what was tested and the results, known bugs or incomplete features, IDs/permissions/config the owner must supply, and the steps to publish a private test then launch publicly.

FINAL: make exploration and extraction the heart of the game. Do not turn it into a generic egg-opening, pet-rolling or idle-clicker clone.
