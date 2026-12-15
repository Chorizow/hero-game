# Hero Game — Project Brief

## Overview
- **Repository:** `Chorizow/hero-game`
- **Engine:** Godot 4.8 (Forward Plus)
- **Godot Project Path:** `hero-game/project.godot` (nested inside repo root)
- **Genre:** Top-down 2D pixel-art real-time Action-RPG

## Long-Term Vision (Dragon's Dogma Party × Elden Ring World, Builds & Economy)
A large, interconnected top-down 2D pixel-art Action-RPG combining:
- **4-Member Dragon's Dogma-Style Party:** Hero (player) + 1 permanent custom AI companion + 2 recruitable NPC companions with distinct vocations/roles and tactical commands (`GO` / `COME` / `HELP`).
- **Elden Ring-Style Open Builds & Progression:** Initial starting classes/origins, but you can equip **any weapon** once you meet its stat requirements; XP earned from enemies and quests; leveling with **attribute points + skill points + Skill Tree**.
- **Elden Ring-Style World, Loot & Economy:** Large interconnected multi-biome map with roaming enemies, side & legacy dungeons, field & dungeon bosses, **Campfires / Sites of Grace**, hand-placed & dropped loot, **Gold**, **Merchants**, **Resources/Materials**, and **Gear Crafting/Upgrades**.

## Technical Baseline
- **Viewport:** `320x180` (`window_width_override = 1280`, `window_height_override = 720`, `stretch/mode = "canvas_items"`, `stretch/aspect = "keep"`)
- **Pixel Art Rendering:** `default_texture_filter = 0` (Nearest), `snap_2d_transforms_to_pixel = true`, runtime PNG fallback (`scripts/vfx/texture_loader.gd`)
- **Main Scene:** `res://scenes/world/overworld.tscn` (`arena.tscn` preserved for wave testing)
- **Input Actions (`project.godot`):**
  - `move_up/down/left/right` (WASD / Arrows)
  - `dash` (Space) — Dodge Roll with invincibility frames
  - `sprint` (Shift) — Sprint toggle while moving (auto-disables when stopped)
  - `attack` (Left Click / J) — 3-hit sword combo
  - `guard` (Right Click / F / L) — directional shield block (drains stamina on hit); opening `0.22s` window = Perfect Parry
  - `heavy_attack` (Middle Click / K) — hold-to-charge piercing heavy thrust
  - `skill_1/2/3/4` (1 / 2 / 3 / 4) — 4 equipped Dragon's Dogma-style active skills (Stamina / Mana)
  - `use_flask` (R) — rechargeable Healing Flask
  - `interact` (E) — manual revive / rest at Campfire
  - `cmd_go` (Z), `cmd_come` (X), `cmd_help` (C), `command_toggle` (Q)

## Full Roadmap

### Alpha v0.1 — Combat Sandbox (Complete)
- [x] **M1 — Core Movement Sandbox**
- [x] **M2 — Combat Foundation**
- [x] **M3 — Telegraphing Enemy**
- [x] **M4 — AI Companion Prototype**

### Alpha v0.2 — Combat Feel & Enemy Variety (Complete)
- [x] **M5 — Hero Combat Depth:** Visible sword & shield, 3-hit combo, hold-to-charge piercing Heavy Thrust (`MMB`/`K`), directional shield block & opening-window Perfect Parry (`RMB`/`F`/`L`), stamina, floating popups, screen shake, and impact frames.
- [x] **M6 — Companion Tactics & Revive:** `GO`/`COME`/`HELP` commands, `HELP` support heal, telegraph side-step dodging, and manual `[E]` revive.
- [x] **M7 — Enemy Archetypes & Encounter Waves:** Marauder (axe), Ranged Archer (bow + glowing deflectable arrows), Heavy Charger (lance), and `WaveManager`.

### Alpha v0.3 — 4-Member Party, Vocations & Campfire Loop *(Complete)*
- [x] **M8 — Party Manager & 4-Slot Formation:** 3 AI slots (1 permanent custom companion + 2 recruitable NPCs) with role-based formation offsets and 4-member HUD.
- [x] **M9 — Vocation / Role System:** Data-driven roles (`Fighter`, `Ranger`, `Mage`, `Rogue`) with distinct sprites, melee/ranged attacks (`party_projectile.tscn`), party healing, and role-aware AI.
- [x] **M10 — Campfire / Site of Grace & Recruitment Hub:** Interactable Campfire in the arena to rest/heal, refill Healing Flasks (`R`), customize permanent companion's vocation, and recruit/swap NPC slots 1 & 2.

### Alpha v0.4 — Stats, Skill Tree, Loot, Economy & Crafting *(Complete)*
- [x] **M11 — Initial Classes, Stats, XP, Leveling & Skill Tree:** 4 starting origins (`Vanguard`, `Mercenary`, `Spellblade`, `Paladin`), XP per enemy/wave, attribute leveling (`STR/DEX/INT/VIT/END`), skill points, and 6-node Skill Tree (`Tab` menu).
- [x] **M12 — Elden Ring-Style Weapons, Loot & Equipment:** 6 weapons (`Iron Longsword`, `Curved Scimitar`, `Runed Blade`, `Estoc Rapier`, `Claymore`, `Sunlit Halberd`) equippable by any class once stat requirements are met, with dynamic basic-attack reach circle indicator.
- [x] **M13 — Gold, Merchants, Resources & Gear Crafting:** Enemy Gold & Resource drops (`Iron Ore`, `Ember Shard`), Merchant shop (buy weapons & materials), and Forge crafting/upgrading (`+1` to `+5`).

### Alpha v0.5 — Interconnected World, Biomes, Dungeons & Bosses *(Complete)*
- [x] **M14 — World Architecture, Starter Biome & Quest Board:** Large interconnected `1600×1200` Overworld (`overworld.tscn`), Verdant Crossing Haven Outpost, multiple Campfires, Biome Banners, and *Witcher 3*-style **Quest Board** with live monster contracts and boss bounties.
- [x] **M15 — Multi-Biome Regions & Side Dungeons:** Seamless travel between **Verdant Crossing**, **Ashen Wastes** (East), and the walled **Sunken Crypt** side dungeon (North-West), with roaming patrols and hand-placed Loot Chests (*Claymore*, *Runed Blade*, Gold & Resources).
- [x] **M16 — Field Bosses & Dungeon Bosses:** Multi-phase **Cinder Knight** (Ashen Wastes Field Boss) and **Dread Warden** (Sunken Crypt Dungeon Boss) with Phase 2 transitions, shockwaves, radial bursts, Boss HP Bar, and guaranteed boss rewards.

### Alpha v0.5.5 — Visual, UI, World, Audio & Feel Overhaul *(Complete)*
- [x] **Stylized Pixel-Art & World Depth:** Upgraded outlined sprites for Hero, Companions, Enemies, Bosses, Sword/Shield, plus 32×32 biome & cobblestone road tiles, Y-sorting (`y_sort_enabled`), oval contact shadows, oak/dead trees, rocks, crypt pillars, braziers, signpost, swaying grass/reeds, fire sway + embers, wind streaks, biome micro-particles, and Sunken Crypt vignette.
- [x] **Combat & Character Feel:** Continuous cursor-tracking sword/shield, procedural idle breathing & walk bob, visible weapon scale/tint swaps, dodge-roll i-frame afterimage ghosts, enemy parry telegraph glints, damaged-only enemy HP bars, and optional mouse look-ahead.
- [x] **UI Overhaul, Minimap, Expandable Map, Quest Markers & Settings:** Dark-fantasy icon-driven HUD & menus (`Tab` RPG Menu, Campfire, Quest Board), icon skill bar with cooldown sweeps & Flask slot, compact resizable Minimap + expandable Full World Map (`M`) with off-screen quest edge pips, floating in-world Quest Markers (`!` / `?` / target diamond), active quest tracker, loot/quest toasts, and `Esc` Pause/Settings menu (Camera Zoom `0.70x–1.60x` + scroll-wheel zoom, Shake, Look-Ahead, Minimap Size, Hints, Audio Volume).
- [x] **Procedural Retro SFX (`scripts/audio/sfx_player.gd`):** Zero-dependency synthesized 16-bit SFX for slashes, heavy thrusts, parries, blocks, rolls, skills, flasks, chests, quests, boss slams, and UI clicks.

### Beta v0.6 — Persistence & Vertical Slice
- [ ] **M17 — Save/Load & World State Persistence**
- [ ] **M18 — Content Expansion, Deeper Quests & Vertical Slice Balancing**
