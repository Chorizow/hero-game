# Hero Game — Project Brief

## Overview
- **Repository:** `Chorizow/hero-game`
- **Engine:** Godot 4.8 (Forward Plus)
- **Godot Project Path:** `hero-game/project.godot` (nested inside repo root)
- **Genre:** Top-down 2D pixel-art real-time Action-RPG

## Long-Term Vision
A large, interconnected top-down 2D pixel-art Action-RPG blending:
- **Dragon's Dogma 2:** 4-member party (Hero + 1 permanent fully customizable main companion + 2 recruitable NPC companions with preset fighting styles and `GO`/`COME`/`HELP` commands), discrete minimalist HUD (circular bottom-left minimap, bottom-center bars, top-center boss bar, bottom-right cross-shaped skill cluster).
- **Elden Ring:** Seamless interconnected multi-biome world, side dungeons, multi-phase bosses & mini-bosses, Bonfires/Campfires with enemy respawning, classless open weapon/armor builds (each weapon defines its own moveset + 2 active skills; 3-piece armor sets with resistances & set bonuses), Souls-like death drop (XP orbs + carried Gold dropped on death, lost if you die again before recovery).
- **Enter the Gungeon:** Crisp, uniform `24×24` expressive pixel-art characters with visible faces, snappy input-buffered movement/rolls, squash-and-stretch animations, destructible props, and tactile combat juice.
- **Terraria:** Draggable grid inventory, dedicated Money & Ammo slots, quick-swap weapons on the fly, Storage & Dungeon chests with Quick Sort / Loot All / Deposit All, magnetic world drops, and rich hover tooltips.
- **Borderlands 2 / Skyrim / Fallout 4:** Visual node-based passive Skill Tree modifying core attacks, heavy charges, rolls, blocks, and parries.
- **The Witcher 3:** Quest Board with monster contracts and boss bounties.
- **Stardew Valley *(Roadmap — Future Milestone)*:** Main & side storylines, portrait dialogue boxes, branching NPC interactions, and an NPC relationship/affinity system (unlocking new recruitable guild companions through story quests).

## Technical Baseline
- **Viewport:** `640x360` (`window_width_override = 1280`, `window_height_override = 720`, `stretch/mode = "canvas_items"`, `stretch/aspect = "keep"`)
- **Smoothness & Pixel Art Rendering:** `default_texture_filter = 0` (Nearest), `physics/common/physics_interpolation = true`, `snap_2d_transforms_to_pixel = false`, `_process`-driven smooth camera damping, runtime PNG fallback (`scripts/vfx/texture_loader.gd`)
- **Main Scene:** `res://scenes/world/overworld.tscn` (`arena.tscn` preserved for wave testing)
- **Input Actions (`project.godot`):**
  - `move_up/down/left/right` (WASD / Arrows)
  - `dash` (Space) — Dodge Roll with invincibility frames + input buffer
  - `sprint` (Shift) — Sprint toggle while moving (auto-disables when stopped)
  - `attack` (Left Click / J) — weapon-driven light combo
  - `guard` (Right Click / F / L) — directional guard + opening-window Perfect Parry
  - `heavy_attack` (Middle Click) — hold-to-charge heavy attack
  - `skill_1/2/3` (1 / 2 / 3) — 2 weapon skills + 1 armor active skill
  - `use_flask` (R) — rechargeable Healing Flask
  - `interact` (E) — interact with NPCs, chests, bonfires, quest board, revive
  - `open_inventory` (I), `open_skill_tree` (K), `open_map` (M), `toggle_menu` (Tab), `ui_cancel` (Esc)
  - `cmd_go` (Z), `cmd_come` (X), `cmd_help` (C), `command_toggle` (Q — quick-swap weapon)

## Full Roadmap

### Alpha v0.1–v0.5.5 *(Complete)*
- [x] **M1–M16 + v0.5.5 Overhaul:** Core combat, 4-member party, Campfires, Stats/Skill Tree/Economy/Forge, Seamless `1600×1200` Overworld (Verdant Crossing, Ashen Wastes, Sunken Crypt), Quest Board, Loot Chests, multi-phase bosses (Cinder Knight, Dread Warden), Minimap + World Map (`M`), Settings (`Esc`), and procedural SFX.

### Beta v0.6 — Vertical Slice & Core Systems Overhaul
- [x] **v0.6.0 (Phase 1 — Feel, `640×360` Crispness, Gungeon Sprites & DD2 HUD):** `640×360` viewport + 2D Physics Interpolation smoothness fix, uniform `24×24` Gungeon-inspired character sprite sheets with visible faces & animations, richer `32×32` ground/road tiles, destructible crates & barrels, input buffering, stylized contextual mouse cursors, Dragon's Dogma 2 minimalist HUD (circular bottom-left minimap, bottom-center bars, bottom-right cross skill cluster, top-center boss bar) + UI Scale slider, and layered procedural SFX.
- [x] **v0.6.1 (Phase 2 — Gungeon Bloom, Weighty Feel, Terraria Inventory, 13 Classless Weapons & 3-Piece Armor):** HDR Glow/Bloom (`WorldEnvironment`), distinct `28×28` Gungeon-style character sheets with unique silhouettes, weighty Elden Ring / Monster Hunter Wilds pacing, draggable 32-slot grid inventory, Money & Ammo slots, on-the-fly weapon swapping (`Q`), Haven Storage Chest (`LOOT ALL` / `DEPOSIT ALL` / `QUICK STACK` / `SORT`), magnetic world drops with hover tooltips, classless 13-weapon sandbox (each with distinct feel + 2 active skills), 3-piece Armor Sets with resistances, armor skill & set bonuses (for Hero & customizable Main Companion Aegis), and Souls-like XP + Gold death drop.
- [x] **v0.6.2 (Phase 3 — Node Skill Tree, Hub NPCs, 5 Enemy Types & Giant Boss):** Minimalist HUD cleanup + reliable global hotkeys (`I`/`K`/`M`/`Tab`/`Esc`), Borderlands/Skyrim/Fallout-style visual node passive Skill Tree (3 branches, 12 multi-rank nodes), Haven Hamlet hub with 4 NPCs (Merchant, Blacksmith, Firekeeper, Guildmaster) + Firekeeper at every bonfire & Elden Ring bonfire enemy respawning, fleshed-out vertical-slice starter map (cottages, forge, market stall, ruin arches, fences, lanterns, 3rd Bonfire), 5 varied enemy types + *Ironjaw Brute* mini-boss + *Bram, the Mossbound Giant* boss, and Campfire Fast Travel.
- [x] **v0.6.3 (UI Overhaul, Unified Tome & Core Fixes):** Retired redundant legacy `RpgMenu`/`InventoryMenu`/`SkillTreeMenu` in favor of a single **Unified Gungeon-style Tome** (`I` Bag/Gear, `K` Passive Skill Tree, `Tab` Journal/Stats, `M` World Map) with 3D-beveled parchment/slate frames and side-mounted bookmark tabs; fixed `Esc` modal priority, `E` talking/interaction, cursor-smart single `[E]` focus (`InteractFocus`), circular minimap clipping, 2H weapon offhand auto-unequip, and full-width centered anchor-based status bars; converted bottom-right skills to a horizontal row (`[1][2][3][R]`); moved companion Name + HP bars high overhead; and added full **Hotkey Rebinding**, **Hide Headgear**, and **Fullscreen** toggles with persistent settings (`user://hero_settings.cfg`).
- [x] **v0.6.4 (Hotkey Fix, Directional Chibi Sprites, Visible Equipped Gear, Elden Ring Swing Cadence & Realistic Combat Audio):** Fixed v0.6.3 compile errors that broke global hotkeys (`Esc`/`I`/`K`/`Tab`/`M`); upgraded Hero and companions to 3-direction (`Front`/`Side`/`Back`) × 4-frame chunky chibi sprite sheets facing cursor/movement; added visible equipped armor body & headgear overlays (white tunic/pants default when unarmored + instant Settings `Hide Headgear` toggle) and 14 distinct held weapon & shield sprites; implemented 3-phase weighty Elden Ring melee swing cadence (Windup → Active Swing → Follow-Through Recovery) with early dodge-roll cancels; and replaced cartoony combat beeps with filtered-noise blade whooshes, heavy sub-thud impacts, and inharmonic metallic parry/block clangs.
- [x] **v0.6.5 (Arkham Parry Counter, Organic World/VFX & Dragon's Dogma Living Companions):** Overhead Arkham Knight parry indicator when enemies telegraph attacks, snappy Counter-Dash + melee riposte damage on Perfect Parry; seamless organic biome tiles, wavy meandering dirt/stone paths + rounded Haven Hamlet courtyard, ground decals (wildflowers, moss, pebbles, ash cracks, crypt moss), soft radial campfire/brazier firelight, curved crescent slash & circular shockwave/spark/tapered-beam VFX; and Dragon's Dogma 2–style companion exploration around points of interest with cute overhead speech bubbles (idle banter, chest spotting, combat callouts, and parry cheers).

- [x] **v0.6.6 (Spider-Man Active Counter-Parry & Weapon-Animated Skills):** Tightened actionable `0.42s` melee parry window (`is_parryable_now`), instant soft-lock Counter-Snap & interrupt on Parry press, discrete overhead Spider-Sense ripple waves, and weapon-animated skills (360° spin, lance thrust, wide cleave, recoil).
- [x] **v0.6.7 (Combat Feel Overhaul — Perfect Dodge, Unblockables, Soft Magnetism, Posture/Executions & Weapon Finishers):** Spider-Sense Perfect Dodge slow-mo + free stamina + `1.55×` empowered Counter-Strike; crimson `X` Unblockable AoE slam warnings vs. cyan `!` Parryable cues; hit-confirm parry/dodge cancels; soft melee attack magnetism; reusable enemy Posture/Poise meters with `2.2×` Critical Executions; and distinct weapon-class 3rd-hit finishers (2H Shockwave Cleave, Spear Triple-Pierce, Dagger Shadow Blink-Cut, 1H Crescent Surge).

### Beta v0.7+ — Persistence, Customization & Narrative Systems
- [ ] **v0.7.0 (M17) — Save/Load & World State Persistence** (Hero stats, inventory, equipment, skill tree, quests, bonfires, chests)
- [ ] **v0.7.5 — Character Customizer** (Hero & Main Companion hair, skin tone, outfits, and tunic colors)
- [ ] **v0.8.0 (M18) — Stardew Valley–Inspired Storyline, Dialogue Boxes, Portraits & NPC Relationship System** (including story-gated guild companion unlocks)
