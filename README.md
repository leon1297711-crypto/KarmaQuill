# Karma & Quill

**A painterly 3D writing CRPG built with Godot 4 and Blender.**

Karma & Quill turns English writing practice into a walkable isometric fantasy CRPG. Stroll through the rain-soaked plaza of *The Painted Five Gates*, talk to five scholar cats, take a writing commission, read a real-world-style thread, write a 100+ word reply in the Writing Studio, and submit it for a rubric-based score, line-by-line feedback and upgrade suggestions. Score 85+ to master a question, then return to the gate warden to claim Karma, coins, inspiration and experience.

![The Painted Five Gates](docs/gallery/01-town-atmosphere.png)

## Gameplay

- **Read → write → score** — every commission is a real-style question thread; replies are graded 0–100 against a per-question rubric, with grading points hit, what worked, suggestions and upgrade phrases. 20 questions across 5 gates.
- **A town you can walk** — click-to-move Five Gates plaza with rain, fog, flickering lamps and wet-ground reflections, plus a minimap with gate-warden markers and glowing collectible pages.
- **Five scholar-cat wardens** — Ada, Nico, Momo, Susu and Pip each own a gate, a live portrait rig, dialogue and a 2d6 skill check.
- **CRPG systems** — 4 attributes, 6 skills, white/red 2d6 checks, Thought Cabinet (8 thoughts, 3 slots), Stationery Bookstall (12 items, 4 equipment slots), Casebook (5 gates × 4 questions with per-question status), 12 badges, five reputation tiers, level/XP/reward loop and 20,274 real threads to read.
- **Painterly rendering** — Kuwahara post-processing shader, canvas grain, vignette, brush-strength sliders, four quality presets, fullscreen / V-Sync / glow / SSAO toggles.
- **English-first** — full English localisation across every player-visible string, UI asset, test and document.

## Screenshots

| | |
|---|---|
| ![The Painted Five Gates — walkable 3D town in rain](docs/gallery/01-town-atmosphere.png) **The Painted Five Gates** — walkable 3D town in rain | ![Home dashboard with 3D study island](docs/gallery/02-home.png) **Home** — dashboard with 3D study island |
| ![Writing Studio with inner voices and rubric](docs/gallery/03-writing-studio.png) **Writing Studio** — inner voices, rubric, templates | ![Dialogue with a scholar cat](docs/gallery/04-dialogue-scholar-cat.png) **Dialogue** — scholar cats, portrait rig, 2d6 checks |
| ![Casebook](docs/gallery/05-casebook.png) **Casebook** — mastery, status and reputation | ![Stationery Bookstall](docs/gallery/06-bookstall.png) **Bookstall** — 12 stationery items across 4 slots |

## Tech stack

- **Engine:** Godot 4.8 (Forward+), GDScript. Main scene `scenes/Main.tscn` combines Game + Scene3D + Painterly + CrpgWorld.
- **Shaders:** custom Kuwahara painterly post-process (`shaders/painterly.gdshader`) and spatial materials.
- **3D art:** Blender 5.3 Python scripts → GLB scene modules (`five_gates_town`, `study_island_painted`, `archive_hall`, `scholars_painted`).
- **2D / UI / audio:** procedural Python generators (UI kit v4, audio) and hand-built theme widgets in `scripts/ui_v4/`.
- **Data:** hash-locked JSON datasets with Python verification and screening tools.
- **Testing:** PowerShell runner, headless GDScript smoke suite (800+ assertions), real-window E2E suite (300+ checks) and a single-session full-playthrough regression (134 checks).

## Repository layout

| Path | Contents |
| --- | --- |
| `project.godot`, `export_presets.cfg`, `scenes/Main.tscn` | Godot 4 project, Windows export preset, main scene |
| `scripts/Game.gd` | Main UI / gameplay controller (screens, studio, result modal, RPG panels, CRPG HUD, settings, audio) |
| `scripts/CrpgWorld.gd`, `CrpgMinimap.gd`, `PortraitRig.gd` | 3D Five Gates town, minimap, live portrait rig |
| `scripts/Scene3D.gd`, `Painterly.gd`, `shaders/painterly.gdshader` | 3D backdrops, lighting, weather, Kuwahara post-process |
| `scripts/RpgSystem.gd`, `Grader.gd`, `StudioCommentary.gd`, `DataStore.gd` | RPG rules, essay grader, inner voices, data access |
| `scripts/UiKit.gd`, `UiKitV4.gd`, `scripts/ui_v4/` | Theme kits and v4 widgets |
| `data/` | Game data, 20,274 MADOC posts (`real_data.json`), RPG rules and content (`rpg_rules.json`, `rpg_content.json`, `crpg_data.json`) |
| `assets/` | GLB models, PBR and painted textures, UI art, portraits, audio |
| `tools/` | Blender/art/audio generators, verification scripts, smoke/E2E/full-flow test suites |
| `docs/v4/` | Art bible, game design and implementation logs |

## Getting started

Requirements: **Godot 4.8** (standard build) to open or export the project; Python 3.11+ only for optional art/audio generators; Blender 5.3+ only for rebuilding the GLB scenes.

1. Clone the repository.
2. Import `project.godot` in Godot 4.8 (the first import rebuilds the `.godot/` cache).
3. Press **F5** to run, or export with the included *Windows Desktop* preset.

> **Prebuilt Windows build:** download `KarmaQuill.exe`, `KarmaQuill.pck` and `HOW_TO_RUN.txt` from the [v4.0 Release](https://github.com/leon1297711-crypto/KarmaQuill/releases/tag/v4.0), put them in one folder and run the exe. The PCK is ~1 GB, so it is not committed to Git; you can also export it locally with `export_presets.cfg`.

### Reproduce the checks

```powershell
# data integrity + 800+ headless smoke assertions
pwsh -NoProfile -File tools/verify_v4.ps1
# plus the real-window 1440x860 E2E suite
pwsh -NoProfile -File tools/verify_v4.ps1 -Full
```

`tools/verify_v4.ps1` carries the author's local `D:\...` paths for the project root and Godot executable; adjust `$root` and `$godot` at the top to your checkout before running elsewhere.

### Rebuild assets (optional)

```powershell
python tools/gen_ui_art_v4.py
python tools/gen_audio_v4.py
# Blender: tools/blender_*.py regenerate the GLB scene modules
godot --headless --path . --import
```

## Data & attribution

- Thread texts in `data/real_data.json` are imported from the **MADOC** dataset (Zenodo record `14637314`), licensed **CC BY 4.0** — Reddit 174 posts and Bluesky 20,100 posts, screened for safe public content. Reuse must keep this attribution.
- All code, generated art, UI and audio in this repository are original work created for Karma & Quill.

## License

[MIT](LICENSE) for the source code. The MADOC-derived text data remains under **CC BY 4.0**.