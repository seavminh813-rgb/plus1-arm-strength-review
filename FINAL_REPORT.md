# +1 ARM STRENGTH — CHATGPT REVIEW HANDOFF PACKAGE
**Project:** `+1 arm strengh` (Roblox Place ID `99830697594075`, Universe ID `10793273775`)
**Completed Milestones:** Phases 1–4B (MVP, Arena Polish, 5-Phase R15/R6 Punch, Rebirth Backend & UI), Phase 5A (Multi-World Architecture), Phase 5B (Expandable Training & Challenge Framework), Phase 5C (Reward Hardening & Economy Audit), Phase 5D (World 2 Economy, Equipment, Forge Tempering & Schema v4 + Live DataStore Verification), **Phase 6A (Figma Design System + Roblox UI Implementation)**.

---

## A. Figma Designs & Direct Frame Links
- **Primary Phase 6A Figma Project:** https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO
- **Design System Reference (Rebirth UI):** https://www.figma.com/design/qqsUEX7KqVMkYl3TzG2wFU

> **Sharing Note:** Figma's MCP API cannot toggle public link permissions programmatically. If you want to open the live Figma URLs directly, the creator should click **Share → Anyone with the link can view** in Figma. To guarantee immediate inspection without link permissions, **7 full-resolution PNG exports** are included directly in `1_Figma_Exports/`.

| Frame | Direct Figma Link | Exported PNG in Package |
| :--- | :--- | :--- |
| World 2 Upgrades (Desktop) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=1-35 | `1_Figma_Exports/01_World2_Upgrades_Desktop.png` |
| World Travel (Desktop) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=1-79 | `1_Figma_Exports/02_World_Travel_Desktop.png` |
| Foundry Equipment (Desktop) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=1-113 | `1_Figma_Exports/03_Foundry_Equipment_Desktop.png` |
| Forge Tempering (Desktop) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=1-167 | `1_Figma_Exports/04_Forge_Tempering_Desktop.png` |
| Progression HUD (Desktop 1280×720) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=2-2 | `1_Figma_Exports/05_Progression_HUD_Desktop.png` |
| Phone Portrait (390×844) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=2-38 | `1_Figma_Exports/06_Phone_Portrait_390x844.png` |
| Phone Landscape (844×390) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=2-75 | `1_Figma_Exports/07_Phone_Landscape_844x390.png` |
| Tablet (1024×768) | https://www.figma.com/design/LAyGcLJdBQG9t4R0tnVEvO?node-id=2-110 | *(Not exported — hit Figma Starter MCP call limit on the 8th export; frame exists in Figma)* |

---

## B. Live Roblox Studio Play-Mode Screenshots (`2_Roblox_Screenshots/` & `3_Before_After/`)
All screenshots were captured from the **running game in Play mode** (`Client` DataModel), not Edit mode:
1. `01_Player_HUD_Desktop.jpg` — Normal player third-person view with Progression HUD (`EvolutionProgress` + `W1: Meadow Plaza · R0 (1.00x)` + Strength / Spendable Wins / Cash / `UPGRADES` / `WORLDS (W1)` / `REBIRTH` / `AUTO`).
2. `02_Upgrades_Core_Tab.jpg` — Tabbed Upgrades Window (`Core` tab: Training Gloves Lv1–5, Strength Multiplier Lv1–5, Auto-Train).
3. `03_Upgrades_World2_Tab.jpg` — Tabbed Upgrades Window (`World 2` tab: Forged Gloves Lv6–10, Foundry Multiplier Lv6–10, W2 lock status).
4. `04_Upgrades_Equipment_Tab.jpg` — Tabbed Upgrades Window (`Equipment` tab: Volcanic Dumbbell, Magma Pull-Up Bar, Core Press Machine).
5. `05_Upgrades_Tempering_Tab.jpg` — Tabbed Upgrades Window (`Tempering` tab: Permanent Forge Tempering Lv1–5 pip meter, Wall Damage & Cash comparison boxes).
6. `06_World_Travel_Menu.jpg` — World Travel Window (`World 1: Meadow Plaza` vs `World 2: Volcanic Foundry`, showing `Lifetime TotalWins` separately from spendable `Wins`).
7. `07_Rebirth_Menu.jpg` — Rebirth Window (Current vs Next multiplier, STR/Wins requirements, Reset vs Kept Forever columns).
8. `3_Before_After/` — Side-by-side Phase 1 MVP (`01_BEFORE_Phase1_MVP_HUD_and_Arena.jpg`) vs Phase 6A (`02_AFTER_Phase6A_HUD_and_Arena.jpg`).

> **Mobile Capture Limitation:** Roblox Studio MCP does not expose a Device Emulator resolution-switch API, so live Play-mode captures are at desktop viewport (`1623×812`). Responsive layouts for Phone Portrait (`390×844`) and Phone Landscape (`844×390`) are exported in `1_Figma_Exports/` and implemented in `HUDClient.updateResponsiveLayout()`.

---

## C. Code & System Architecture (`4_Changed_Scripts/`)
All 13 live `.luau` scripts are exported directly in `4_Changed_Scripts/`:
- **Shared Configs (`ReplicatedStorage/Modules/`):** `GameConfig.luau`, `WorldConfig.luau`, `TrainingActivityConfig.luau`, `ChallengeConfig.luau`, `ShopUIKit.luau`.
- **Server Services (`ServerScriptService/`):** `GameServer.luau`, `PlayerDataService.luau` (Schema v4, **sole DataStore writer**), `WorldService.luau`, `TrainingService.luau`, `WallService.luau` (**sole wall damage/reward authority**), `ChallengeService.luau`, `UpgradeService.luau`.
- **Client UI (`StarterPlayer/StarterPlayerScripts/`):** `HUDClient.luau`.

### How the Systems Communicate
1. **Single DataStore Writer:** `PlayerDataService` (Schema v4, `UpdateAsync` with 180s lease + token fencing, ordered `MIGRATIONS[1..3]`, `RunTransaction` lock) replicates read-only attributes (`Strength`, `Cash`, `Wins`, `TotalWins`, `Rebirths`, `CurrentWorld`, `World2Unlocked`, `GlovesLevel`, `MultiplierLevel`, `World2EquipLevel`, `ForgeTemperingLevel`, `AutoTrainUnlocked`, `AutoTrainEnabled`) to the client.
2. **Server-Authoritative Remotes:** `HUDClient` never mutates stats or calculates authoritative payouts; it fires `PurchaseUpgrade`, `ToggleAutoTrain`, `RequestRebirth`, and `RequestWorldTravel`, and reacts to `FeedbackEvent` (`UpgradePurchased`, `UpgradeDenied`, `WorldUnlocked`, `WorldTraveled`, `WorldLocked`, `RebirthSuccess`, `RebirthDenied`, `WallReward`, `ArmEvolved`).
3. **Zero Duplication:** `TrainingService` handles both World 1/2 dummies and future equipment (`Dumbbell`, `PullUpBar`, `WeightMachine`); `WallService` is the sole wall-damage/reward authority; `ChallengeService` explicitly rejects `BreakableWall` so wall rewards can never double-pay.
4. **Backups Preserved:** All **9 backups** remain intact in `ServerStorage` (`Phase1_Backup` through `Phase6A_PreUI_Backup`).

---

## D. Blender Deliverables
- **Not applicable for Phases 5A–6A** (systems & UI phases only; no Blender models were created or modified).

---

## E. Phase 6A.1 QA Fixes, Runtime Test Results & Remaining Limitations (`5_Runtime_Test_Results/`)
### Phase 6A.1 Fixes Applied & Verified Live
1. **Phone Header Overlap Fixed (`HUDClient.luau`):** Split `EvolutionProgress` top row cleanly (`48%` left `TierHeader` / `52%` right `WorldRebirthMeta` with `TextTruncate.AtEnd`) and switched compact/phone viewports (`X < 900` or `Y <= 520`) to compact `W1 · R0 (1.00x)` format. Verified live: `HeaderNoOverlap=true (hdrRight=798 <= metaLeft=807)`.
2. **Auto-Train Duplicated Copy & Row Order Fixed (`HUDClient.luau`):** Set explicit `LayoutOrder` (`1=Training Gloves`, `2=Strength Multiplier`, `3=Auto-Train`) and replaced the duplicated Auto-Train bonus line with live `0.75s` interval + `ENABLED/DISABLED` status (`02_Upgrades_Core_Tab.jpg`).
3. **Active State Functional Evidence Captured (`08_World2_Unlocked_Active.jpg`, `09_Equipment_Owned_Active.jpg`):** Verified insufficient-Cash rejection (`Need $60 Cash!`), live World 2 active state (`W2: Volcanic Foundry · R1 (1.65x)`, `CURRENT WORLD`), Equipment `OWNED` / `$120.0K` affordable states, and Forge Tempering Lv2 (`+16% → +24%` Wall Damage, `+10% → +15%` Cash).
4. **Source Code Cleanup (`GameConfig.luau`, `PlayerDataService.luau`):** Updated outdated `Schema v3` header comments to `Schema v4` (0 logic changes; 10 backups preserved in `ServerStorage`).

### Runtime Test Summary
- **Live Isolated DataStore Test (`ArmStrength_PersistenceTest_Isolated_v1`):** **7/7 PASS** (Schema v4 save, uncached read-back, session locking, session release, cross-session reconnect, live v3→v4 migration, cleanup verified `NIL`).
- **Live Server & UI Integration Tests:** All **PASS** with **0 console errors**.

## F. Phase 6A.2 — Complete Mobile UI Overhaul & Automated 4-Resolution QA
### What Was Wrong With Old Mobile UI
- Phone Portrait (`390×844`) & Landscape (`844×390`) reused the 7-row vertical desktop left stack, overlapping the bottom-left thumbstick zone; `PUNCH!` sat on top of Roblox's bottom-right Jump button; Windows scaled down to `0.50x` causing tiny `7.5px` text and `<30px` tap targets.

### What Changed in Roblox (`StarterPlayerScripts/HUDClient.luau`, Backup `Phase6A2_PreMobileUI_Backup` = 11 total)
1. **Decoupled `StatsStack` & `ActionDock`** inside `ResponsiveStage` with 4 dedicated layout families (`PhonePortrait`, `PhoneLandscape`, `Tablet`, `Desktop`).
2. **Phone Portrait (`390×844`):** Compact top header (`Tier 1 · Beginner | W1 · R0 (1.00x)`), horizontal 3-stat bar under header (100% clear bottom-left joystick), right-edge 4-button mini-dock (`46px` tall), `PUNCH!` positioned strictly above the bottom-right Jump button (`y = -162`), and full-size `368×560` **ScrollingFrame** 1-column mobile menus (`~1.0x` scale, `>=14px` text, `>=48px` buttons).
3. **Phone Landscape (`844×390`):** Top-left horizontal 3-stat strip, compact center header, top-right 2×2 action grid (`44px` buttons), `PUNCH!` positioned left of Jump (`x = -148`), wide open center gameplay view, and `660×344` scrolling menus.
4. **Tablet (`1024×768`):** Dedicated balanced tablet proportions (`420×86` header, `186px` left rail, `PUNCH!` clear of Jump).
5. **Desktop (`1690×785`):** 100% regression-tested and preserved.

### Automated 4-Resolution Play-Mode QA Results (0 Console Errors)
| Resolution | Test Type | Result | Measured Checks |
| :--- | :--- | :---: | :--- |
| Desktop `1690×785` | **Actual Native Play Mode** | **PASS** | Header non-overlap, bounds, all 3 windows + Close buttons |
| Tablet `1024×768` | **Simulated Play-Mode Viewport** | **PASS** | Header, bounds, taps `>=44px`, joystick & jump clearance, windows |
| Phone Landscape `844×390` | **Simulated Play-Mode Viewport** | **PASS** | Header, bounds, taps `>=44px`, joystick & jump clearance, scrolling menus |
| Phone Portrait `390×844` | **Simulated Play-Mode Viewport** | **PASS** | Header, bounds, taps `>=46px`, joystick & jump clearance, 1-col scrolling menus |
| Native Studio Device Emulator | **BLOCKED (Tool Limitation)** | **BLOCKED** | Studio MCP has no Device Emulator resolution API |
| Figma Phase 6A.2 Updates | **BLOCKED (Rate Limit)** | **BLOCKED** | Figma Starter plan MCP tool call limit (`mcp_rate_limit_paywall`) |

### Phase 6A.2 Final Polish Fixes Verified Live
- **Phone Portrait World Travel Header Fixed (`12_Phone_Portrait_390x844_WorldTravel.jpg`):** Moved `TotalWins` cleanly underneath `"WORLD TRAVEL"` (`Title=26px`, synced `TitleShadow=26px`, `TotalWinsY=36px`, zero overlap: `TitleBottom=134 <= TotalWinsTop=134`).
- **Desktop Left-Rail Cropping Bug Fixed (`15_Desktop_Regression_HUD.jpg`):** Root cause was `UIScale` (`>1.0`) scaling a center-anchored `Size=(1,1)` `ResponsiveStage` past viewport bounds. Fixed via `stage.Size = UDim2.fromScale(1 / scale, 1 / scale)` so `DesktopStagePos=(0.0,0.0)` and `StatsX=14.6px`, `ActionX=14.6px` (`LeftCropped=false`).
- **All 3 Mobile Menus Verified Scrolling + Close Button (`50×50px`):** `Window_Upgrades` (`CanvasY=408`), `Window_WorldTravel` (`CanvasY=558 / WinY=456`), `Window_Rebirth` (`CanvasY=492 / WinY=462`).
- **Native Studio Device Emulator Attempted → Confirmed `BLOCKED`:** Inspected `list_plugin_guis`, `list_plugin_actions`, `capture_plugin_gui`, and `open_plugin` (`DeviceEmulation / Toggle`): toggle is disabled in Play mode and its `Standalone` toolbar GUI is not readable via `capture_plugin_gui`/`execute_luau`.

### Phase 6A.2 Live Screenshots Published
- `2_Roblox_Screenshots/10_Phone_Portrait_390x844_HUD.jpg`
- `2_Roblox_Screenshots/11_Phone_Portrait_390x844_Upgrades.jpg`
- `2_Roblox_Screenshots/12_Phone_Portrait_390x844_WorldTravel.jpg`
- `2_Roblox_Screenshots/13_Phone_Landscape_844x390_HUD.jpg`
- `2_Roblox_Screenshots/14_Tablet_1024x768_HUD.jpg`
- `2_Roblox_Screenshots/15_Desktop_Regression_HUD.jpg`

---

## G. Phase 6B — Quests, Achievements & Daily Login Rewards (Systems First + Responsive UI)

### 1. Skills & Vault Notes Actually Inspected & Applied
- **fwjelaa Vault (`C:/Users/User/.gemini/config/plugins/fwjelaa/fwjelaa vault/`):**
  - *Retention and Return Hooks* — daily/weekly cadence, no harsh streak-loss penalty for casual retention.
  - *Daily Rewards System End to End* — server UTC day index `math.floor(os.time() / 86400)`, mark-claimed-before-pay, zero client clock trust.
  - *Quests and Objectives* — decoupled gameplay event hooks outside combat loops, config-driven definitions.
  - *Testing Time-Based Features with a Controllable Clock* — optional server-only `nowUnix` parameter for deterministic UTC boundary & missed-day testing.
  - *Menu Archetypes - Shop Settings Codes Rewards* — compact 3-tab retention window with live `!` claimable badge.
  - Previously read skills: `fwjelaa-datastore-safety`, `fwjelaa-secure-remotes`, `fwjelaa-system-builder`, `fwjelaa-ui-builder`, `fwjelaa-figma`.
- **lihfolk Vault (`C:/Users/User/.gemini/config/plugins/lihfolk/LihFolk Vault V2/`):**
  - Matching retention, daily rewards, quests, controllable clock, and DataStore/remote safety notes.
  - Previously read skills: `roblox-datastore-safety`, `roblox-secure-remotes`, `roblox-system-builder`, `roblox-ui-builder`, `lihfolk-figma`, and `folk-pet-sim-ui` (`SKILL.md`, `STYLE.md`, `MOTION.md`, `PHONE.md`).

### 2. Unified Architecture & Schema v5 Persistence
- **Single DataStore Writer Preserved:** `PlayerDataService` remains the **only** DataStore writer. Extended cleanly from **Schema v4 → Schema v5** via deterministic `MIGRATIONS[4]` (auto-reconciles retroactive achievements `A_Str50`, `A_Str1K`, `A_Reb1`, `A_World2` for existing players without losing progress).
- **Atomic Reward Helper:** Added `PlayerDataService.GrantRewardsInData(data, cash, wins, strength)` used inside `RunTransaction` so every claim marks claimed **before** paying and increments `TotalWins` **exactly once** (triggering permanent World 2 unlock at `150 TotalWins`).
- **6 New Modules:**
  - `ReplicatedStorage/Modules/QuestConfig.luau` — 4 Daily Quests (`D_Train20`, `D_Strength100`, `D_Walls3`, `D_Upgrades2`) + 4 Weekly Quests (`W_Train150`, `W_Walls25`, `W_DailyClaim5`, `W_Rebirth1`), server UTC `GetDailyPeriod` & Monday-aligned `GetWeeklyPeriod`.
  - `ReplicatedStorage/Modules/AchievementConfig.luau` — 12 Permanent Achievements across 5 categories (`Strength`, `Walls`, `Upgrades`, `Rebirth`, `Exploration`).
  - `ReplicatedStorage/Modules/DailyRewardConfig.luau` — 7-Day schedule (`$150` → `$15,000 + 50 Wins` Grand Prize), policy `UTC_DAY_NO_STREAK_PENALTY` (missing a day resumes at the next unclaimed day; wraps Day 7 → Day 1).
  - `ServerScriptService/Modules/QuestService.luau` — Server-only `RecordEvent`, controllable-clock `EnsurePeriodsInData`, atomic `ClaimQuest` (auto-progresses Weekly `DailyQuestsClaimed`).
  - `ServerScriptService/Modules/AchievementService.luau` — Server-only `RecordMetric` (never resets on Rebirth), automatic `AchievementUnlocked` toast, atomic `ClaimAchievement`.
  - `ServerScriptService/Modules/DailyRewardService.luau` — Server-only `ClaimDaily` (zero client arguments trusted; client clock completely ignored).
- **Server Hooks & Remote Router:** Wired into `TrainingService`, `WallService`, `UpgradeService`, `GameServer` (single rate-limited `ClaimRetentionReward` remote at `4/s`, rejecting malformed payloads via `Remotes.RecordViolation`).
- **Backups Preserved (12 Total in `ServerStorage`):** `Phase1_Backup` through `Phase6B_PreRetention_Backup`.

### 3. UI Integration (Preserving Approved Phase 6A.2 HUD)
- Added **one compact `REWARDS` button** (`LayoutOrder = 5` in `ActionDock`) with a server-authoritative claimable count badge (`RetentionClaimableCount`).
- Added responsive 3-tab `Window_Retention` (`Quests`, `Achieve`, `Daily`) built on `ShopUIKit` with vertical scrolling, accessible `50×50` red `X` close button, and clean Portrait header (`SubInfo` hidden on `PhonePortrait` for zero overlap).
- **Live Screenshots Published:**
  - `2_Roblox_Screenshots/16_Phase6B_Desktop_Regression.jpg`
  - `2_Roblox_Screenshots/17_Phase6B_Quests_Tab.jpg`
  - `2_Roblox_Screenshots/18_Phase6B_Achievements_Tab.jpg`
  - `2_Roblox_Screenshots/19_Phase6B_Daily_Rewards_Tab.jpg`
  - `2_Roblox_Screenshots/20_Phase6B_Phone_Portrait_Rewards.jpg`

### 4. Honest Status Summary (`PASS` vs `BLOCKED`)
- **Backend, Security, Controllable-Clock Resets & Live Isolated DataStore (`ArmStrength_PersistenceTest_Isolated_v1`):** **17 / 17 PASS** (0 console errors; production player records untouched; isolated test key deleted & verified `NIL`).
- **4-Resolution UI Layout QA (`Desktop 1623×754`, `Tablet 1024×768`, `PhoneLandscape 844×390`, `PhonePortrait 390×844`):** **4 / 4 PASS** (Desktop native; Phone/Tablet via simulated Play-mode viewport stage).
- **Native Roblox Studio Device Emulator:** **BLOCKED** (Studio MCP does not expose a Device Emulator resolution toggle).
- **Figma MCP Phase 6B Frame Creation:** **BLOCKED** (Figma Starter plan MCP rate limit).

---

## H. Phase 7A — World 2: Volcanic Foundry (Spatial Relocation, Streaming Hardening & Functional Graybox)

### 1. Spatial, Terrain & Dependency Audit (Why `X=360` Was Replaced With `X=1400`)
- **Conflict Caught at Graybox Gate:** Original Phase 5A `W2_ORIGIN = (360, 0, 0)` physically overlapped **129 existing World 1 parts** (`Arena.05_GrayboxExpansion` / `06_ModularEnvironment.05_EastFinishDistrict` / `FarSea` extending to `X = 1062`).
- **Verified Relocation to `W2_ORIGIN = Vector3.new(1400, 0, 0)`:**
  - Full footprint audit (`X ∈ [1220..1620]`, `Y ∈ [-100..200]`, `Z ∈ [-180..180]`): **`0` overlapping BaseParts**, **`0` Terrain/water voxels**, **`203 studs`** clear of `FarSea`'s East edge (`X = 1062`).
  - Project-wide coordinate dependency scan across all scripts: **`0` hardcoded `360` world coordinates** outside `WorldConfig.luau:86`.
- **Streaming Hardening (`StreamingEnabled = true`, `StreamingTargetRadius = 1024`):**
  - Added `pcall(function() player:RequestStreamAroundAsync(worldCfg.SpawnCFrame.Position) end)` right before `char:PivotTo(worldCfg.SpawnCFrame)` in `WorldService.luau` so traveling 1,400 studs from World 1 pre-streams the destination deck before teleport.
  - Set `ModelStreamingMode = Enum.ModelStreamingMode.Atomic` on all 11 World 2 gameplay models (3 Dummies, 3 Equipment Stations, 5 Volcanic Walls).

### 2. Phase 7A Graybox Deliverables & Exact Changes
- **Backups Preserved:** **15** in `ServerStorage` (added `Phase7A_PreWorld2_Backup` & `Phase7A_PreRelocation_Backup`).
- **Workspace Container:** `Workspace.World2_VolcanicFoundry` (`100 BaseParts` total vs. `<= 650` budget, `0` unanchored, `6` local `PointLight`s with `Shadows = false`, global `Lighting` untouched).
  - `01_Layout`: Flat basalt/slate main plaza deck (`Y = 0`), raised `1.5-stud` Heavy Equipment Forge Deck + `0.75-stud` step, `W2_SpawnPad` (`1400, 0, 0`), `W1_ReturnPad` (`1400, 0, 22`), invisible perimeter safety walls.
  - `02_Primary` / `03_Scenery` / `04_Detail`: Central Foundry Fortress & Anvil Monument placeholder, `BREAK WALLS` Entry Arch (`16W × 14H`), zone signs, lava moat & stepped basalt cliff masses.
  - `TrainingDummies`: `W2_Dummy_1..3` (`+5 Base STR`, exact `WorldConfig` positions).
  - `TrainingActivities`: `W2_VolcanicDumbbell` (`+8`), `W2_MagmaPullUpBar` (`+14`), `W2_CorePressMachine` (`+24`).
  - `BreakableWalls`: `W2_Wall_1..5` (Basalt, Magma Brick, Titanium Alloy, Solar Crystal, Core Reactor) with `BreakablePart = true`, `WallPrompt`, and `WallStatusGui`.
- **Scripts Modified:**
  - `ReplicatedStorage/Modules/WorldConfig.luau` (`W2_ORIGIN = Vector3.new(1400, 0, 0)`).
  - `ServerScriptService/Modules/WorldService.luau` (added `RequestStreamAroundAsync` before `PivotTo`).
  - `StarterPlayer/StarterPlayerScripts/PunchClient.luau` (multi-world target scan + `TrainingActivities` + `ActivityHit` feedback; World 1 behavior 100% preserved).
- **Phase 7B Gate Respected:** Zero Phase 7B detailed voxel modeling or Blender production builds started; awaiting user approval to begin Phase 7B.

### 3. Phase 7A Live Play-Mode Screenshots & Spec Published
- `PHASE7_VOLCANIC_FOUNDRY_SPEC.md`
- `2_Roblox_Screenshots/00_Phase7_Visual_Reference.jpg` (Approved ChatGPT visual reference)
- `2_Roblox_Screenshots/21_Phase7A_Graybox_Spawn_Overview.jpg`
- `2_Roblox_Screenshots/22_Phase7A_Graybox_TopDown_Layout.jpg`
- `2_Roblox_Screenshots/23_Phase7A_Graybox_Training_And_Equip.jpg`
- `2_Roblox_Screenshots/24_Phase7A_Graybox_Volcanic_Walls.jpg`

---

## I. Phase 7B — Full Blender 5.3 Volcanic Foundry Rebuild (`6_Blender_Assets/`)

### 1. Skills & Playbooks Actually Inspected & Applied
- `C:/Users/User/.gemini/config/plugins/roblox-map-builder/skills/roblox-map-builder/SKILL.md` + `references/roblox_pipeline.md` (headless Blender modular `.glb` export, pivot-at-origin, `1 Blender meter = 1 Roblox stud`, collision proxy discipline, Studio 3D Importer boundary).
- `C:/Users/User/.gemini/config/plugins/fwjelaa/skills/fwjelaa-blender-modeling/SKILL.md` (hard triangle budgets `<= 20k` per mesh, transform baking, manifold geometry).
- `C:/Users/User/.gemini/config/plugins/lihfolk-stud-voxel/skills/lihfolk-stud-voxel/SKILL.md` (beveled stud-voxel proportions, recessed mortar/channels, controlled 60/30/10 palette).
- `C:/Users/User/.gemini/config/plugins/lihfolk/skills/lihfolk-worldbuilding/SKILL.md` (3-read silhouette, landmark framing, sightlines).
- `C:/Users/User/.gemini/config/skills/roblox-ai-dev-knowledge-system/01_SPECIALIZED_PLAYBOOKS/` (`03_MAP_ENVIRONMENT.md`, `04_BLENDER_ASSET_PRODUCTION.md`, `11_INTEGRATION_OPTIMIZATION_RELEASE.md`, `12_TESTING_SECURITY_QA.md`).

### 2. Blender 5.3.0 Production Deliverables
- **Blender Version Verified:** `Blender 5.3.0` (`hash 02f0899d78e3`), render engine `'BLENDER_EEVEE'`.
- **Master Scene:** `Plus1_ArmStrength_VolcanicFoundry_Master.blend` (`324,040 B`), organized into **11 clean collections** (`Terrain`, `Main_Architecture`, `Foundry_Fortress`, `Spawn_Plaza`, `Training_Area`, `Equipment`, `Wall_Destruction`, `Lava_Environment`, `Industrial_Props`, `Lighting_Props`, `Collision_Reference`).
- **22 Modular `.glb` Exports (`6_Blender_Assets/asset_manifest.json`):**
  - **Total Scene Budget:** `22,568 triangles` across all 22 assets (`largest mesh W2_Main_Architecture = 3,828 tris`, every asset well below Roblox's `20,000`-tri single-MeshPart limit).
  - **4 Hero Blender Assets:**
    1. `Hero_ForgedFist_AnvilMonument` (`968 tris`, centered at `(0, 0, -24)` local / `(1400, 0, -24)` world).
    2. `Hero_Volcanic_Dumbbell_Rack` (`524 tris`, `(-44, 1.5, -20)` local).
    3. `Hero_Magma_PullUp_Frame` (`696 tris`, `(-50, 1.5, 0)` local).
    4. `Hero_Core_Press_Machine` (`928 tris`, `(-44, 1.5, 20)` local).
  - **5 Modular Breakable Walls (`W2_Wall_1..5`):** Each cleanly split into `*_Frame` (`308 tris`, permanent) + `*_Breakable` (`792 tris`, tagged `BreakablePart = true` on import so `WallService` hides/respawns the breakable core cleanly without breaking the arch frame).
- **11 EEVEE `1280×720` QA Renders Published (`6_Blender_Assets/renders/01..11.png`):**
  - Visual QA Pass #1 caught 3 defects (floating crane jib gap, cropped pull-up bar top in close-up, and arch pier occlusion in Wall Lane view) — **all 3 fixed, re-exported, and visually verified in Pass #2**.

### 3. Honest Roblox Studio Import Status & Exact 3-Step Import Procedure
- **Installed & Compile-Verified in Studio:** `ServerStorage.VolcanicFoundry_ImportSetup` (`4_Changed_Scripts/ServerStorage/VolcanicFoundry_ImportSetup.luau`), backed up via `ServerStorage.Phase7B_PreBlenderRebuild_Backup` (**16 total backups** preserved). Tightened `WallStatusGui.MaxDistance` from `90` to `55` on active Phase 7A walls.
- **Platform Boundary (`BLOCKED — Manual Studio UI Step Required`):** Roblox Studio MCP does not expose an API to upload local `.glb` files into Roblox Cloud Asset IDs. Per `00_MASTER_CONSTITUTION.md` truthfulness rules, the 22 `.glb` meshes have **not** been uploaded to Roblox Cloud yet; the Phase 7A graybox remains safely live at `W2_ORIGIN = (1400, 0, 0)` until the creator imports the `.glb`s:
  1. In Roblox Studio, open **File → Import 3D**, multi-select all 22 files in `glb_exports/`, import with **Scale = Studs**, **Pivot = Scene Origin**, **Anchored**, **Keep Materials**, and move the imported models into `ServerStorage.VolcanicFoundry_Kit`.
  2. Run `require(game.ServerStorage.VolcanicFoundry_ImportSetup).AssembleStaging()` in Studio Command Bar and visually inspect / Play-test `Workspace.World2_VolcanicFoundry_Staging`.
  3. Run `require(game.ServerStorage.VolcanicFoundry_ImportSetup).SwapStagingToLive()` to swap the Blender World 2 live (automatically archiving the Phase 7A graybox into `ServerStorage.Phase7A_Graybox_Rollback`).

---

## J. Complete Stud UI Rebuild (Stud UI Clean Roblox Design System)

### 1. Skills & Reference Files Inspected
- Installed skill: `C:/Users/User/.gemini/config/skills/stud-ui-clean-roblox/` (`SKILL.md`, `src/StudUI.luau`, `src/StudMotion.luau`, `src/CheckUIIcons.luau`, `references/design-tokens.md`, `references/layouts-and-archetypes.md`, `references/motion-and-sound.md`, `references/icons-and-assets.md`, `references/icon-catalog.md`, `references/checklist.md`, `examples/01..06`, and reference screenshots `01`, `03`, `04`, `06`, `07`, `10`, `20`, `21`).
- Supporting UI guidance: `fwjelaa-ui-builder`, `roblox-ui-builder`, and `roblox-ai-dev-knowledge-system/01_SPECIALIZED_PLAYBOOKS/06_UI_UX.md`.

### 2. Modules Installed & Edit-Mode Architecture
- **Backup Created:** `ServerStorage.Phase8_PreStudUIRebuild_Backup` (**17 total backups** in `ServerStorage`; legacy `HUDClient` disabled for instant rollback, never overlapping the new UI).
- **Kit Modules Installed in `ReplicatedStorage`:** `StudUI.luau`, `StudMotion.luau`, `CheckUIIcons.luau` (46 curated, 100% verified `1st Outline` icons from `src/CheckUIIcons.luau`).
- **Reusable Edit-Mode Builder:** `ServerStorage.StudUIBuilder.luau` builds **8 `ScreenGui`s** (`2,817` total instances vs ~7,700 in the reference game) directly into `StarterGui` (zero per-spawn rebuilds):
  1. `ArmStrengthHUD` (DisplayOrder 4) — Evolution progress bar, 2×3 3D stud nav tiles + `Daily Rewards` wide button with pulsing `NotifBadge`s, lime `MoneyText` Cash + Strength + Spendable Wins + separate Lifetime `TotalWins`, and mobile-safe `PUNCH!` button (`PunchClient` contract 100% preserved).
  2. `MenuUpgrades` (DisplayOrder 10) — Procedural pink stud header, 4 chunky right-outside tabs (`Core`, `W2`, `Equip`, `Temper`), rarity `StudPanel` product cards with glossy purchase buttons.
  3. `MenuWorlds` (DisplayOrder 10) — Blue stud header, `Lifetime TotalWins` pill on header seam, lime `Meadow Plaza` vs amber `Volcanic Foundry` `StudPanel` cards.
  4. `MenuRebirth` (DisplayOrder 11) — Purple stud header, `Rebirth N` → `Rebirth N+1` lime stud panels, dual Strength & Spendable Wins progress bars, Resets vs Kept summary, and inline Confirm/Cancel flow.
  5. `MenuQuests` (DisplayOrder 11) — Gold stud header, `Daily` & `Weekly` chunky tabs, live progress bars & claim buttons.
  6. `MenuAchievements` (DisplayOrder 11) — Blue stud header, all 12 permanent milestones with category tags & progress bars.
  7. `MenuDaily` (DisplayOrder 11) — Blue stud header, 3×2 cyan/violet/amber stud tile grid + Rainbow Day 7 Hero Tile (`OP` sticker), spinning sunbursts, live `DailyRewardConfig` schedule.
  8. `Recompenses` (DisplayOrder 40, never hidden by `Motion.Window`) — Gold `StudPanel` Reward Banner + `ToastPill` notifications.
- **Runtime Controller:** `StarterPlayerScripts.StudHUDController.luau` wires all 8 `ScreenGui`s to `StudMotion` (hover `1.04–1.06`, press `0.92`, Back-Out release, bounce open/close, `BlurEffect` `18.0`, `FOV +8`, shared-table HUD hide/restore across direct menu switches, single `RenderStepped` idle loop) and all 5 server-authoritative remotes (`PurchaseUpgrade`, `ToggleAutoTrain`, `RequestRebirth`, `RequestWorldTravel`, `ClaimRetentionReward`).

### 3. Live Play-Mode QA & Visual Bugs Caught + Fixed
- **Visual Catch #1 (Fixed):** `MenuUpgrades` private external `ShopHeader` / rarity panel textures did not load in this place → replaced with procedural pink stud header and procedural rarity `UI.StudPanel`s, re-verified in `26_StudUI_Upgrades_Core.jpg`.
- **Runtime Catch #2 (Fixed):** Direct menu switching (`MenuUpgrades → MenuWorlds → Close`) left `ArmStrengthHUD` hidden due to per-window `hidden` tables → fixed in `StudMotion.Window` via shared `sharedHidden` table, verified `HUDRestored=true | BlurAfterClose=0.0`.
- **Live Server Rejection & 4-Viewport QA:** `0 console errors`; insufficient Cash (`Need $3200 Cash!`), locked World 2 (`Need 150 Lifetime TotalWins for Volcanic Foundry!`), and `PhonePortrait (390×844)`, `PhoneLandscape (844×390)`, `Tablet (1024×768)` all `InBounds=true`, `JoyClear=true`, `Punch >= 52px` tall.
- **Honest Blockers:** Native Studio Device Emulator GUI toggle & Figma Starter MCP rate limit remain `BLOCKED` (real-device phone testing not performed).

### 4. Critical Hotfix Verified Live (`ClaimRetentionReward` Payload Contract)
- **Bug Fixed:** Updated all 3 claim calls in `StarterPlayerScripts/StudHUDController.luau` from separate arguments to the exact single-table contract expected by `ServerScriptService.GameServer`: `{ Kind = "Quest", Id = qId }`, `{ Kind = "Achievement", Id = aId }`, `{ Kind = "Daily", Id = d }`.
- **Backup Created:** `ServerStorage.Phase8_PreClaimFix_Backup` (**18 total backups** preserved).
- **Verified Live in Play Mode:** Live Daily Quest claim (`D_Strength100`: `Cash 630 -> 880 (+250)`, `Wins 12 -> 14 (+2)`, `TotalWins 12 -> 14`, UI `CLAIM! -> CLAIMED`, Banner `QUEST CLAIMED!`), repeated/incomplete/locked/same-day-spoofed claims all rejected server-side (`0` duplicate payouts), isolated Weekly Quest + Achievement Rebirth permanence + Daily anti-spoof Day 7 -> Day 1 all `PASS`, and full UI regression (`0` duplicate GUIs, `6/6` menus fit at all 4 resolutions, `HUD=true` after direct menu switch + close, `0` game errors/warnings).
