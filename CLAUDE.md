# THE VEIL - start here

PSX-style survival horror in Godot. This file is the current working guide (updated 2026-11-09). The long history
is in `docs/HANDOFF.md`; story and art direction are in `docs/THE_VEIL_MASTER_CONTEXT.md` and
`docs/THE_VEIL_NARRATIVE_BIBLE.md`.

## Repository state

- **Default branch:** `claude/practical-cray-hi2y54`. As of 2026-11-09 it holds everything: every `claude/*`,
  `codex/*` and `cline/*` branch has been merged into it, via `merge/everything`.
  - Start new work from it, on a new branch: `claude/<topic>`.
  - Don't merge into it without the owner's say-so.
- **2026-11-23:** the owner asked for everything on `story/noah-rescue` to be put on the default branch (done, fast-forward). Getting the Windows zip onto another device: `docs/HANDOFF_DOWNLOAD.md`.
- **Engine:** Godot **4.3 stable**, Compatibility renderer (GL). The repository root is the project root.
- **Windows build:** `docs/download/TheVeil_Windows.zip` (it is also on the owner's PC).
  - Contents: `TheVeil.exe` (stock 4.3 template), `TheVeil.pck`, `TheVeil_TrailerMode.bat`,
    `Unlock_All_Chapters.bat`, `CHANGELOG.txt`.

## Meshy characters (2026-11-19) - READ `docs/HANDOFF_MESHY_CHARACTERS.md` BEFORE TOUCHING NPCs, FACES OR CHARACTER MODELS

Branch `art/npc-meshy-trial-eddie-clerk` (not merged into the default branch yet; merge only when the owner says so). On it, **every NPC in the game is a new
Meshy model by default** (the old models are still in the repo; launch with `-- old_npcs` to see them):
- Who plays whom is one list, `MAP` in `game/npc/meshy_npcs.gd`; the swap is a guarded hook in `world._spawn_npc` (all NPCs, including the protagonist in cutscenes,
  are created there). Faces answer the old VeilFace calls through `game/npc/meshy_npc_face.gd` and follow the NpcAnimator's scared mood.
- Models, rigs, face textures and tools: `game/prototypes/npc_meshy/`, `game/prototypes/protagonist_meshy/`, `game/prototypes/sarah_meshy/`, `creatures/` (sources + Blender scripts).
  Do not make new character models or faces by hand: use the pipeline in the handoff document.
- Also on that branch: Eddie now leaves the supermarket through the doors before following (`chapter5.gd`, `_eddie_exit_route`), with a regression test.
- Merge notes: it merges cleanly into the default branch (code changes are only `world.gd` (3 lines), `chapter5.gd`, two new files in `game/npc/`); against `claude/tentacle-beast`
  the only conflicts are 22 identical `game/audio/encounters/*.wav.import` add/add files (take either side).
- The lean download copy for testing is branch `playtest/meshy-trial` (no docs or character sources).

## Showcase demo (2026-12-02) - branch `claude/showcase-demo`
- A DEMO build: Chapters 1-3, ending after the "2 HOURS LATER" card with a thank-you card, then the main menu (`game/demo/demo.gd`). On when the export has the custom feature `demo` (presets "Web Demo" / "Windows Demo") or with `-- --demo`.
  Locked in the demo: chapter select, Watch Preview, trailer mode, review mode (F2). Its saves go to their own user folder ("THE VEIL Demo", `project.godot` feature overrides). Test: `game/tests/demo_test.gd -- --demo`.
- Size (GitHub refuses files over 100 MB): build from a COPY prepared by `python3 game/tools/demo_prep.py <copy>` (big textures capped at 512 px, character / monster atlases at 320 px, WAVs to QOA at 22 kHz, effects mono), re-import, export. The demo presets also exclude unused character files.
- Published pieces (download only: the owner dropped the browser build as too heavy): `docs/demo/index.html` (the demo page) and `docs/demo/TheVeil_Demo_Windows.zip` (stock 4.3 template renamed `TheVeil_Demo.exe` + `TheVeil_Demo.pck` from `--export-pack "Windows Demo"` + README), live at https://jafetmora79-lab.github.io/TheVeil/demo/ and linked from the owner's hub (`jafetmora79-lab/Finnie-s-GameHub`, `games.json`, published from its `main`). The ZIP must stay under 100 MB.

## The owner's working rules

- Make focused changes, one branch per fix or feature. Commit and push. Never merge unless the owner asks.
- Run only short headless checks. **Never generate screenshots, renders or videos.** The owner does all visual testing
  on Windows. Anything visual you can't measure must be reported as *needs your visual test*, never as "fixed".
- **Small fixes: test only what the change touches (a few minutes at most), no full regression** (the owner, 2026-12-25: save time and credits).
- Reuse existing assets and NPCs; don't make new models unless there's no other way. Be fast and economical.
- After a build-worthy change, rebuild the Windows ZIP (see *Building* below) and say where it is.

## Layout (game code)

| Path | What |
|---|---|
| `game/autoload/game_state.gd` | `Game`: flags, inventory, world_state, save/load (`user://veil_save.json`), objectives, chapter numbering |
| `game/data/` | `chapters.json` (displayed chapter numbers 1-16 and their start flags), `objectives.json`, `dialogue.json`, items, expedition config |
| `game/world/world.gd` | The town and the opening (Chapters 1-4). Save/restore. The chapter-start hook (`_chapter_start_hook`). Pay-before-you-leave (`_pay_guard`) |
| `game/world/phase4.gd` | Chapter 5 (the first night) |
| `game/world/chapterN.gd` | Displayed chapter **N+1** (internal ids keep the file number: `chapter9.gd` = Chapter 10) |
| `game/world/town_destruction.gd` | The town after the 2-hour skip. Spread over frames (`apply_spread`); rubble gets box collision |
| `game/world/expedition.gd`, `car_quest.gd` | Leaving the shelter, scavenging, repairing the car |
| `game/world/intro_cinematic.gd` | The new-game intro |
| `game/trailer/` | Trailer mode (`--trailer`: F1 help, F8 free camera, F11 jump menu, T or F12 plays the trailer) and the auto-trailer "The Change" (`trailer_director.gd`) |
| `game/chapters/chapter_select.gd` | Main menu > Chapters: start at any chapter (unlocked by an ending, or by `user://veil_chapters.json` `{"all_chapters": true}`) |
| `game/cinematics/` | Codex's menu "Watch Preview" cinematic |
| `game/chapters/setups/dev_chapterN.gd` | The state at the end of chapter N (used by chapter select for 6-16 and by the chapter tests). **Exported**: chapter select needs them |
| `game/tests/*.gd` | Headless tests (see below) |

## Running tests (headless)

```bash
godot --headless --path . --import          # once after pulling (imports assets)
godot --headless --path . --fixed-fps 60 --script res://game/tests/<name>.gd
```

The main tests and what passed on 2026-11-09:

| Test | Result |
|---|---|
| `opening_test` | 238 checks |
| `chapter_select_test` | 214 checks: all 16 chapter starts, plus the menu path; optional `-- 4 7` runs only those |
| `trailer_test` | 27 checks |
| `intro_trailer_test` | 20 checks |
| `trailer_menu_test` | run with `-- --trailer` |
| `pay_first_test`, `town_destruction_test`, `cinematic_test`, `roof_skitter_handoff_test`, `chapterN_test` | pass |

Notes:

- Tests print `TEST <name> PASS/FAIL` and finish with `RESULT`.
- These lines on stderr are headless noise: `Parameter "m" is null` (dummy renderer) and `Identifier not found: Game`
  at load. Ignore them.
- `chapter_select_test` can segfault *after* `RESULT` while the engine shuts down (many worlds loaded). That's a
  teardown quirk; the result line is what counts.
- Tests write to the same `user://` folder as the game. `chapter_select_test` backs up and restores the save; most
  chapter tests overwrite `user://veil_save.json`.
- On a Linux web sandbox, get Godot with:
  `wget https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip`.

## Building the Windows ZIP

1. Export the pack:
   ```bash
   godot --headless --path . --export-pack "Windows Desktop" <out>/TheVeil.pck
   ```
2. Put the `.pck` next to the existing `TheVeil.exe`, `TheVeil_TrailerMode.bat`, `Unlock_All_Chapters.bat` and
   `CHANGELOG.txt` (the exe is the unchanged 4.3 template; take it from the current ZIP).
3. Zip the `TheVeil/` folder and replace `docs/download/TheVeil_Windows.zip`.

The export filter skips `game/tools/build_*`, `game/tools/*.py` and `game/tests/*`. It keeps `game/chapters/setups/dev_chapter*.gd`.
- A new `class_name` needs an `--import` first, or it won't resolve. Loading scripts by path avoids that.

## Recent work (2026-11-08/09), and what still needs the owner's eyes

- **Trailer "The Change":**
  - Per-shot lenses, a camera clearance check, three-quarter framing, the Colossus walking at its legs' own pace.
  - The Hound snarls at the doors.
  - Fixed: the freeze after the bed scene (the trailer no longer sets off the town destruction).
  - *Needs visual test:* the framing of every shot, the Colossus shot, Eddie's head turn, the mist.
- **Intro:** the Colossus in the Veil now faces the camera and walks slowly. *Needs visual test.*
- **Pay before you leave** (before the Veil):
  - Walking out of the supermarket or game shop with unpaid items: the cashier or Eddie calls you back.
  - The till and Eddie take payment.
- **2-hour-skip crash:** fixed. The rubble's convex hulls took ~25 s in one frame; the longest frame is now 110 ms.
- **Chapter select:**
  - Each start is a complete state: flags, items, car keys, the car parked dead in the supermarket stall, the
    survivors, and earlier one-time scenes marked as seen.
  - Starting a chapter switches saving back on first. With saving left off (an interrupted trailer), the old save
    used to be loaded instead.
  - *Needs play-testing* of each chapter on Windows.
- **Merged on 2026-11-09:**
  - Codex: the "Watch Preview" menu button and `game/cinematics/`, the running-pose helper, gallery previews.
  - Cline: mostly Godot import output. Its code changes were already ported earlier, so the four conflicting
    scripts kept the ported versions.

## Gotchas

- **`game/tools/` has a `.gdignore`**: Godot skips it entirely, so nothing in it is exported, but headless tests on
  the source tree still see it. Anything the game itself needs must live elsewhere. The chapter set-ups moved to
  `game/chapters/setups/` for this reason: in the build they were missing, and chapter select loaded the old save.
  `chapter_select_test` checks this (`setups_exported`). To be sure a build has a file, grep the `.pck` for its path.
- Most `chapterN_test.gd` (and other tests built on the chapter set-ups) **overwrite `user://veil_save.json`**,
  which is the owner's real save on their PC. Back it up first, or run only on a machine without a real save.

- The headless dummy renderer returns zero for `MultiMesh` instance transforms. Store shelf positions come from the
  layout data instead (`store_merch._layout()`; see `trailer_director.shelf_of`).
- GDScript lambdas capture locals by value. Look nodes up after waiting.
- `Game.no_save` is on while the trailer plays. Anything that saves and then loads must make sure it's off.
- A chapter's displayed number is not the file's number (see `game/data/chapters.json`).
- Don't commit `.import` churn from local Godot runs unless it's intended.

## Mixamo-rigged NPCs (2026-11-20) - on branch `story/noah-rescue`
- Eleven NPC models come from Meshy as Mixamo-rigged GLBs with their own clips (`game/prototypes/npc_meshy/CHR_<slug>_Mixamo.glb`: bomber, woman_red_plaid, tan_jacket, eddie, bearded_man, police_officer,
  police_redhair, teen_blue_jacket, store_clerk, police_cap, elderly_woman). They are listed in `MIXAMO` / `PLAIN` in `game/npc/meshy_npcs.gd`. `NpcAnimator` "native mode" plays their Walking / Running / Jump /
  Chair_Sit_Idle_M clips while they move, jump or sit and poses everything else (idle, talk, scared, look-at) through bone aliases. Test: `game/tests/native_clip_test.gd`.
- Their faces are the painted neutral face only (`VeilPlainFace`): the expression work (face textures, movable brows, baked patches) was tried and removed; it is in git history (commits of 2026-11-20 up to 8eeb2075)
  if it is resumed (it was, another way, in build 35: "living faces"). The older non-Mixamo NPCs (Protagonist, Sarah, Lena, the cashier, plaid man) use the procedural gait blended with the retargeted Mixamo walk/run (`game/animation/mixamo_gait.gd`).
- Known: `gait_test` reports foot slip for those retargeted gaits; `chapter5_test` fails (also with the Mixamo swaps turned off: not caused by them, not investigated).

## Wildlife, wind, intro camera (2026-11-21) - on branch `story/noah-rescue`
- `game/animals/veil_animal.gd` (deer, rabbit: the clips that came with the Meshy models; raven: no clips came with it, its wing beat / leg tuck is posed in code) and
  `game/animals/wildlife.gd` (added by `world.gd`): a few animals near the player in the woods before the Veil, and ONE deer that bursts across the road on the drive into town
  (flag `deer_scare_done`, timed to pass about 0.4 s ahead of the car; it has no collision). Test: `game/tests/wildlife_test.gd`. Sizes, run speeds and foot slip need a visual test.
- Trees and grass sway in the wind: `game/world/tree_sway.gdshader` replaces the StandardMaterial3D of the scattered vegetation (`scatter.gd::_make_sway`); the global `veil_wind` is 1 before the Veil, 2.4 after.
- The intro's last shot starts on the player's roof (not in the car); lamp posts / signs in front of the supermarket arrival shot are hidden for its length (`world.gd::_hide_poles_in_view`).
- Each Mixamo NPC has its own AnimationLibrary (the imported one is shared by every instance and a native crash followed when one copy replaced a clip another was playing).

## Grimtalons, deer cinematic, stock-room retreat (2026-11-21) - on branch `story/noah-rescue`
- `game/animals/grimtalon.gd` (VeilGrimtalon): the bat-owl Meshy model (`game/prototypes/animals/MON_grimtalon.glb`, rigged, no clips: wings / legs / tail are posed in code). `flock()` makes swarms,
  `abduct(victim, exit_dir, cb, approach)` swoops, grabs a person by the shoulders and climbs away. Used by: `wildlife.gd` (two flocks over the town once the Veil is up), `world.gd::_tripod_encounter`
  (a swarm round the Colossus), `intro_cinematic.gd` (a swarm round the intro's Colossus), `living_town.gd::_frank_taken_by_grimtalon` (replaces the Skitter dragging Frank; `-- old_monsters` keeps the Skitter).
  Preview GIF: `docs/grimtalon_preview.gif` (made by `game/tests/grimtalon_gif.gd`, windowed). Test: `game/tests/grimtalon_test.gd`. Sizes, colours and the look through the mist need a visual test.
- The deer on the drive is a cinematic (`wildlife.gd::_cine`): only on a straight stretch, hard brake, deer stops ~1.7 m ahead of the bumper, freezes, bolts, two lines, the drive resumes. `opening_test` sets the flag
  `deer_scare_done` so its autopilot drive is not stopped.
- Game-shop retreat (`world.gd::_shop_seated_talk`): Eddie runs ahead and opens the stock-room door, the protagonist and Marcus go in, Marcus closes it. Seats: `_seat` edge 0 (on top of the boxes).
- Tentacles: the back-gate trio is slimmed (`garage_tentacle.gd::THIN`, thickness only, length unchanged); the street tentacle's mound is scaled to its girth (`tentacle_escape_shot.gd::MOUND_SCALE`).
  Both need a visual test.


## Houses and shop stock (2026-12-23) - on branch `claude/confident-archimedes-l9gzf1`
- **Houses:** all nine designs are wider and re-planned. Rooms / doors: `THE_VEIL_ASSETS_V2/03_Residential/Source_Scripts/plans.py`; furniture: `layouts.py`. After a change, in this order:
  `python3 game/tools/check_house_layouts.py` (nothing overlaps, wardrobes / drawers / doors can open, a person 0.72 m wide reaches everything) > `build_residential.py` > `python3 game/tools/refit_houses.py` (lots, map,
  walkways, loot spots) > `--import` > `build_destroyed_houses.gd` (the wrecked versions) > `--import`. Story positions inside houses are in the chapter scripts: rerun `chapter10_staging`, `chapter11`, `rendezvous_house`, `house_audit`.
- `game/npc/companion_follow.gd`: a companion that is covering ground is never "recovered" (that was the jumping about). Saves made inside a house before this change may put the player in a wall: restart that chapter.
- **Shop stock:** `game/prototypes/shop_products/` (`shop_products.glb`: 108 products, one 'tex/<name>.png' each; `shop_fixtures.glb`: checkouts, produce, console wall, glass case, demo station, posters, counter).
  Made by the scripts in `game/tools/blender/` (Python `bpy`, no Meshy): `make_shop_art.py` > `make_shop_products.py --tris` > `game/tools/restock_shops.py` (what stands on which shelf: `MERCH_LAYOUT.json`) ;
  `make_fixture_art.py` > `make_shop_fixtures.py`. Loaded by `game/world/store_merch.gd` (products) and `game/world/market_fixes.gd` (fixtures: cuts the old ones out of the furnishing mesh; colliders stay the pack's own).
  Paper goods, cleaners, cooking stuff, games and films can be looked at, not taken (`store_merch.look_of`). Tests: `shelf_pick_test`, `market_fixes_test`.
- **Before every export** (and after importing a fresh copy): `godot --headless --path . --script res://game/tools/check_import_textures.gd -- fix`, then `--import` again, until it says PASS. A model imported before its
  images silently has no texture (the white ground in the first build of 2026-12-23).
- `python3 game/tools/check_wall_gaps.py -v`: cracks between walls, ceilings and floors in the houses (run it after a change to `house.py` / `plans.py`).
- Frank is no longer in the town (he only had the old model): the police officer plays his scene. `-- old_npcs` still has him.
- A full `--import` of the repository can hang on the `.blend` files in `creatures/` when Blender is not set up; import a copy without that folder.

## People walk, shop cases, dead ends (2026-12-23) - on branch `claude/confident-archimedes-l9gzf1`
- **Nobody blinks in live play.** `world.place_survivor` and `companion_follow.recover_behind` make a person who is in the scene WALK there (`_walks_there`, `walks_up`); they are put there only on a load, behind black, or when far off
  and unseen. Never set an NPC's position directly in a scene: use these, `animator.walk_to` or `slip_to`; what comes after a walk goes in `animator.when_there(...)`.
- Somebody in the way holds a walker (or the player) for 1.5 s (`NpcAnimator.PEOPLE_WAIT`), then they go through that person; walls, doors and furniture stay solid. Test: `pass_people_test`.
- `world.npc_route` finds the floor under each cell from the one before, so ways go up and down porch steps. A blocker meant only for the player goes on layer 512 (`PLAYER_ONLY` in `player.gd`).
- **Never `await tween.finished` on a tween that may be over**: it waits for ever (this froze Chapter 14 after "Keep moving"). Guard with `if tw.is_running():`. Check: `python3 game/tools/check_tween_waits.py`.
- Shop shelves: labels come from `game/tools/blender/make_price_labels.py`; `python3 game/tools/check_shop_shelves.py` finds products sunk into each other or a shelf. Picking a game or film up, turning it and putting it back: `game/interaction/inspect_case.gd`
  (test `inspect_case_test`).
- Chapter tests: `walk_aid.gd` walks the robot round obstacles, `choice_hand.gd` answers the choices.

## The fear director (2026-12-23, scare plan step 1) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/fear_director.gd` (`world.fear`): from the first night on, every 40 - 95 s of free play the sound sinks away (`Sfx.hush`) and one small wrong thing happens, or (1 in 4) nothing: steps overhead, a scrape, steps that follow, knocks,
  a door the player shut standing open, a rattling pane, a Skitter crossing or watching, the torch dying. Its header lists the rules. Frequency: `GAP`, `NOTHING`, `WEIGHT`; places: `prepare()`; story set pieces it stays out of: `SET_PIECES`
  (**add the flags of any new chase / siege there**). `-- fear_fast` (TheVeil_ScareTest.bat): five times as often. It replaces the random far sounds of `veil_score.gd` once `p3_doors_shut` is set.
- Ceilings and roofs have NO collision: "is there a roof over this spot" is `fear.ceiling_over(p)` (house floor plans), not a ray.
- Tests: `fear_director_test` (every event, and that no shape comes or goes in view), `fear_soak_test` (left to itself). How scary it is needs the owner. Still to do: step 2 (six big jumpscares: Chapters 6, 8, 11, 12, 13, 14) and step 3
  (less predictable attacks, a Scare intensity setting).

## Cinematics made coherent (2026-12-23) - on branch `claude/confident-archimedes-l9gzf1`
- **The Colossus's eye** (`tripod_eye.gd`): the light cones white the picture out when they point at the lens, and the mist covers the ball. A scene that shows the eye calls `show_eye()` / `open_eye()` (a lidded, veined ball drawn
  through the mist) or the whole shot, `scare_shot(cam, on_open)`; afterwards `hide_eye()`: while `through_fog` is true it is drawn through walls too. Used by the street encounter, the end of the intro, the death scene, Chapter 16, the preview.
- **Street encounter** (`world._tripod_encounter`): the officer is taken DURING the shot (`living_town.snatch_in_shot`), then the eye finds the player, then control comes back at the refuge door with nothing left that holds them.
  Rule for every scene: tell the player to do something only when they can do it.
- **Stock room** (`world._shop_seated_talk`): everybody goes through `DOOR_MID_OUT` / `DOOR_MID_IN`; Marcus's chair stands there from the start (`_stock_chair`). The Mixamo sit clip had its hips 0.4 m off: corrected in `npc_animator.gd` for all.
- **Garage tentacle** (`garage_tentacle.gd` + `game/enemies/tentacle_limb.gd`): ONE long limb, moved as a whole (set `head`, `feed`, `point`, `hook`, `writhe`, `wrap`). Its model is the Meshy tentacle uncoiled by
  `game/tools/blender/unroll_tentacle.py` (`MON_tentacle_long.glb`, 28 even bones): the coiled original crumples when stretched. Use the limb for any new tentacle scene.
- `grimtalon.abduct`: the bird arrives with its talons on the shoulders and wheels into the climb (the victim used to jump 2 m in a frame). Chapter 9: Sarah gets out of the doorway before the shelves are shoved over it.
- The "[Mouse] Turn" prompt of a case in the hand stands at the bottom of the screen (`hud.set_prompt`).
- Tests: `colossus_retreat_test` (street + stock room), `loading_door_test` (the garage), `inspect_case_test`.

## The places of Chapters 13, 14 and 16 (2026-12-23) - on branch `claude/confident-archimedes-l9gzf1`
- The maintenance station (outside, inside, tunnels, sealed chamber), the guard office / yard of the closed district, the galleries, the ancient passage, the great chamber and the way out are models: `game/prototypes/places/*.glb`, made by
  `game/tools/blender/make_place_art.py` (signs, dials, papers: one sheet per language) > `make_places.py [name ...]` (+ `make_places_b.py`; the kit: `place_kit.py`; Python `bpy`, no Meshy) > `--import`. Rooms are closed shells, so no gaps.
- `game/world/place_kit.gd` (`VeilPlaces`): `put` a place, `part` / `swing` / `show_part` its moving parts, `light` its lamps. Solid extras: `places/solids.json` (written by the maker).
- The boxes in `chapter12.gd`, `chapter13.gd`, `chapter15.gd` are only what is walked on and run into (`VeilPlaces.undraw`): **change a wall in both places**.
- What is worked: fuse locker + main fuse box + power cabinet, door button, gate crank + gate winch, slab hoist + girder, two levers + seal wheel. Markers, prompts and objectives name exactly these.
- Test: `places_test` (3,000 lines of sight per spot find no gap, nothing floats, everything usable can be seen; `-- v` lists). The reception desk's top is at 1.05 m though its collision box is lower: put things on it at 1.055.

## The script, scenes and attacks, hands (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **`docs/story/SCRIPT_as_played.md`** is the whole story as the CODE plays it (scenes, choices, attacks, what they cost), then what was incoherent: fixed, or the owner's call (A - F). READ IT BEFORE CHANGING THE STORY. Edit
  `docs/story/script_source.md` (`{{dialogue_id}}` becomes the real lines), then `python3 docs/story/tools/make_script.py`. The B1 - B5 files there are older PLANS.
- **No attack while a scene holds the player:** `world.player_held()` (talk, choice, held moment) / `world.in_talk()`. `hound_ai.gd` keeps off by itself (`scene_rule = false` when a scene drives it; `leave(to)` sends it away); any other attacker
  or reset asks `player_held()` first. Harm that is the cost of a choice: `player.hurt_in_scene()` (never kills). Test: `scene_rule_test`.
- **Who knows what:** lines for "Noah is home" are `<id>_noah`; Chapter 16's `_cast` gives an absent person's line to somebody who is there; who arrived by themselves in Chapter 9: `chapter8.arrivals()`. David (speaker "Survivor") is a man and the
  supermarket's clerk. After any dialogue change: `python3 game/tools/check_story.py`.
- **Noah's rescue** (`chapter12_noah.gd`): the knock is refused while hunted, the Hound is called away by it for good, Marcus waits at the last post and runs up. Tests: `chapter12_noah_test`, `noah_late_test`.
- **Hands** (`game/prototypes/hands/hands.glb`, made by `game/tools/blender/make_hands.py`; shown by `game/world/view_hands.gd`): one pose per thing held (gun, support, torch, bottle, bar, pack, can), fingers fitted to the object itself.

## Chapter 13's map, spiders and run home (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **The map** on the mill-house floor: `game/world/spread_map.gd` (creased sheet, `unfold()`), art by `game/tools/blender/make_tunnel_map.py` (`game/prototypes/ch16/tex/tunnels_<lang>.png`; words in its table).
- **The Skitters from the vent**: `game/enemies/skitter_pack.gd`: three that keep to a path (`chapter12.gd::CHASE`), slower from `slow_from` (the ramp). They reach the open door: `_pack_through` kills; a retry always begins at the records
  (`_restart_chase`). Only the yellow button shuts the door; `shut_out()` has them hit it and leave out of sight. The three of the cinematic are the pack: never spawn or free one in view.
- **Noah's house**: flag `ch12_noah_door` (door open, the player walks in) > talk in the living room > `ch12_noah_found` (saved there) > the run home (`chapter12_noah.gd::_run_tick`): birds circle, then `game/encounters/claw_run.gd` along `RUN_WAY`
  (LEFT / RIGHT / DOWN; difficulty: `HIT` and the windows in `_start_dive`), `_grab_noah` half way. Tests: `skitter_chase_test`, `chapter12_noah_test`.

## Chapter starts are the played story (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- `game/chapters/chapter_select.gd::_carry_over`: `BEFORE` (flags seen / survived by chapter), `TAKEN` (one-time things already picked up), `NIGHTS`, `_shelter` (stores, nights, trust, wounds), gun, Noah home from Chapter 14. The set-ups
  (`dev_chapterN.gd`) stay the chapter tests' own.
- What is right is MEASURED: `game/tests/data/chapter_starts.json` is what a real play-through carries at each chapter's first moment. **When a chapter gives, takes or flags something new, add it there and in `BEFORE`.** Test: `chapter_state_test`
  (`-- 12 13` for some): flags, pack, everybody on the floor and apart, the marker.
- `objectives.json`: `"away": true` = the thing to do is out here, so the HUD never falls back to the SHELTER marker (only on the player's own supply trips). Set it on every new step away from the shelter.

## Things the player does by hand, and scenes that hold (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **Minigames** (`game/minigames/`): `VeilTurnTask` (a crank or wheel turned with the mouse: gate winch, slab hoist, the seal wheel), `VeilTimingRing` (one press as the ring closes), `VeilBreakerPuzzle` (the station's power).
  Heavy things: `chapter13.gd::_heave` (the click struggle). Tests set their `static var auto`. Use these for any new mechanism; no fade in place of an effort.
- **Taking from a locker is two steps**: open it, then take what is in it (it comes to the hand). Trigger boxes stand in FRONT of the solid box, about 0.7 x 2 x 0.9.
- **Walking the player in a scene**: `VeilSceneWalk.lead` (`way()` finds the route); the caller holds before and after. Low mist on a floor: `VeilLowMist.fill`, never a flat quad.
- **Chapter card**: `hud.chapter_present(n, place)` (black, card, what comes next, fade in) at every chapter's start.
- **The yard of Chapter 14**: `game/encounters/cover_run.gd` (covers: `chapter13.gd::COVERS`); people bend double with `NpcAnimator.crouch`. The way out of the galleries is the red ladder's shaft and the `drain_hatch` in the yard.
- **The mill house's front door** stays shut while there is something to be said or chosen: `chapter10.gd::story_lock`.
- Nobody stands on the map: `chapter14.gd::_compute_spots` keeps clear of `c12.MAP_SPOT`. Talks of a group: one turn of the view, then steady (`_steady`).
- An NPC who walks and gets nowhere finds another way by itself: `NpcAnimator._headway` (counts in `reroutes`).

## The long walks (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **No walk of over 90 m is empty.** Measured: Chapter 8 store > car 111 m (`chapter7.gd::_birds_tick`: two Grimtalon dives, `BIRDS_AT`), Chapter 11 hideout > car 117 m (`chapter10.gd::_ground_tick`: `game/encounters/burrower.gd`),
  Chapter 14 manhole > mill house 111 m (`chapter13.gd::_home_chase`: `game/encounters/beast_chase.gd`). The rest already had something: Ch. 8 back (pack), 13 field and run home, 16 road. A new long walk gets one of these, not a new system.
- `beast_chase.gd`: anything big that runs the player down along a clear way while the player runs FREELY; speeds `NEAR` / `FAR` (the sprint is 4.3). `burrower.gd`: the ground lifts (`WARN`) before anything comes up; end it with `retire()`.
- `Sfx.play` with an unknown id is silent, with no error: check the id exists (`impact` was missing until now).
- Test: `long_walks_test` (`-- birds` / `ground` / `home`).

## Shelter doors, the spider on you (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **Shelter doors are always shut and the only way out is to go on with the story.** Houses: `game/world/door_keeper.gd` (`VeilDoorKeeper.keep`: shuts the door behind everybody, answers from the inside, opens from the outside). Mill house: a new indoor
  step goes in `chapter10.gd::INDOOR_STEPS`. Supermarket: "Continue Story" opens the doors only when the next step has `"away": true` in `objectives.json`; the supply trips of the exit menu stay. Test: `shelter_doors_test -- N` (N = 5 - 14).
- **The grass spider** (`chapter12_noah.gd::_spider_on_you`): it lands on the chest and is clicked off (`VeilStruggle.rescue`). Tests: `auto_spider`.
- Jumpscare sounds: `game/tools/make_scare_audio.py`. No falling low tones or slow wobble in them (they sound like a rubber ball).

## No old characters in a build (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- An exported game ignores `old_npcs` / `VEIL_OLD_NPCS` (`meshy_npcs.gd::enabled`), and a name with no new model is played by another NEW model, never the old body. Test: `cast_test`. A new speaker name goes in `MAP`.
- The main menu shows "Build N" (`config/version` in `project.godot`): **raise it with every ZIP**. Ask the owner for it when something looks already fixed.
- `docs/play/` (the browser game) is an OLD build with the old characters.

## The chosen partner, the edge of the world, how minigames look (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **Whoever is picked is who is there.** Chapter 14 lets the player choose; a helper borrowed from another chapter must be TOLD who comes (`c12._move_through(..., companion())`): each chapter's `companion()` is its own.
  Test every partner: `chapter13_test -- with=Eddie|Sarah|Ruth|Marcus` (fails if anybody else is near or speaks); `-- late` = does not hide from the crab in time.
- **Set a story flag that means "is now there" only AFTER the player has been moved** (the flag autosaves the position). `world_edge.gd` looks again at what stands before it warns, and leaves whoever is below ground alone.
  Chapter tests start from a set-up; a game played on from the chapter before builds its places later: check that way too.
- **The Shellcrawler** (Chapter 14): heard behind the shed (`CRAB_HIDE`), `HIDE_TIME` to get behind the rubble, comes round it by `CRAB_WAY`; the test measures that neither can see the other.
- **Everything worked by hand on the screen is drawn with `game/minigames/mini_ui.gd`** (plate, badge, dial, meter, key, mouse, lamp): use it for any new minigame. The breakers and the lever are clicked. Test: `minigames_test`.

## The pause menu, nobody carries the player, the handle in the hand (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **Scenes wait on the game's own clock:** `await Game.clock.frame` / `await Game.clock.tick` and `create_timer(s, false)`, never `get_tree().process_frame` / `create_timer(s)`: those run on behind the pause menu. What a minigame draws goes
  through `VeilMiniUI.sheet` or into the group `veil_overlay` (hidden while a menu is open). Check: `python3 game/tools/check_pause.py` (`--fix`); test `pause_test`.
- **The player never rides on anybody** (`player.gd`: `platform_floor_layers`, `_free_of_people`): on a companion's head they were carried off through houses. Whoever runs along in a chase (`beast_chase.gd::_ally`) runs with walls. Test: `ladder_out_test`
  (`-- Marcus ride`).
- **Turning a wheel** (`turn_task.gd`): the player steps up to the REAL model (`part`: its turning node, axis +z towards the player; `grip`: its handle; `rim`: may be taken anywhere on the rim), the view stops square before it and
  stands still; a click takes hold of the handle, the mouse leads it round. No drawn wheel and **no hands on wheels or levers** (the owner's wish: arms only for things carried). The task turns `part` itself. Test: `wheel_test -- gate|hoist|seal`.
- **Shaking the view: only `world._shake`** (adds a difference to the camera's LOCAL place and takes it back). Never hold or restore the player camera's `global_position` while they can move: that left the eyes behind the body (32 m)
  at every step of the crab after the ladder. Test: `ladder_out_test` (`view_stays_with_the_body`; all four partners).
- **The yard of Chapter 14** (`cover_run.gd`): low from the first cover until the screen is dark; the crab is 1.6 times the town's (`chapter13.gd::grow_crab`) and stops at the wrecks (`_wreck_boxes`, layer 1024: only it runs into them).
- **Getting up off the floor** (`game/animation/get_up.gd`, by `NpcAnimator.set_downed("")`): roll, hands and knees, a foot under, stand. `an.getting_up()` is true meanwhile. Test: `get_up_test`.
- **Tentacles that come through an opening:** `game/enemies/feeler.gd` (`VeilFeeler.out`, then set `goal`; `strike`, `still`, `back`). Use it for any new one.

## The car, the deer, single scares (2026-12-24) - on branch `claude/confident-archimedes-l9gzf1`
- **Working on something small by hand:** `game/minigames/hand_task.gd` (`VeilHandTask`): the view leans in, the mouse moves the REAL part (`unscrew`, `slide`, `pick`, `place`, `pour`, `fill`, `crank`). Use it for any new repair or lock. Tests set
  `auto = "good"`; `car_hands_test` works everything with real mouse events and checks that nothing DRAWN stands between the eye and the part (collision hulls say nothing: the fuse box was inside the dashboard for months).
- **The car quest** (`car_quest.gd`): every site has its own fright or price: canopy Skitter / noise (petrol), the leg (van), the horn (fuse), the Shellcrawler (relay). Fuel in the tank is what was poured (`poured`).
- **The car in the story:** `game/world/car_story.gd` (it dies in the mist: `dies()`; Eddie at the doors: `at_the_doors()`), `game/encounters/car_escape.gd` (Chapter 11 by car). Flags: `ch10_drive_offer`, `ch10_drive_done`, `ch10_rode` (it lies on
  Main Street, Sarah rested, no burrower). Chapter select starts on foot; `-- car_ready` (TheVeil_CarTest.bat) starts Chapters 6+ with it repaired. Test: `car_escape_test -- rode|died|refused|none|dies`.
- **The deer** (`game/animals/deer_scare.gd`) and **three single scares** (`game/encounters/moments.gd`: window Ch 6, car roof Ch 8, ceiling Ch 11). Tests: `wildlife_test`, `moments_test`. Car sounds: `game/audio/car_sounds.gd`.

## The run, the office, the fridges, the heads (2026-12-24, build 19) - on branch `claude/confident-archimedes-l9gzf1`
- **A tentacle out of the road is `game/enemies/street_tentacle.gd`** (`VeilStreetTentacle.make`, `rise`, `want` / `lash`, `sink`): the road lifts and breaks into plates (`tentacle_mound.gd`), one limb feeds up through the hole and goes back down it; the
  plates stay broken. By itself it fights with `street_tentacle_ai.gd`. Use it for any new one; the old clips (`emerge` / `Retract`) blink. `burrower.gd` uses it too. (The mound's dirt was wound the wrong way round and never drawn until now.)
- **The run of Chapter 4** (`game/encounters/street_run.gd`, extends `claw_run.gd`: LEFT / RIGHT / DOWN): from the shop door round the broken road to the supermarket. A load at its beginning starts it again (`world._run_again`). Tests set
  `auto_all = "good"`; `street_run_test [-- none]`.
- **The back office** (`game/world/store_office.gd`): one room with the old washroom; couch (player), two-seater (Eddie), armchair (Marcus). The night's bed is a blanket and pillow laid on the couch (`phase4.gd`).
- **The shopping list** is a paper note on the left (`hud.show_list` / `hide_list`, `game/ui/list_note.gd`); it hides by itself while a menu or scene is up.
- **Fridges:** all twelve are the same cabinet with real products (`com_merch.py` DAIRY / FROZEN, `market_fixes.gd` CABINET). No goods painted on blocks.
- **Character models:** both sides of every face are drawn (`sarah_meshy_proto.gd::psx_look`), and `game/tools/close_heads.py` measures and closes openings and faces turned inwards. **Run it with `--fix` on every new character GLB**, then `--import`.
- **Intro:** birds are silent unless told (`grimtalon.gd::silent`).

## The eye, the deer on the road (2026-12-24, build 20) - on branch `claude/confident-archimedes-l9gzf1`
- **The Colossus's eye** (`tripod_eye.gd::STARE_CODE`) is a sheet that always faces the view (`_face_view`), drawn by its shader: hide, seam, lids, a black hole with a burning ring, mist across it. `mist_colour` = the colour of the scene's own mist.
  `scare_shot` reports `faces_view`. During a film shot: `hud.film(true)`, and `hud.film(false)` where the control comes back.
- **The deer** (`deer_scare.gd`, build 21) starts only where `wildlife.gd::road_ahead` says so (on the road, going its way, 78 m of straight road ahead); everything is staged along the ROAD, not along the nose of the car. The first only holds the
  eyes; the second runs into the RIGHT DOOR and stands dazed at the window (`_at_the_door` keeps every point of `HEAD_HULL` outside; the test measures its whole skin); the third leaps across before the bumper. NOT on the windscreen: no room there.
  `player_sedan.gd::break_side`: right front window and door mirror gone for good (flag `deer_hit`). A new scene on the drive uses `road_ahead` too.
- The owner may ask for pictures of a scene: then render it (`xvfb-run`, `--rendering-driver opengl3`, `RenderingServer.render_loop_enabled = false` until the shot). A test that only checks numbers passed an eye seen from the side.

## People stand with their hands down, breakers, pallets, the gas station (2026-12-24, build 22) - on branch `claude/confident-archimedes-l9gzf1`
- **Poses (the owner's rule): people stand with their hands DOWN at their sides**, never with the elbows bent and the hands held before the body. Only a hand that is talking comes up. Standing, sitting down and sitting are posed in
  `npc_animator.gd` (`HANDS`, `_arm_to`), not clips. Seats: the hips go over the front half of the cushion, on it (`store_office.seat_height`, `phase4._sit_on`).
- **No guiding lights and no bedding:** a place to go to gets the yellow diamond (`world._beacon`). The night's bed is the couch as it stands.
- **Every chapter opens with the card** (`hud.chapter_present`; `chapter_cut` where the player is free: it waits for the scene to end and holds them). A test that goes on after a chapter begins waits for `chapter_card_N` and the control.
- **The breaker box** (`game/world/breaker_box.gd`, model: `game/tools/blender/make_breaker.py`): Chapter 5 and Chapter 9 (there a cable is off, too). **Pallets and anything heavy:** `game/minigames/push_task.gd` ([W] pushes, clicks where it catches).
  `push_task_test` works both.
- **Noah's name in the dark** (`phase4.gd::_hound_charge`): the shape on the roof stands against a paleness (`_glow`): something black in the dark needs something pale behind it. Jammed doors: `VeilStruggle`. The test aid `choice_hand.gd` clicks.
- **The gas station:** Joan leaves the can and a box of rounds (flag `lt_joan_ammo`); the nozzle, hose and can are worked by clicks (`car_quest.gd::_pump_kit`). Ground under a roof: `_under`, not `_ground` (that finds the canopy).

## Car insides, the Hound's walk, Joan, houses (2026-12-24, build 23) - on branch `claude/confident-archimedes-l9gzf1`
- **The Hound came without a walk.** `Walk`, `Alert`, `Detect`, `Snap`, `Tug` are made from its skeleton by `game/prototypes/monsters_meshy/hound_gait.gd` (paws placed, legs bent to them). The clips that came with it for alert / detect stand a
  quarter turn to the side: never use them. A dog dragging somebody: `Tug` with `HOUND_GAIT.grip` / `pace` (see `living_town.gd::_joan`); the person: `NpcAnimator.set_downed("drag")` (the root is at the ankles), facing: `body_forward()`.
- **Joan** (`living_town.gd::_joan`): two dogs, one ankle each, off into the trees. **The petrol pump:** no spider unless the noise fills up; then `moments.gd::on_you` (from behind, clicked off, every time).
- **A Skitter close to the face** is black unless `VeilCreatureLook.close_up(n, eye, k)` lights it: its shader ignores lamps.
- **Hand tasks:** the pointer is held while something is held, 170 px do for a whole drag (`hand_task.gd::WAY`), any shaking loosens what sticks (`ROCK`); a lamp and mist-free air while working. Every task quiets the HUD (`hud.at_work`).
  `mini_ui.gd` has one look for all: `foot` (the line at the foot), `ring`, `pane`, `words_label`; font `game/ui/fonts/oswald.ttf`.
- **Car insides:** `game/tools/blender/make_bay_art.py` > `make_engine_bays.py` > `--import`; put in by `game/world/car_insides.gd` (cuts the bare tub out of the body, adds the bay). Own marks only (MERIDIAN, VOLTMAR), no real brands.
- **Houses:** the stairs are closed from behind and below, no roof boards in rooms: `python3 game/tools/check_house_inside.py` after any change. The house that heard the radio kills whoever goes back in (`moments.gd::taken`).
- **The shops by the game shop and the gas mart:** `make_street_art.py` > `make_street_shops.py`, stood by `game/world/store_interiors.gd`; loot lies on something, in sight.
- **While a save loads, walls and shelves are not solid yet** (rays and shape checks find nothing): whatever is placed then is looked at again a few frames later (`companion_follow.gd::_look_again`).
- **David** cannot be missed: a marker and Eddie point to him until he is spoken to; test `david_test`.

## Voices (2026-12-24, build 26) - on branch `claude/confident-archimedes-l9gzf1`
- **The people's voices are those of the owner's game "Worth a Fortune"** (repository `Second-Hand`), which they like: do not design other ones (two tries were turned down: formant words, a speech model). Six syllables per voice
  (`game/audio/voices/<voice>_0..5.wav`, copied unchanged; made there by `tools/make_polish_audio.py`), one every few letters while the subtitle types itself out, a breath at commas and stops: `game/audio/npc_voices.gd`, same pace, wander, moods and
  loudness as there. Who has which: `WHO` (**a new speaker goes in there**; `oldwoman` is still free). From the person's own mouth; after the mist a syllable now and then comes out far too low (`SLIP`). Thoughts (speaker "") are silent.
  Settings > Voices. Test: `npc_voices_test`.

## Monster sounds (2026-12-24, build 25) - on branch `claude/confident-archimedes-l9gzf1`
- **The owner's rule: nothing bouncy, silly, shrill or loud, and NEVER hard little clicks in a quick row for legs (they are Mr. Krabs walking).** Feet of spiders and crabs are a dragged rustle or a heavy slab with gravel. No sine that slides, no `Sfx._make`
  wave for a creature: `Sfx.bank(...)`.
- All of them (`game/audio/library`, `game/audio/encounters`, the footsteps of people, `ve_impact`, `ve_hurt`) are made by `python3 game/tools/make_monster_audio.py [name ...]` out of recordings of real animals (`game/tools/monster_sources`, CC0; origins in
  `SOURCES.txt`): recipes in `make`, brightness `BRIGHT`, loudness `LOUD`. It keeps each file's length and the times of its hits (`slots.json`), so scenes stay in step. `--judge <folder of the sherpa-onnx audio tagger>` makes several takes and keeps the one
  that is heard most as an animal and least as knocks, music or an engine (`LIKE`, `NEVER`, `WORST`). It replaces what `make_scare_audio.py` made of `scare_shriek` and `spider_*`: do not run that one for them again.

## Nobody walks out of a scene (2026-12-24, build 25) - on branch `claude/confident-archimedes-l9gzf1`
- **`world.stay`** (`game/world/scene_stay.gd`): while a scene is talked through, or something is about to come, and the player is free to move: `stay.room(id, node, rect, doors)` (a room; its doors are shut and stay shut), `stay.here(id, r)` (a circle),
  `await stay.back(id)` right before the moment the scene is made for, `stay.done(id)`. The step slows down to nothing at the edge; "Stay close and listen". **Every new scene that waits for words with the player free uses it.** `chapter5.gd::_say_wait` does by itself.
- Used by: the radio (Ch 6: the kitchen), every `_say_wait` (Ch 6, 7, 8, 11), the night talk (Ch 5), the lights (Ch 9), the lines outside the shelter (Ch 10), the refuge while they come in (Ch 11). Test: `stay_test` (runs for the doors all through the radio).
- A locked door tried while somebody is talking only rattles: its line used to wipe the talk out (`interactable.gd`).

## The Hounds in the store (2026-12-24, build 27) - on branch `claude/confident-archimedes-l9gzf1`
- **A Hound in a scene is driven by `game/enemies/siege_hound.gd`** (`VeilSiegeHound.of(world, hound)`): `run`, `leap`, `maul` (at a door, a gap, again and again), `seize` + `tow` (jaws on an ankle, a tug-of-war with `want`), `let_go`, `leave`.
  It is always at something, never stands in a stance or walks laps; it is made out in the mist where nobody looks and leaves the same way. Never tween a Hound's position, never `Alert` as a way to wait.
- **Chapter 9** (`chapter8.gd::_hound_burst`, `_sarah_bite`, `_shove_aisle`) and **Chapter 10** (`evacuation.gd`): four runs are the player's own (`_free`: hint + diamond, a time limit, then they are led); the rest is held. Shelves: `push_task.gd`
  (`"key": "S"` pulls; `pose`, `feet`, `tick`, `shove_back`). The player can die on those runs: a load begins the warning again with everybody back in the store (`chapter9.gd`, setup). `evacuation.gd::auto = true` runs the player in tests.
- The front doors stay broken open through `chapter5.gd::doors_smashed` (Chapter 6's tick used to pull them shut, and the Hounds never got in).
- Test: `siege_test -- 9 | 9_ignore | 9_lose | 10 | 10_leave | 10_lose | 10_david | 10_stand | 10_die`: watches every frame for jumps, things that come or go in view, sliding or idle dogs, a view that whips round. **Run all nine after any change there.**

## The player sees what a scene is about (2026-12-25, build 28) - on branch `claude/confident-archimedes-l9gzf1`
- **The owner's rule:** when something happens, the player stands where it is in plain view and looks at it, and everybody has a place of their own. `game/world/scene_gaze.gd` (`VeilSceneGaze`): `await face(world, at, secs, {"id": ..})` walks
  the player to the nearest spot with a clear line when there is none from here, then turns; `stand` = only the walk; `mark(world, id, at)` = noted (and printed as `GAZE id seen / NOT SEEN: what is in the way` in headless tests). **Every new
  scene, scare or attack that holds the player starts with `face` / `stand` and has a `mark` at the beat it is made for.** Used in Chapters 8 - 13. Never only turn the view towards something: it may be behind a wall.
- **Chapter 9** (`chapter8.gd`): the barricade is built by hand (`_repair`: pallets with [W], then `_nail_boards`: three boards lifted and nailed; the tape is for the cable at the panel). After the lights, setting foot in the store takes the player to
  `STAGE`, the others to `PRE_*`; Eddie speaks there, then the blows come down the corridor in front of them. Stage and seats are measured: `siege_test -- 9_at_X_Z` starts from anywhere in the store and checks sight and that nobody stands in anybody.
- The far light of Chapter 12's end (`FAR_LIGHT`) stands behind a window of HOUSE_19: move it with the house.

## Who is with you, the voice in the mist, runs (2026-12-25, build 29) - on branch `claude/confident-archimedes-l9gzf1`
- **Who was taken in is asked in ONE place: `game/world/who.gd` (`VeilWho`: `rs()`, `david()`, `gone(k)`, `here([...])`, `hurt()`).** Never assume Ruth, Sarah, David or Marcus is there. A dialogue with somebody absent plays its `<id>_nors` version
  (`game/tools/nors_lines.py`), and a line of somebody who is not there is never spoken. Whoever was not brought back comes to the front doors (`game/world/door_call.gd`): the player lets them in or turns them away for good (`rs_refused`,
  `david_refused`), and the later chapters go on without them (who is bitten, who gives the gun, who can be a partner). **Every new scene is run with `-- alone`, `-- nors`, `-- nodavid`** (TheVeil_AloneTest.bat). Tests: `door_call_test`, `siege_test -- 9_nors | 10_alone ...`.
- **The voice in the mist IS the Hound** (`chapter6.gd::_mimic`, only when the player checks): its back to them, the voice out of it, it turns, runs without a sound, has the leg, then the run. Test: `mimic_test [-- lose]`.
- **Click-to-run chases** (`game/encounters/run_struggle.gd`): `prepare()` plans the way round every wall before the run; hurdles are jumped with [SPACE] (missed: slower and a bruise). Test: `run_path_test -- 7 | 8 | 7_bad`. The struggle's box is one slim line at the
  top of the screen (`struggle.gd::PLACE`): nothing may cover the words.
- **Grimtalon dives** (`bird_snatch.gd`): 1.45 s, from behind to the front or the other way round.
- **Car:** the van's tentacle comes up through the road beside the player (`car_quest.gd::_under_the_van`); the wreck's door is opened by hand and stays open; petrol: hold to pour (`VeilHandTask.empty`), nothing is spilt; the fuse goes into the box under the
  steering wheel (`VeilCarInsides.DASH_FUSES`). The player's dead car says one short line unless they are out scavenging (`expedition.dead_car`).
- **The couch** offers the night whenever there is one (`phase4.gd::_couch_tick`): [E] Sleep after a finished chapter, [E] Rest Until Tomorrow on other days. Test: `couch_test -- 6 | 7`.
- **Joan** is in the gas mart from the start (`living_town.gd::JOAN_INSIDE`) and comes out by its door. Test: `joan_test`.
- **A shelf that is moved** (`gondola_aisle.gd`) takes its products and its price labels along (`store_merch.detach_labels`); `shed()` drops a few on the floor.

## Nothing pops, nobody who is gone is there (2026-12-25, build 30) - on branch `claude/confident-archimedes-l9gzf1`
- **No creature comes or goes in plain sight.** `VeilCreatureLook.apply_skitter` / `apply_ground` let anything made more than 12 m off come out of the mist by itself (`mist_k` in the shader); take a creature away with `VeilCreatureLook.leave(n)`, never with
  `queue_free()`, unless the screen is black. The fear director's shapes check their whole body, legs too (`_body_seen`), stand only where there is cover to run to (`_way_out`) and go only when wholly hidden or lost in the mist.
- **`game/tests/line_watch.gd`** runs along with ANY test when the environment has `VEIL_LINES=1`: prints every line spoken, `WHO ...` (somebody who is gone speaks, stands there, is named on the screen, speaks from far off) and `POP ...` (a creature that is there
  or gone from one frame to the next in view). **After any change to a scene run its chapter test with it, plain and with `-- alone`, `-- nors`, `-- nodavid`, `-- nomarcus`.** (Marcus is named after his death on purpose.)
- **Never switch off a door inside a shelter** to keep the player at a scene (`door_call.gd::_quiet` did: whoever began Chapter 7 in the back office was shut in while somebody knocked). Test: `start_free_test -- 6 | 7 | 8 | 9 | 10`
  (starts the chapter, walks out of the office to the front like a person).
- `VeilSceneWalk.lead` moves the player with the collisions off; it goes round walls by itself, but give it `way(...)` and an end point in the open. The wall inside the supermarket's doors (x -0.6..0.6, z 3.2) has its openings at x = +-1.6.
- `VeilWho.gone(k)` also knows who was left at the fence in Chapter 15. Words: `<id>_solo` = only Eddie is left; an objective may have `text_nors`.

## Trees, ground, runs, going further (2026-12-25, build 32) - on branch `claude/confident-archimedes-l9gzf1`
- **Trees and the bench** are made by `python3 THE_VEIL_ASSETS_V2/02_Town/Source_Scripts/trees.py` (then `--import`): leaf cards sit on twigs, and every vertex carries what the wind does to it (COLOR: r = how far out on its branch, g = that branch's beat,
  a = free leaf edge). `game/world/tree_sway.gdshader` bends wood and leaves by the same height, so they never part. A new tree is made there; one without those colours only bends.
- **The ground** is one painted material (`game/world/ground/ground_blend.gdshader`, put on by `grass_field.gd::paint`): lawn, worn grass, leaves, earth from `control.png`. **Grass:** `game/world/grass_field.gd`, blades round the camera, where `grass.png`
  says. After houses, roads or lots moved: `build_ground_mask.gd` > `python3 game/tools/make_ground_map.py` > `--import`. No grass is made without a screen (tests: `force`).
- **Click-to-run chases** (`run_struggle.gd`): hurdles stand 14 m apart at least (`APART`), long side across the way; whoever runs them down keeps coming to the end. Both runs (Ch 7, 8) end INSIDE the store: `game/encounters/store_run.gd` then has the Hound
  or the Skitters at the glass and off.
- **Chapter 8's choice** (`chapter7.gd::_going_on`): the barrier with a box and more trust, but the pack is closer; or a better start home.
- **Whoever else fires a gun:** `game/npc/npc_gun.gd` (`VeilNpcGun`). Marcus covers the player with it in Chapter 10 (`evacuation.gd`, PUSH_BACK).
- **The night comes at once** where nothing else is left to do: `rest_point.gd::bedtime()`; nobody can go out then (`may_go_out`).
- **Stairs:** `game/data/house_stairs.json` is measured from the house models by `python3 game/tools/make_house_stairs.py` (`--check`): run it after any change to a house. The player gets free when wedged (`player.gd::_wedged`). Test: `stairs_test`.
- **Going into the rendezvous house** nothing holds the player (`chapter9.gd::_rendezvous`): the others walk in behind, the talk, dark, card, on in the same room. Test: `rv_walk_test [-- lost | block | alone | nors]`.
- Marcus hands the gun over AFTER his "you're back" talk (`sidearm.gd::report_first`).

## What shows itself attacks (2026-12-25, build 33) - on branch `claude/confident-archimedes-l9gzf1`
- **The owner's rule: no scare in which an enemy turns up within reach of the player and then runs off.** They are aggressive through and through. A creature that is seen close by ends in `VeilMoments.on_you` (one it leaps from: `on_you(n)`; out in
  the open: `charge(n)`; from behind: `on_you()`): clicked off, too slow = it bites and hangs on (health, never the life), then it is flung off and **dies there** (`_dead`: lies until nobody looks). What only passes is far off in the mist or behind
  glass that holds. **Every new scare follows this**; the player is never made to look at something for no reason (Chapter 11's look at the floor).
- Changed to it: `moments.gd::window` (Ch 6: through the glass; the pane stays out: `break_pane`), `ceiling` (Ch 11: right behind the head at the REAL height of the ceiling, 3.2 above the lot), `chapter10.gd::_skitter_scene` (it stops in the road and
  comes), `chapter14.gd::_window_attack` (hold the window), `car_story.gd` (off the roof on to the player), `car_lost.gd` (whoever comes within `NEAR` of the lost car), `car_escape.gd::_stranded`, `road_home.gd` (they ram the car), `fear_director.gd`
  (a watcher that is seen charges, a crossing comes round from behind; `ATTACK_REST` = 200 s between two; off in headless tests unless `fear.attacks = true`).
- Tests: `moments_test`, `fear_director_test`, `fear_soak_test`, `mailbox_carlost_test`, `road_home_test`. A robot sets `moments.gd::auto_on_you = "good"` AFTER the world is made (before it, other scripts' `auto` can be lost).

## The car's dashboard, the end of Chapter 11 (2026-12-25, build 34) - on branch `claude/confident-archimedes-l9gzf1`
- **The dashboard works and is the same before and after the repair:** `game/vehicles/car_dash.gd` (child `Dash` of the sedan); model: `game/tools/blender/make_car_dash.py` > `--import`; it takes the place of the plain box cut out of the body
  (`car_insides.gd::CUT`). The numbers of `CLUSTER` / `RADIO` stand in both files. Instruments and radio face are drawn live on two sheets. No fuel box or km/h on the screen any more: the dash shows it.
- **The radio is worked by hand** ([Q] leans over to it, one can go on driving): knobs, presets, search, 88 - 108 MHz (`player_sedan.gd`: `STATIONS`, `set_freq`, `radio_tuned`). Under the Veil only noise, louder when something is near, and one spot where
  something calls (`HAUNT`). While it is on the game's own music STANDS STILL (`sfx.gd::_apply_duck`), new music too.
- Every start of the car is the same (key, starter, lamps, needles); `hot_start` = it has just been started by hand. Before the Veil the tank runs low as one drives (`gauge_fuel`): display only.
- **The end of Chapter 11** (`chapter10.gd`): the others come in one by one, each to their own place, while the player is held beside the door; the watch at the window (`_watch`) begins and ends on black, everybody already where they stand, and shows the
  Colossus going by (thinner mist while it lasts). Tests: `mill_watch_test [-- lost | nors]`, `car_dash_test`.

## The hunt, hiding, living faces (2026-12-25, build 35) - on branch `claude/confident-archimedes-l9gzf1`
- **A creature of a supply trip knows only what it saw or heard** (`game/world/hunt.gd`, `world.expedition.hunt`; the brain stays `hound_ai.gd`, which asks `ai.mind`; story creatures have no mind and are as they were). Never write the player's place into
  `_last_seen`: use `ai.told(at, sure)`. Lost: it runs to the last place, then looks at a `plan` of places (behind corners and cars, the rooms of a house, before the hiding places), then goes.
- **Anything the player does that makes a noise** calls `get_tree().call_group("veil_hunt", "heard", at, reach)`. Doors 14 m, drawers 8 m; crouched 4 / 2.5 m (`interactable.gd`).
- **Houses** (the 22 of `scavenge_houses.json`): each has a grid made when the player is near (`Nav`); `guide()` leads along it with the collisions off, so nothing gets wedged; a shut door is broken (`SMASH`), and stays open. The crab is too broad:
  it stays at the door. After a change to houses or furniture: `hunt_test`, `hunt_test -- walk=0 | 1 | 2`; the hunt itself: `-- hunt`.
- **Hiding** (`game/world/hide_spots.gd`): every wardrobe (open it first) and bed. `player.hiding`; whoever saw them get in drags them out into a struggle.
- **Living faces** (`game/npc/living_face.gd` + `.gdshader`): 13 people blink, talk with their voice (`syllable`), and have moods (`MOODS`; `feel(mood, seconds)`; per line: `world._line_mood`). Nothing is painted: a skin-thin copy of the front of the
  head shows their OWN face bent a little, and is not drawn at all while the face is at rest. Pictures and marks (eyes, brows, mouth): `python3 game/tools/make_face_maps.py` > `--import`: **run it after any change to a character's GLB**, and add a new
  person to its `MARKS`. Test: `living_face_test`. The protagonist's and Lena's keep their own systems (Noah has a living one).

## What each creature is good at, yells, the microphone, eyebrows (2026-12-25, build 36) - on branch `claude/confident-archimedes-l9gzf1`
- All in `game/world/hunt.gd`, supply trips only. **Hound:** smells where the player walked (`trail`, `scent`, `SMELL` seconds; the car breaks it off); at a hiding place it noses: "DON'T BREATHE", hold [SPACE] (`_nose`, `BREATH`). **Skitter:** a shut house
  is entered over the roof and through a window (`_find_windows`, `_pick_windows`, `roof_way`, `_over_the_roof`; windows are read from the house's own mesh, the roof is a solid on layer 2048 for rays only); the torch is seen from further off, right in its
  eyes it stops it for 1.5 s (`dazzled`). **Crab:** nearly blind (who stands still is not seen), hears 1.6 times as far, breaks the front door in two blows and stands there. **Learning** (`wise`, `world_state["hunt_wise"]`): hiding and thrown things work
  less the more often they have worked; one forgotten a night.
- **Settings > Scare intensity** (`Game.settings["scare"]` 0 / 1 / 2): fear director (`often()`), cooldowns (`expedition._lvv`), sight, hearing, smell, breath, how loud a jumpscare is. The story's own scenes stay.
- **Settings > Microphone** (`game/audio/mic.gd`, OFF until the player turns it on): out scavenging and in a hiding place what is said aloud is heard (`hunt._microphone`). Only the loudness is measured; nothing is recorded, kept or sent: keep it so.
  Tests: `VeilMic.fake`, `fake_alive`. With a working microphone (`VeilMic.works()`) the breath in a hiding place is really keeping quiet ("DON'T MAKE A SOUND"); without one it is [SPACE]. The menu asks once (`main_menu.gd::_ask_microphone`).
- **Yells** (`game/audio/yells.gd`, `game/audio/yells/`): everybody cries out in the voice they talk with (made by `game/tools/make_yells.py`, WORLD vocoder). `Sfx.play("hurt", at)` finds by itself who stands there; fear: `VeilYells.cry(body)`,
  `.player()`, `.companion()`. **A new voice: run the tool for it.**
- **Eyebrows** are painted anew by `make_face_maps.py` (`brows`) as a layer of their own (`<slug>_brow.png`) that moves in one piece; the patch of `living_face.gd` is therefore always drawn (up to `FAR`).
- Tests: `hunt_test -- arts` (all of the above), `-- roofs`, `living_face_test`.

## The nights in the supermarket (2026-12-25, build 38, supplies step 1) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/nights.gd` (`world.nights`) + the sheet `game/ui/evening_panel.gd` ("TONIGHT"): before bed the player settles who eats (one food + one water each), medicine, who keeps watch, boards on the back door. It takes the place of the couch's plain
  questions from Chapter 6's evening to Chapter 9's (`running()`); hung into `rest_point.gd` (`evening`, `the_night`, `morning`). Without a screen it is OFF (`VeilNights.on`), so the older tests keep the plain questions.
- **How a night goes** (`holds()`): boards (0 - 3) + watch (2, or 1 when tired / hungry / hurt) + Scare intensity (Low +1, High -1) against `THREAT` (3, 4, 5; Chapter 9's evening 0: the story had its attack). Enough = only heard; one short = hold the door;
  less = hold it longer, then nail a board by hand. Lost = a Skitter is on the player (`moments.on_you`), stores lost, the guard hurt. All of it begins and ends on black, everybody put back where they were.
- **Hunger** is its own thing (`survivors.gd`: `hunger`, `weak`, `feed`), never health: nobody dies of it. Weak or hurt: limps, hurt face (free time only, `_show_it`), says so, cannot go on trips.
- Boards: item `barricade_boards`, stock `boards`, six places in `expedition.json`. In code David is "Survivor": show him by `VeilNights.called(n)`. Test: `nights_test -- quiet | hold | lose | nail | story | last | places`.
- Step 2 (the trips themselves): build 42, below.

## Story, supply runs and the car (2026-12-25, build 39) - on branch `claude/confident-archimedes-l9gzf1`
- **The story and a supply run never overlap.** `expedition.gd::story_first()` is the one question: "" = a run may begin, else the words of the step that waits ("First: Talk to Marcus. Then you can go out."). Runs begin only where the story rests or stands at
  the doors: steps with `"trip": true` in `objectives.json`, or the story's own door prompt is ready. **A new indoor step holds the doors by itself; give `"trip": true` only to a step the player may put off.** Nobody follows for the story meanwhile.
- While out, the run is the objective (`trip_words`, through `hud.objective_override`): the story's words and marker wait. A run caught between the two (older save, story moved on) ends by itself as soon as the player is inside. A chapter's tick that starts
  something because the player is outside asks `expedition.active()` first.
- **The car stays where it is left** (over nights and loads). More than `CAR_NEAR` from the doors: the menu says "Fetch the Car (left N m from the store)": a run on foot with the marker on it (`map_dest` = `CAR_LEAD`); "C" on the map; said again on coming back.
  Chapter 11: Eddie pushes it to the house wherever it was. Test: `trip_story_test` (every step of Chapters 6 - 10), `shelter_exit_test`.

## Mist in the cabin (2026-12-25, build 40) - on branch `claude/confident-archimedes-l9gzf1`
- Godot's HEIGHT fog (`fog_height_density`) lays the same grey over everything below its line however near it is (21 % on the dashboard under the Veil). `game/world/fog_zones.gd::_cabin` turns it off while the eyes are inside the player's car and keeps the
  mist cards out; outside nothing changes past a few metres (the thicker of the two fogs is drawn). Anything looked at from close by under the Veil needs the same (`hand_task.gd` does it for itself). Instruments glow: `car_dash.gd::_glow`. Test: `car_dash_test`.

## The small map, the road out, petrol, deaths (2026-12-25, build 41) - on branch `claude/confident-archimedes-l9gzf1`
- **Small map** (`game/ui/minimap.gd`, `hud.minimap`): in the car always, on foot with the town map found and outdoors; turns with the player; way along the roads (AStarGrid2D over `nav._roads`) to where the HUD's diamond points. Never shows creatures. Setting
  "Minimap", key [N]. New roads come in by `nav._roads`.
- **Why nobody drives out:** every road out brings the car back in on the same corner (`game/world/road_loop.gd`; Eddie tells it at the doors: `cq_eddie_road`). What leads out is under the ground (Chapter 16). On foot too far out: `world_edge.gd`, death.
- **Petrol** (`car_quest.gd`): once the car runs there is an empty can by the pump whenever none is carried, and the car within `HOSE` of the pump is filled right up (`_fill_car`). Always loud (`moments.on_you`).
- **Home is worth the drive:** caches with `"home": true` (`expedition.json`; only once the car runs; `"daily": true` = there again every day). Map leads `part:home`, `part:pump`.
- **Deaths** (`game/world/takedown.gd`, used by `death_sequence.gd` and `world_edge.gd`): what has the player throws them on their back, bites three times, dark, then their own body is dragged off. Out in the open with nothing near: the Colossus, as before.
- **The player can always be killed:** no bite is capped any more except in a story scene (`scene_rule == false`); a save with no health loads with `LOAD_HEALTH`; `talk_watchdog` ends a talk that hangs. **Never cap damage to leave some health outside a scene.**
- Test: `going_out_test -- out | pump | die=hound | die=skitter | die=crab | die=none | die=street | mortal=5` (5 - 16).

## Supply trips worth the risk (2026-12-25, build 42, supplies step 2) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/trips.gd` (`VeilTrips`, `world.trips`), only while `expedition.active()`: **the bag** holds `BAG` 8 kg of food / water / medicine / boards (asked by `interactable.gd` at every pickup: whoever came along takes it, else a sheet: leave it or
  put something down; "PUT DOWN" in the inventory); **the trunk** of the car `TRUNK` 30 kg (`world_state["car_trunk"]`, into the stores by itself when the car is home, `home()`); **a request** once a day at the doors in Chapters 6 - 9 (`WANTS`, `KIT`:
  whoever is hurt comes first; hidden with `scavenge_house.add_find`, lead `part:request`); **a late run** (`begin_late`: danger from 600 s, darker in `fog_zones.gd::_dusk`, `LATE_FINDS`; whoever went is tired tonight).
- **Who comes:** Marcus is LENT the player's gun (`ask_gun`, `sidearm.st()["lent"]`; the player has none meanwhile, the rounds are the same ones) and doubles as strength in a struggle (`pull`); Eddie 10 kg; Ruth finds medicine in a house; Sarah hears 55 m.
- **Skitters over doorways:** `game/world/door_ambush.gd` (houses of supply trips): there before the player comes in; seen in time it drops and hunts, walked under it is on them. **How hard they bite:** `VeilTrips.bite()` (Scare intensity 0.6 / 1 / 1.4),
  supply-trip creatures only; use it for any new attacker out there.
- Without a screen requests and late runs are off (`VeilNights.on`). Test: `trips_test -- bag | request | late | gun | ruth | seen | caught | places`.

## The picture of the town, the woods (2026-12-25, build 43) - on branch `claude/confident-archimedes-l9gzf1`
- **Both maps lie on one picture of the real town from above** (`game/ui/map/greyhaven_aerial.webp`; its place: `VeilNavMap.AERIAL`). After houses, roads, trees or ground changed: `game/tests/render_aerial.gd` (needs a screen: its header) > `--import` (its
  `.import`: lossy, mipmaps on). `ch6_supplies_map_test` checks that it lies where the roads are. The small map says "[M] Full map" whenever [M] works; [M] works at the wheel too: the game stands still until the map is folded up (`nav_map.gd::at_the_wheel`).
- **The woods** are grown by `python3 game/tools/regrow_forest.py` (stands, groves, thickets, clearings, a wandering edge up to the back gardens) > `make_ground_map.py` > `--import` > the picture. Trees within `KEEP` of a road and in the west stay as they
  were: the story was made round them. A tree is solid within 52 m of anything built. `fill_forest.py` / `densify_trees.py` are history.

## Whoever comes along is prey too (2026-12-25, build 44) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/peril.gd` (`VeilPeril`, `world.peril`): on a supply trip a creature chooses between the player and the companion (`choose`; `hound_ai.gd::prey`, null = the player). They hide when the player hides, bend down when the player does (`crouch`), are caught,
  dragged off and bleed (`HOLD`, `BLEED`): pull it off (click struggle) or shoot it. Too late: Ruth or Sarah is dead for good (`VeilWho.lose_rs`, the other goes after her); Eddie or Marcus = the end, back to the last save (the story needs them). Shutting
  the doors on whoever is still held loses them. **Any new attacker of a supply trip asks `peril.choose`; never `ai.prey` = somebody in a scene.** Test: `peril_test -- hunted | shot | drag | hide | crouch | ruth | eddie | left`.

## Birds, tentacles and the night go for them too (2026-12-25, build 45) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/taker.gd` (`VeilTaker`): what takes a companion without being a hunter with a mind; `Bird` (hangs them by the shoulders, labours off low, then it has the height) and `Tentacle` (by the ankles to its hole). It is the child "AI" of what holds
  them (so a shot finds it) and goes through `peril.seize(taker)` like any hunter: same bar, clicks, rescue, loss. **A new thing that takes people: another class there**, asked with `peril.exposed()`. Supply trips only; the story's own dives stay on the player.
- `bird_snatch.gd`: half the dives of a supply trip are for the companion (`THEM`); crouching saves both. The trip's tentacle is now a `VeilStreetTentacle` (`expedition.gd::_tentacle_rise`) and strikes whoever is nearer.
- **Nights** (`nights.gd::_it_has_them`): when the back door gives and a companion keeps watch, it is on them 6 times in 10: pull it off (hurt), else it drags them out, one more chance (badly hurt), else dead (Ruth / Sarah for good: `peril.lost_at_night`;
  Eddie / Marcus: back to the last save). David cannot keep watch.
- Tests: `peril_test -- bird | birdduck | birdshot | birdlost | tent | tentshot | tentlost | tentyou`, `nights_test -- them | them2 | them3 | them4`.

## The way through the woods (2026-12-25, build 44) - on branch `claude/confident-archimedes-l9gzf1`
- `game/world/forest_trail.gd` (`VeilForestTrail`, `world.forest`): 595 m on foot from the dead end south of Main Street to behind the player's house; optional, supply trips only (the way itself is always there). Header = what stands there and what happens.
  Where it runs: `python3 game/tools/make_trail.py` > `regrow_forest.py` > `make_ground_map.py` > `--import` > the aerial picture. Models: `game/tools/blender/make_places_c.py` (`make_places.py woods`).
- **The quiet:** birds stop (`woods_LOOP.wav`, made by `game/tools/make_woods_audio.py`), stand still (< `STILL`) or it comes. By metres walked, so no 90 m are empty (`GAP`). **Up in the trees:** `door_ambush.gd` with `trees = true`. The cabin is a house to `hunt.gd` (class `Cabin`).
- The lookout: stairs and rails are colliders made in `_lookout` (`stair(s)` = a place on them); from the platform the four nearest things left are marked (`leads`). Third sheet of the map: `VIEWS["woods"]`.
- The farmer's trace of Chapter 14: `chapter13.gd::FARMER`. Test: `trail_test -- walk | cabin | shell | tower | climber | still | run | tree | maps`.

## Music, shop shelves, signs, paving, the skip (2026-12-26, build 46) - on branch `claude/confident-archimedes-l9gzf1`
- **Music** (`game/audio/score/*.ogg`, 16 pieces) is written and rendered by `python3 game/tools/make_music.py [name ...]` (needs `fluidsynth` + MuseScore General; `.import`: `loop=true` for all but colossus, grab_sting, escape, danger_ends). `Sfx.MUSIC_GAMEPLAY` is
  no file but "the music of this place" (`sfx.gd::_place_track`: town before the Veil, shelter indoors, veil outdoors; changes after `PLACE_WAIT` s). The old tracks in `library/music_*` and `game/audio/music` are not played any more.
- **Supermarket before the Veil:** everything on a shelf is picked up and turned (`inspect_case.gd`), and may be kept only when it is on the list; otherwise `store_merch.gd::why_not` says why (`shop_look_<why>_1..3`: meal, house, cook, cold, have_snack / candy / drink).
  Tests: `store_merch.gd::hands = false` = straight into the bag. Prices: `labels.json` "price" (made with the shelf labels); the basket and the tills: `game/world/shop_signs.gd` (`Tills`).
- **Signs** over the shops: `make_street_art.py` > `make_street_shops.py`, hung (and the old ones cut out) by `shop_signs.gd::SPEC`.
- **Paving:** `game/world/paving.gd::RECTS` (slabs from the sidewalk to the shops; black in `ground_open.png`). Corners of the crossings: `models_roads.py::corner_quadrant`. Road paint: `game/tools/make_road_paint.py`. Traffic lights: `street_life.gd` (all three lenses light up).
- **The 2-hour skip** (the game closed there on the owner's PC; never reproduced here): `town_destruction.gd` swaps only the houses within `REACH` of the player, one at a time, read on a thread from the stock-room talk on; the others as the player comes near.
  `everything = true` (tests) = all. Prints are flushed to `%APPDATA%\Godot\app_userdata\THE VEIL\logs\godot.log`: **ask for that file if it closes again** (last line `[Skip] ...`).
- **Heads:** `python3 game/tools/stiff_heads.py [--fix]`: the whole head, jaw and all, goes with the head bone. Run it on every new character GLB (after `close_heads.py`), then `--import`.
- Deer: `VeilAnimal.hoof` (`game/tools/make_hoof_audio.py`), low and soft; they are heard in step with their gait. Car windows take no light (`car_dash.gd::_clear_glass`).
- Test: `town_front_test` (signs, paving, lights, tills, music, glass, steering wheel).

## Sounds of work, prints, narrow boxes, things in the hand (2026-12-26, build 47) - on branch `claude/confident-archimedes-l9gzf1`
- **Nothing high-pitched, ever (the owner's rule).** Everything done by hand (pushing, doors, boards, wrench, steps, glass, horn) is a recording: banks `wk_*`, made by `python3 game/tools/make_work_audio.py` (it measures how bright each one is); ids in
  `sfx.gd::ID_BANK` and `car_sounds.gd::BANK`. What is still made in code goes through two low-passes (`DARK`), and nothing is ever played faster than `HIGHEST`. (The old `_noise` was a whistle at 2,700 / 10,570 Hz.) Test: `work_sounds_test`.
- **The Colossus's footprints** (`colossus_stomps.gd`): its own three-toed foot pressed into the road (`make_colossus_print.py`), kept in `world_state["colossus_prints"]` and laid again on every load. No mounds.
- **What somebody asks for** (`trips.gd` WANTS): only things worth dying for, each with a lasting effect (`_good`, `gear(id)`): antibiotics, two-way radios (Sarah on the roof says what is coming: `_radio`), hammer and nails (`nights.gd::holds` + 1), a box of rounds,
  water tablets; a first aid kit for whoever is hurt. **Never a keepsake.** Models: `game/tools/blender/make_request_items.py` (they LIE, face up); held and turned (`look_over`), given at once when whoever asked came along (`found`). They lie in a nightstand, dresser, desk or
  medicine cabinet a person can stand before (`scavenge_house.gd::reach`), left a hand open (`interactable.gd::ajar`). A new wish: model, item `want_*`, talks `want_found_*` / `want_given_*`, its line in `_good`. Tests: `trips_test -- request`, `find_spots_test`.
- **The dog with the voice** (Chapter 7): `game/enemies/mimic_hound.gd` poses its skeleton frame by frame (`turn`, `say` / `please`, `charge`, `leap`, `on_top`), the shot is `chapter6.gd::_mimic_shot`; the player pushes it off with both hands (`shove` in `hands.glb`). Test: `mimic_test [-- lose]`.
- **The Skitter on the roof of HOUSE_03** (`game/encounters/roof_skitter.gd`, once, after the mist): crawls over the ridge, rears, screeches, leaps; the struggle is `moments.gd::on_you` with `then` = what it does once flung off (back, up, screech, away). The one scare that ends
  in a flight: the owner asked for it. Test: `roof_skitter_handoff_test [-- lose]`.
- **Nobody is ever left outside** (`game/world/roll_call.gd`, `world.roll`): after a run the doors stay open for whoever is a step behind; anybody of the shelter still outside is let in; before every night all are inside (`now`); no save keeps a place out there. Test: `roll_call_test`.
- `fear.ceiling_over()` gives INF under the open sky, and INF counts as true: ask `is_finite(...)`.
- **Something heavy in somebody's hand:** `NpcAnimator.carry(thing, grip)`: hangs from the hand itself, arm down (Joan's can). Never put a thing beside a body by its own sums. Test: `joan_test`.
- **Choice boxes** are at most `choice_panel.gd::WIDE` wide and wrap. **Walls of the shops:** `python3 game/tools/check_shop_gaps.py [--fix]` after any change to them (then `--import`).
- **Nobody knows what they were not told:** Marcus does not know where the player lives (`trail_told`). Read every new line for that.

## Food and water (2026-12-26, build 48) - on branch `claude/confident-archimedes-l9gzf1`
- **The owner: finding food and water was far too hard.** Every daily house has, every day, at least `PLENTY` (2) food and 2 water in its kitchen, one more in every other house (`scavenge_house.gd::_plan`); one cupboard of each stands a hand open. The food and water lying outside
  come back every day (`expedition.gd::_spawn_caches`). Measure: three houses feed the shelter for a night. Never go below it. Tests: `find_spots_test`, `house_loot_test`.

## Hiding places, ways out, boards, companions hide (2026-12-26, build 49) - on branch `claude/confident-archimedes-l9gzf1`
- **Hiding places** (`game/world/hide_spots.gd::KINDS`): wardrobe, bed, dining table (its cloth), bathtub, fitting room (its curtain), shop counter, dumpster, bush. A new kind = a line there (`say`, `low`, `shut` = out of sight, `npc`) + its eye in `eye()`. Those out in town are
  made by `VeilHideSpot.outdoors` and only work on a supply run.
- **Nobody is cornered in a house:** every window of a searched house is a way out (`hunt.gd::climb_out`; a shut one is broken: heard 16 m off).
- **Companions hide by themselves** (`peril.gd::_threat`, `_find_place`): something nearer than 13 m, or in sight nearer than 24: they warn, go to a place nearer to them than to it, and come back when it is gone. One place holds one person (`taken()`).
- **Boards:** a stack beside the door of every daily house every day (`scavenge_house.gd::_place_boards`), others by the pallets and dumpsters; on the map ("LOOSE BOARDS") while the back door needs any. Never go below it.
- The roof Skitter begins only in the passage behind HOUSE_03 (`roof_skitter.gd::near_porch`), and never sits on the player through the fence. **A scene that starts in an area: check that the area is not inside another house.**
- The owner likes the shot of the mimic dog (the view closing in on something crooked that is too calm) and wants more scenes like it.
- Tests: `hunt_test -- places | windows`, `peril_test -- self | selfin`, `find_spots_test`, `roof_skitter_handoff_test -- x=4`.

## Slow scares, the spider's death (2026-12-26, build 50) - on branch `claude/confident-archimedes-l9gzf1`
- **Slow scares** (`game/encounters/slow_scares.gd`, the owner's wish: more shots like the mimic dog's, the view closing in on something far too calm, then it attacks): `night` (Ch 9, from `chapter8.gd::_on_rest`, black at both ends), `window` (Ch 12, before
  `chapter11.gd::_attack`: the front door's pane is wiped with the mouse), `tunnel` (Ch 13), `mist_tick` (Ch 14: the street's roof Skitter waits for it), `wardrobe` (once, on a supply run). Flags `slow_*`, also in `chapter_select.gd::BEFORE` and `chapter_starts.json`.
  A new one: `_film` + `_close` (the shot), `_cut`, then `VeilMoments.on_you`.
- **A Skitter posed by hand:** `game/enemies/skitter_pose.gd` (each leg by itself: `legs`, `small`, `wide`; `nod`, `tilt`; `done()` = back to the clips).
- **The death** is a clip made from the skeleton by `game/tools/build_skitter_death.gd` (`skitter_death.res`), played by `VeilCreatureLook.skitter_anim(n, "death")`. On supply trips the second shot kills a Skitter (`hound_ai.gd::die`); the story's own still flee.
- Test: `slow_scares_test -- window | tunnel | night | mist [with=Ruth] | wardrobe | death [lose]`. The line watch reports the tunnel's Skitter as POP: it is moved in total darkness, on purpose.

## Review mode - the owner's sticky notes (2026-11-21) - READ THIS WHEN THE OWNER SAYS "I LEFT NOTES"
Full handoff (the loop, gotchas, what is done / open): `docs/HANDOFF_REVIEW_MODE.md`.
In the game (also in the exported exe) F2 turns REVIEW MODE on: aim the crosshair, click, pick BUG / 3D ASSET / OTHER, type a line, SAVE NOTE.
- Code: `game/review/review_mode.gd` (added to the world by `world.gd` as `ReviewMode`). Tests: `review_mode_test.gd`, `review_mode_ui_test.gd` (windowed).
- The notes: `%APPDATA%\Godot\app_userdata\THE VEIL\veil_notes.json` (screenshots: `...\review\note_NNN.png`). Each note has: id, status (open / fixed / wontfix), type, the text, chapter, current
  objective, the story flags, the camera and player position, the screenshot, and `target`: what the crosshair hit (node path, class, script, the instanced scene / .glb it comes from, the mesh and
  material names, hit position) plus `candidates` (the meshes that contain the point, smallest first = the most specific thing there). Saved notes show in the world as numbered markers in review mode.
- To work through them: `python game/tools/review_notes.py list` (open notes), `show N` (full note + screenshot path; open the PNG with Read), fix it, then
  `python game/tools/review_notes.py done N "what was changed" <commit>` (or `wontfix N "why"`). One note at a time, a commit per fix, and say which need the owner's visual test.
- To get to the place: the chapter number and flags are in the note; `Main Menu > Chapters` starts at a chapter, `game/tests/story_rooms_shots.gd` shows how to put a camera at a position.
