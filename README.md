# Karma & Quill — Godot 4 HD 3D CRPG Edition (v4.0 “The Painted Five Gates”)

A standalone Godot 4 rewrite of the original Electron + Three.js game. Everything in this project
(project files, tools, caches, builds) lives on drive **D:** — the read-only C: originals are untouched.

The game is an English-language writing RPG: **read a real-world-style thread → write an English reply → get a score**.
v4.0 rebuilds the whole presentation as an oil-painted storybook CRPG: Kuwahara painterly post-processing,
old-paper dossiers, an ink-green HUD, Blender-modelled 3D scenes (study island, Five Gates town, tide
archive, six scholar cats), a full 3D CRPG town to walk around in, 2d6 skill checks, the Thought Cabinet,
a stationery bookstall, a casebook, a badge wall and a reputation / level system.

> All player-visible text is English. `data/game_data.json`, `data/real_data.json` and
> `data/data_manifest.json` are protected, hash-locked originals and are never edited on disk:
> the legacy tutorial / scaffold / upgrade-pool copy is overlaid at runtime from `data/game_data_en.json`
> (see `scripts/DataStore.gd` → `_merge_en_overlay`).

## Quick run

- Executable: `D:\KarmaQuill-godot\build\KarmaQuill.exe` (keep `KarmaQuill.pck` in the same folder).
- How to play: `build/HOW_TO_RUN.txt`.
- Screenshots: `docs/screenshots/` (1440×860, captured from the real game window).
- Design docs: `docs/v4/ART_BIBLE.md`, `docs/v4/GAME_DESIGN.md`; round-by-round log: `docs/v4/24h/`.

### Toolchain locations

| Item | Path |
| --- | --- |
| Godot 4.8-stable (portable) | `D:\Tools\Godot\Godot_v4.8-stable_win64.exe` (`..._console.exe` for logs) |
| Godot export templates | `D:\Tools\Godot\editor_data\export_templates\4.8.stable\` |
| Blender 5.3.1 (portable) | `D:\Tools\Blender\blender-5.3.1-windows-x64\blender.exe` |
| Project | `D:\KarmaQuill-godot\` |
| Scratch / temp | `D:\Downloads\tmp` (`TEMP`, `TMP`, `APPDATA` and `GODOT_USER_HOME` point at drive D:) |

## The core loop

1. **Adventure — The Painted Five Gates**: walk the plaza with left click, meet the five scholar cats
   (Ada · Nico · Momo · Susu · Pip, one gate each) and pick up loose pages.
2. **Take the commission**: a gate warden opens the **Writing Studio** for that gate's threads.
3. **Read the thread** (title, body, the asker's question), then **write an English reply** (100+ words).
4. **Submit for a score**: the grader returns a 0–100 score, the grading points it hit, what worked,
   line-by-line suggestions and upgrade phrases. 85+ masters a question (30 XP for first mastery).
5. **Claim rewards** back at the gate warden: Karma, coins, inspiration, reputation and RPG XP flow into
   levels, skill points, attribute points, thought slots and stationery slots.

Other pages (all kept from the earlier versions): **Home** (dashboard + quick start), **Campaign**
(5-stage strip, 20 questions), **Archive** (Threads · 20 / Notebook with clue notes / Word cards /
Badges wall), **Real Threads** (20,274 MADOC posts, reading only — never scored).

## Game systems

- **Attributes & skills** — Intellect, Psyche, Expression, Composure; Evidence, Logic, Rhetoric, Empathy,
  Oratory, Composure. +1 skill point per level, +1 attribute point every 4 levels; an attribute above 1
  lifts its governed skills' cap from 6 to 7. Resetting skills costs 20 coins.
- **2d6 checks** — white checks can be retried, red checks are once per case; double 6 always passes
  (critical: +1 inspiration, +3 reputation), double 1 always fails (fumble pays +1 inspiration anyway;
  a failed white check pays a small consolation). 15 clues across 5 gates (dialogue / scene / thread).
- **Thought Cabinet** — 8 thoughts, 1/2/3 slots unlocked at Lv.1/2/4; equip/unequip applies instantly
  (check bonuses, coin %, clue XP %, hotspot radius, writing hints).
- **Bookstall** — 12 stationery items across nib / ink / paper / lamp slots (unlocked at Lv.1/2/3);
  bought with coins, equip/unequip changes check modifiers, coin %, XP %, clue XP % and hotspot radius.
- **Casebook** — 5 gates × 4 questions with per-question status (Mastered · Reward ready · Claimed ·
  In progress · Unread), per-gate reputation bars and five reputation tiers.
- **Badges** — 12 badges with live progress; each first unlock pays +25 XP.
- **Quality settings** — Low / Medium / High (default) / Epic presets, painterly filter toggle and three
  live sliders (brush strength, canvas grain, vignette), fullscreen, V-Sync, Glow, SSAO, shadows,
  particles — all saved with the profile.

## Repository layout

| Path | Contents |
| --- | --- |
| `project.godot`, `export_presets.cfg`, `scenes/Main.tscn` | Godot project, Windows export preset, main scene (Game + Scene3D + Painterly + CrpgWorld) |
| `scripts/Game.gd` | Main UI/gameplay controller (screens, studio, result modal, RPG panels, CRPG HUD, settings, audio) |
| `scripts/CrpgWorld.gd`, `CrpgMinimap.gd`, `PortraitRig.gd` | 3D Five Gates town, minimap, live portrait rig |
| `scripts/Scene3D.gd`, `Painterly.gd`, `shaders/painterly.gdshader` | 3D backdrops, lighting, weather, Kuwahara painterly post-process |
| `scripts/RpgSystem.gd`, `Grader.gd`, `StudioCommentary.gd`, `DataStore.gd` | RPG rules, essay grader, live inner-voices commentary, data access |
| `scripts/UiKit.gd`, `UiKitV4.gd`, `scripts/ui_v4/*`, `FiligreeFrame.gd`, `RingMeter.gd` | Legacy + v4 UI kits and widgets |
| `data/game_data.json` (protected) | 20 posts, 5 stages, 20 questions, 12 badge defs, tutorial (legacy copy overlaid by `game_data_en.json`) |
| `data/real_data.json` (protected) | 20,274 MADOC posts (Reddit 174 / Bluesky 20,100) |
| `data/rpg_rules.json`, `rpg_content.json`, `crpg_data.json` | RPG rules, clues/thoughts/shop/voices/dialogue content, town layout & NPCs |
| `assets/` | GLB models, PBR & painted textures, UI kit art (`ui_v4/`), portraits, audio |
| `tools/` | Art/audio generators (`gen_ui_art_v4.py`, `gen_audio_v4.py`), Blender scripts, tests and probes |
| `docs/` | Art bible, game design, round logs (`docs/v4/24h/`), screenshots |

## Verification

Run from the project root (a PowerShell 7 shell is recommended):

```powershell
# data integrity + headless smoke suite
pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1

# plus the real-window 1440x860 end-to-end suite
pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1 -Full
```

- `tools/verify_data_v4.py` — checks the protected data files against `docs/v4/24h/data_baseline.json`
  and validates the RPG / CRPG JSON files.
- `tools/smoke.gd` — headless logic suite (800+ assertions covering scoring, RPG rules, UI state).
- `tools/e2e_crpg.gd` — real-window suite driving the game with synthetic mouse events.
- `tools/r21_fullflow.gd` — single-session fresh-save full playthrough regression.
- `tools/r16…r20_shots.gd`, `tools/r19_shots.gd`, `tools/ui_v4_probe.gd` — screenshot and UI probes.

## Rebuilding

```powershell
# regenerate the v4 UI kit art (procedural, fixed seed)
python tools\gen_ui_art_v4.py

# re-import resources and (optional) re-export the Windows build
& "D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\KarmaQuill-godot --import
& "D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\KarmaQuill-godot --export-release "Windows Desktop" D:\KarmaQuill-godot\build\KarmaQuill.exe
```

## Protected files (never edited on disk)

- `data/game_data.json`, `data/real_data.json`, `data/data_manifest.json` — hash-locked; verified every round.
- `build/KarmaQuill_save.json` — the player's real save file; tests always use isolated copies.
- The read-only C: originals of the Electron version and the HTML prototype.