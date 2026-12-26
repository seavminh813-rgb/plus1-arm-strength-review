# +1 ARM STRENGTH — PHASE 7 SPECIFICATION (REVISED)
## World 2: Volcanic Foundry — Restrained Voxel / Stud-Brick Direction

**Status:** `PHASE 7A GRAYBOX COMPLETE & VERIFIED — AWAITING PHASE 7B APPROVAL` (Relocated cleanly to `W2_ORIGIN = (1400, 0, 0)` with `0` spatial/Terrain overlaps; Roblox game remains private and unpublished.)
**Workflow:** **Inspect → Specify → Architect → Approve → Build → Integrate → Test → Review**

---

## 1. Visual Identity — Restrained Voxel / Stud-Brick Simulator
We are adopting a **subtle, disciplined stud-voxel aesthetic** — NOT a Minecraft clone and NOT a toy LEGO set:
- **Large readable forms first:** Stepped basalt cliffs, chamfered iron arches, 3-band foundry structures (dark plinth → running-bond masonry wall → stepped parapet/roof overhang), and clean flat walkable decks.
- **Square-stud identity (texture, never modelled):** Use the default Roblox **square stud** surface rhythm (`roblox_square_studs.png` / Roblox `Studs` texture) selectively on decks, retaining walls, weight plates, and equipment bases — never round studs and never individually modelled stud parts.
- **Restrained emission:** Lava channels, cracks, and floor veins use **solid bright orange/amber blocks** (3-tone vertical lanes on lava falls per `Terrain_sheet.png`); reserve true `Neon` glow strictly for a few focal emitters (foundry core, anvil runes, high-tier wall cores) inside **shaped holders** (iron lantern cages, framed slits, stepped braziers — never lone glowing cubes).
- **Gameplay clarity over surface noise:** Keep walkable paths smoother and lighter-contrast than cliff/wall silhouettes so players instantly read routes at both desktop (`16:9`) and phone (`390×844`) camera distances.

---

## 2. Reference-to-Design Mapping
| Inspected Reference | Concrete Application in World 2 (Volcanic Foundry) | Explicit Exclusion ("Not This") |
| :--- | :--- | :--- |
| **`Gym_sheet.png`** (`lihfolk-stud-voxel`) | Inspires **Volcanic Dumbbell Rack**, **Magma Pull-Up Frame**, and **Core Press Machine** — stepped stud-brick weight plates, matte charcoal iron uprights, bolted silver brackets, raised dark floor deck with subtle square-stud grid. | Do not copy the blue/red bench press verbatim; re-theme in volcanic basalt, hammered iron, and molten amber accents. |
| **`Terrain_sheet.png`** (`lihfolk-stud-voxel`) | Inspires **Perimeter Basalt Cliffs** (terraced strata bands + base boulders), **Molten Lava Falls** (3-tone vertical flow lanes + stepped stone catch basin), and **Retaining Walls** (running-bond masonry with one tone per block + stepped buttresses). | No bright green grass caps or blue water pools; adapt to charcoal basalt, dark slate, and molten magma tones. |
| **`CastleGate_sheet.png`** (`lihfolk-stud-voxel`) | Inspires the **Wall Smash Entry Arch** (`X = 376`) and **Foundry Portal Frame** — dark proud plinth, running-bond side piers, recessed archway, crenelated top beam, and shaped wall-mounted braziers. | No medieval wooden portcullis or sword-shield crest; replace crest with a forged anvil/fist emblem. |
| **`Props_sheet.png`** (`lihfolk-stud-voxel`) | Inspires **Foundry Iron Lantern Posts** (stepped stone plinth, bolted dark iron shaft, caged lantern housing warm glow) and low basalt rock clusters along path seams. | No wooden carts, wells, or leafy green trees. |
| **`roblox_square_studs.png`** (`lihfolk-stud-voxel`) | Single continuous 1×1 square-stud UV scale across neighboring voxel surfaces on Blender hero props (`UV = world coords × stud_scale`), never stretched per face. | Never model 3D cylindrical/round studs. |
| **`Stud-UI-Clean-Roblox`** (`01-hud-overview.jpg`, `04-upgrades-shop.jpg`, `design-tokens.md`, `components.md`) | Catalogued strictly as a **future optional UI reference** (chunky stud buttons, biseau lips, strict color semantics). | **NOT installed or merged** into Studio in Phase 7; approved Phase 6A.2 `ShopUIKit` HUD and Phase 6B Rewards UI remain untouched. |

---

## 3. Grid, Module Sizing & Scale Standards
- **Avatar Scale Reference:** R15 character ≈ `5.5 studs` tall, `2.5 studs` wide; walkspeed `16 studs/s`.
- **Macro Architecture Grid (Roblox Studio):** `4 × 4 stud` horizontal snapping for decks, wall foundations, arches, and retaining walls; `2-stud` vertical elevation increments (steps `<= 1 stud` on walkable ramps/stairs).
- **Clearances (from `lihfolk-worldbuilding` & `lihfolk-stud-voxel`):**
  - Main plaza & Wall Smash Lane walkways: `>= 18–24 studs` wide (zero congestion with multiple players).
  - Archway & portal openings: `>= 14 studs` wide × `14 studs` tall (generous clearance for Tier 3 giant cybernetic arm + camera).
  - Clear overhead height: `>= 30 studs` (unobstructed third-person camera orbit).
- **Blender Voxel-to-Stud Conversion:**
  - `lihfolk-stud-voxel` brick pipeline defaults (`1 unit = 2.5 studs`, fine brick `R=3 ≈ 0.833 studs`) will be explicitly scaled and verified in Studio against an R15 dummy (`HumanoidRootPart` + `6-stud` reference block) before approval.

---

## 4. Dimensioned Top-Down Master Plan & Equipment Placement
Anchored to `WorldConfig.Worlds[2]` (**Verified Relocated Origin:** `W2_ORIGIN = Vector3.new(1400, 0, 0)`, `BoundsCenter = (1438, 0, 0)`, `BoundsRadius = 135`, container `Workspace.World2_VolcanicFoundry`; `0` non-W2 part overlaps, `0` Terrain voxels, `203 studs` clear of `FarSea`'s East edge at `X = 1062`; all offsets below apply relative to `W2_ORIGIN = (1400, 0, 0)`):

```text
                        NORTH (Z = -70)
         +----------------------------------------------------+
         |  [STEPPED BASALT CLIFFS & MOLTEN FALLS - SCENERY]  |
         |                                                    |
  WEST   |  HEAVY EQUIP DECK   DUMMY BAY    CENTRAL ANVIL HUB |   VOLCANIC WALL SMASH LANE (EAST)
(X=304)  |  (X=306..324)      (X=324..346)    (X=346..376)    |   (X=376..478)
         |                                                    |
         |  [W2_VolcanicDumbbell]  [D1:332,-14]  [Anvil Hero] | [Arch 376] -> [W1 Basalt   384,0]
         |    (316, 1.5, -20)                    (360,0,-24)  |               [W2 Magma    404,0]
         |  [W2_MagmaPullUpBar]    [D2:328,  0]  ★ SPAWN      |               [W3 Titanium 424,0]
         |    (310, 1.5,   0)                    (360, 4, 0)  |               [W4 Solar    444,0]
         |  [W2_CorePressMachine]  [D3:332, 14]  [W1 Return]  |               [W5 Reactor  464,0]
         |    (316, 1.5, +20)                    (360,0,+22)  |
         |                                                    |
         |  [STEPPED BASALT CLIFFS & MOLTEN FALLS - SCENERY]  |
         +----------------------------------------------------+
                        SOUTH (Z = +70)
```

| Zone | Coordinates (`X, Z`) | Size (Studs) | Gameplay & Integration Contract |
| :--- | :--- | :--- | :--- |
| **Zone A — Central Anvil Plaza** | `X: 346..376`, `Z: -28..28` | `30 × 56` | `SpawnCFrame = (360, 4, 0)` facing `+X` (Wall Smash Arch) with clear sightline to **Forged Fist Anvil Monument** (`360, 0, -24`) and **W1 Return Pad** (`360, 0, +22`). |
| **Zone B — Foundry Dummy Bay** | `X: 324..346`, `Z: -22..22` | `22 × 44` | Exact `WorldConfig` positions: `W2_Dummy_1 (332,0,-14)`, `W2_Dummy_2 (328,0,0)`, `W2_Dummy_3 (332,0,14)` (`+5 Base STR`, `TrainingDummies/`). |
| **Zone C — Heavy Equipment Forge Deck** | `X: 306..324`, `Z: -28..28` | `18 × 56` | Raised `1.5-stud` iron-framed deck (stepped `0.75-stud` access ramp) housing `TrainingActivities/`: `W2_VolcanicDumbbell (316,1.5,-20)` (`+8 STR`, Eq1/500 STR), `W2_MagmaPullUpBar (310,1.5,0)` (`+14 STR`, Eq2/2.5K STR), `W2_CorePressMachine (316,1.5,+20)` (`+24 STR`, Eq3/8K STR). |
| **Zone D — Volcanic Wall Smash Lane** | `X: 376..478`, `Z: -18..18` | `102 × 36` | Iron-and-basalt entry arch at `X = 376` leading to all 5 `BreakableWalls/` at exact `WorldConfig` positions: `W2_Wall_1 Basalt (384,0)`, `W2_Wall_2 Magma Brick (404,0)`, `W2_Wall_3 Titanium Alloy (424,0)`, `W2_Wall_4 Solar Crystal (444,0)`, `W2_Wall_5 Core Reactor (464,0)`. |
| **Zone E — Perimeter Volcanic Rim** | `X: 294..492`, `Z: -70..70` | Perimeter ring | Stepped basalt cliff bands, 2 molten lava falls with stepped basins, chimney stacks, and invisible perimeter safety walls (`X/Z` kept strictly inside `BoundsRadius = 135`). |

---

## 5. Material & Color Palette (60 / 30 / 10 Discipline)
| Role | Share | Palette Hexes | Roblox Material / Surface | Usage |
| :--- | :---: | :--- | :--- | :--- |
| **Base Ground & Cliffs** | 60% | `#2B2F3A`, `#383E4C`, `#485062` | `Basalt`, `Slate`, subtle `Studs` on plaza/lane slabs | Flat walkable decks, stepped cliff strata (low saturation so UI & avatars pop). |
| **Structural Masonry & Iron** | 30% | `#566073`, `#3F4654`, `#7C4233` | `Concrete` / `Metal` / `DiamondPlate` (running-bond blocks) | Wall Smash Arch, retaining walls, buttresses, equipment deck trim, lantern shafts. |
| **Focal & Molten Accents** | 10% | `#FF6E2C` (solid), `#FFB830` (solid), `#FFE066` (glow), `#52E8FF` (core) | Solid `SmoothPlastic`/`CrackedLava` for lava lanes; `Neon` ONLY inside lantern cages, anvil runes, and Wall 4–5 cores | Leading lines along lava gutters, equipment accent plates, progression readability. |

- **Lighting Isolation:** Global `Lighting` (`Brightness = 2.85`, `ClockTime = 14.3`) stays untouched so World 1 never degrades. World 2 gets warm contrast via **<= 12 local `PointLight`s** (`Shadows = false`, warm `#FF9B42` / `#52E8FF`) placed strictly at focal landmarks and lantern cages.

---

## 6. Roblox Studio vs. Blender Asset Breakdown

### A. Built Natively in Roblox Studio (Modular Parts & Folders)
- Flat walkable decks, 0.75-stud stepped ramps, running-bond retaining walls, Wall Smash Entry Arch, sunken lava gutters, perimeter basalt cliff terraces, iron lantern posts, 3 Foundry Training Dummies (matching World 1 dummy rig/prompt contract), and all 5 Breakable Volcanic Stud Walls (required to be native `BasePart` stud-brick assemblies so `WallService`'s `BreakablePart = true` shatter/debris/respawn works with zero script rewrites).

### B. 4 Proposed Blender Hero Assets (And Why Each Justifies Blender)
Per `00_MASTER_CONSTITUTION.md` & `04_BLENDER_ASSET_PRODUCTION.md`, Blender is used **only** where custom stepped-voxel silhouettes, continuous stud UVs, and merged low-draw-call geometry clearly beat raw Studio Parts:

| # | Hero Asset | Why It Needs Blender (Not Studio Parts) | Dimensions (Studs) | Pivot / Origin | Max Budget | Collision & Rig |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | **Forged Fist Anvil Monument** (`(360,0,-24)`) | Sculpted stepped-voxel gauntlet rising from a horned blacksmith anvil with carved molten rune channels — assembling this in Studio Parts would require 150+ fragile parts; Blender greedy-merges it into 2–3 clean `MeshPart`s with continuous square-stud UVs. | `12W × 16H × 10D` | Bottom-center `(0,0,0)` | `<= 3,500 tris` | Static; `Visual` mesh `CanCollide=false` + 2 simple invisible `Box` colliders. |
| **2** | **Volcanic Dumbbell Rack** (`W2_VolcanicDumbbell`) | Hexagonal stepped stud-brick weight heads, angled saddle cradles, and bolted iron rack framing (`Gym_sheet.png` language) read cleanly at close 2–10 stud distance with unified stud UVs and low part count. | `6W × 4.5H × 3.5D` | Bottom-center `(0,0,0)` | `<= 1,800 tris` | Static; visual `CanCollide=false` + 1 clean `Box` collider + `PrimaryPart` prompt anchor. |
| **3** | **Magma Pull-Up Frame** (`W2_MagmaPullUpBar`) | Overhead gusseted iron arch, stepped weight-plate anchors, knurled grip bar, and side-bolted ember brackets need clean merged geometry so the player's camera and R15 character never snag during reps. | `7W × 9.5H × 4D` | Bottom-center `(0,0,0)` | `<= 2,000 tris` | Static; visual `CanCollide=false` + 2 vertical post `Box` colliders (center walkthrough open!). |
| **4** | **Core Press Machine** (`W2_CorePressMachine`) | Multi-tiered industrial power rack with stepped circular weight stacks (matching `Gym_sheet.png`), side guide rails, and a caged cyan/orange reactor core — needs Blender for crisp silhouette + `<= 2,800` merged tris instead of 200+ Studio parts. | `8W × 8.5H × 7D` | Bottom-center `(0,0,0)` | `<= 2,800 tris` | Static; visual `CanCollide=false` + clean U-shaped `Box` collider. |

- **Blender Export & Validation Rules:** `.glb` export, `+Y` up / `-Z` forward, `Apply All Transforms`, `COLOR_0` vertex colors × `stud_mul.png` (square stud texture), emissive core split as separate untextured mesh (`Neon` in Studio), verified in Studio against R15 avatar scale before placement.

---

## 7. Collision Plan & Performance Budgets
- **Collision Separation (Mandatory per `lihfolk-stud-voxel` & `lihfolk-worldbuilding`):**
  - All walkable floors = flat, seam-free `Anchored` `BasePart` slabs (`CanCollide = true`).
  - All decorative cliff facets, arches, trims, lava planes, and Blender visual meshes = `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` on small/Neon parts.
  - Perimeter safety = clean invisible `CanCollide = true` walls around the island rim & lava trenches so players never fall into the void or snag on stepped voxel edges.
- **Performance Targets (Mobile-Safe):**
  - `World2_VolcanicFoundry` total: **`<= 650 BaseParts`** (combined W1 `1,112` + W2 `<= 650` stays under `1,800` parts total!).
  - Total triangles across all 4 Blender hero assets combined: **`<= 10,100 tris`** (well under mobile `300k–600k` visible tri budget and `20k` per-mesh cap).
  - Local `PointLight`s: **`<= 12`** (`Shadows = false`).
  - Folder structure mirrors World 1: `01_Layout`, `02_Primary`, `03_Scenery`, `04_Detail`, `TrainingDummies`, `TrainingActivities`, `BreakableWalls`.

---

## 8. Skills Inspected, Installation Status & Risks
- **Skills & References Actually Inspected:**
  - `roblox-ai-dev-knowledge-system`: `03_MAP_ENVIRONMENT.md`, `04_BLENDER_ASSET_PRODUCTION.md`, `11_INTEGRATION_OPTIMIZATION_RELEASE.md`, `05_MAP_DESIGN.md`.
  - `lihfolk-stud-voxel`: Installed `SKILL.md` (`C:/Users/User/.gemini/config/plugins/lihfolk-stud-voxel/skills/lihfolk-stud-voxel/SKILL.md`) compared via SHA-256 against uploaded ZIP copy — **100% byte-for-byte identical (`18,237 bytes`, `8ad828c808d7`)**, so **existing installation preserved untouched** (zero blind overwrite). Inspected visual sheets: `Gym_sheet.png`, `Terrain_sheet.png`, `CastleGate_sheet.png`, `Props_sheet.png`.
  - `Stud-UI-Clean-Roblox`: Inspected `SKILL.md`, `design-tokens.md`, `components.md`, `01-hud-overview.jpg`, `04-upgrades-shop.jpg`. **Kept strictly as a separate reference** (NOT installed over `folk-pet-sim-ui` / `ShopUIKit` and NOT modifying the approved Phase 6A.2 HUD).
  - `fwjelaa` & `lihfolk`: Inspected `fwjelaa/skills/make-map/SKILL.md` and `lihfolk/skills/lihfolk-worldbuilding/SKILL.md`.
- **Key Risks & Mitigations:**
  1. **Blender 5.3 Script Compatibility:** Host has **Blender 5.3** (`C:\Program Files\Blender Foundation\Blender 5.3`), while `lihfolk-stud-voxel` docs cite `3.6+` / `4.2+`. **Mitigation:** Run one harmless headless sample render in Phase 7B before building the 4 hero assets.
  2. **Voxel Scale Drift (`2.5 studs/unit` vs `4-stud` macro grid):** **Mitigation:** Measure every imported `.glb` in Studio against an R15 reference rig and `WorldConfig` anchor coordinates.
  3. **World 1 Lighting Contamination:** **Mitigation:** Zero edits to global `Lighting`; use local World 2 `PointLight`s + material contrast only.
  4. **Existing Gameplay Regression:** **Mitigation:** Create `ServerStorage.Phase7A_PreWorld2_Backup` before any build; make zero edits to `PlayerDataService`, `QuestService`, `AchievementService`, `DailyRewardService`, `WallService`, or `HUDClient`.

---

## 9. Two-Stage Testing & Approval Plan
- **Phase 7A — Functional Graybox & Live Integration Gate (Studio Parts Only):**
  1. Create `ServerStorage.Phase7A_PreWorld2_Backup`.
  2. Build graybox `Workspace.World2_VolcanicFoundry` (`01_Layout` decks, spawn pad, `W1 Return Pad`, all 3 `TrainingDummies`, all 3 `TrainingActivities` placeholders, all 5 `BreakableWalls`, invisible perimeter walls).
  3. Run live Play-mode tests: `RequestWorldTravel(2)` arrival & respawn safety, World 2 bounds check, manual & Auto-Train on all 3 dummies (`+5 Base STR`) and all 3 equipment stations (`+8/+14/+24 Base STR`), `TrainedWorld2` achievement unlock, smashing `W2_Wall_1..5` (HP, Cash, Wins, `TotalWins`, debris cleanup, respawn), World 1 regression check, and `0 console errors`.
- **Phase 7B — Restrained Voxel Polish & 4 Blender Hero Assets (After 7A Passes):**
  1. Verify Blender 5.3 compatibility with a single harmless sample render.
  2. Build & import the 4 Blender hero assets (`Forged Fist Anvil Monument`, `Volcanic Dumbbell Rack`, `Magma Pull-Up Frame`, `Core Press Machine`) with separate simple `Box` colliders.
  3. Dress basalt cliffs, molten lava falls, Wall Smash Entry Arch, iron lantern posts, and integrated signage; run mobile part/tri/light budget audit + live Play-mode screenshots (desktop & phone aspect) + public GitHub review hub update.

---

### Awaiting Your Approval
Please confirm if you approve this **Revised Phase 7 Specification** so I can begin **Phase 7A (Functional Graybox & Live Gameplay Integration)** — and share any ChatGPT visual reference links if you'd like them factored into Phase 7B!
