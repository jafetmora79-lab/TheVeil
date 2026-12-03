# Sprite pipeline - Stage I / II placeholder integration (engineering done, artwork pending)

Everything below is implemented and validated with **placeholder** sprites (ugly on purpose). The artist replaces PNGs and edits JSON; no code change.

## What was added (animation / IK / physics / evolve / UI logic untouched)
| File | Role |
|---|---|
| `src/sprites.js` | Pack loader, palette-index storage, recolour/pulse lookup, rotate/scale/flip with nearest-neighbour + 5-tap majority vote, column-sliced bending along a spine |
| `src/creature_sprites.js` | Sprite drawing branches for core, eyes (socket/ball/iris/pupil/glint/lids), legs (upper/lower/knee cap/hip mound), nubs/antennae. Returns `false` => that component falls back to the procedural drawing |
| `assets/sprites/<pack>/` | `pack.json` (manifest), `palette.json`, PNGs. Packs: `native` (1x) and `x2` (2x artwork) |
| `assets/sprites/_templates/` | `pack.template.json`, `palette.template.json`, `FILENAMES.txt` |
| `tools/validate_pack.py`, `build_sprite_pack.py`, `make_placeholders.py`, `sprite_test.js` | Artist-side validator, embed builder (for `file://`), placeholder generator, automated validation (24 checks) |

UI: RENDERER (PROCEDURAL / SPRITES), PACK (NATIVE 1X / ART 2X), COMPARE (reference | procedural | sprites, same live animation state), keys R / X / C. Status line shows sprites drawn / fallbacks / which parts fell back.

## How the requested adjustments were handled
1. **No heavy outline.** The engine never draws or requires outlines on sprites. The validator no longer checks for one. Art may use soft shadow, irregular edges and dither as it likes.
2. **Configurable palette.** `palette.json` = named ramps with *any number of shades*. Pixels are matched to palette entries by exact colour. Themes recolour by relative position inside a ramp (interpolated), so extra shades survive recolouring; CRIMSON shows the art exactly as painted. Ramps named `flesh, bone, iris, glow, maw, fleshDark` are recoloured, other ramp names are kept as painted. Pixels not in the palette still draw (just not recoloured; validator warns). Tested with 2 extra shades (36 entries).
3. **Native + 2x packs.** `res` in `pack.json`. Selecting a pack also sets the game buffer (320x200 or 640x400, same on-screen size) so the 2x art is drawn 1:1 and the native art 2x-integer: same animation code, same screen size, higher fidelity to compare. Sprite mode uses an *integer* art scale only (view 1x / 2x / 3x by stage size and zoom slider).
4. **Everything in JSON.** Per part: `file, size, pivot, visible, anchors, overlap_px, variants, left`. `anchors` on the core (`eye, leg0_R.., crown_R, flank_R`) replace the rig attachment fractions at runtime (tested: editing an anchor moves the hip); `overlap_px` pushes a segment back under its joint (tested); `visible` sets the stretch to the rig size.
5. **Joints concealed by overlap.** Draw order per leg is upper, lower, knee cap, hip mound (mound last, over the root); eyelids over the eye; tentacle strips start with a rounded root cap that sits under the crown/flank overlap. There are no procedural joint circles in sprite mode.
6. **Asymmetry without extra logic.** Parts list interchangeable `variants` (`_a`, `_b`); each limb/instance picks one deterministically (left/right, slot), the core variant follows the MIRROR toggle, and an optional `left` file replaces the mirrored one on the left side (mirroring flips the light direction; a painted left variant fixes that where it matters).
7. **Procedural fallback / comparison.** Per component (missing file, missing stage set) and per stage (III-VI have no sprites yet: whole creature procedural). RENDERER toggle and COMPARE keep the original available.
8. **Side-by-side.** COMPARE = reference crop | procedural | sprites; works with both packs.

## Validation (placeholders), `node tools/sprite_test.js` -> 24/24
Idle never static; walk (moved, legs step, feet planted); attack (3 phases, dummy hit); jump (crouch/air/land); evolve I->II (no fallback); integer scale in every view/zoom/pack; variants incl. left-specific; mirror; layering order; missing-part fallback; stage III procedural fallback; manifest anchor + overlap edits; palette with extra shades + recolour; 2x pack 640x400 at ~9 ms/frame; compare panels (native + 2x); no JS errors. Evidence images: `assets/screenshots/sprite_validation/`.
The test also found and fixed an original-prototype bug: jump landings crashed on stages whose tentacles are hidden (stage I/II).

## Known limits (honest)
- Rotation uses nearest + a 5-tap majority vote ("rotsprite-lite"), not true RotSprite; large limb rotations will show some pixel distortion with fine detail (keep features >= 2 px).
- Mirrored limbs reverse the light direction unless a `left` variant is supplied.
- During evolve I -> II the sprite *sets* swap at the half-way point (sizes still tween); a dedicated transition sprite is possible later.
- Anchors from the manifest apply when not evolving (rig values are used during the tween).
- Over `file://` the embedded copy is used: run `python3 -I tools/build_sprite_pack.py` after editing a pack. Over http(s) (e.g. GitHub Pages) the PNG/JSON files load directly: edit, refresh.
- The x2 pack requires the 2x buffer (selecting it does that automatically).

## Artist workflow
1. `cp -r assets/sprites/_templates assets/sprites/mypack`, add PNGs + edit `pack.json` (`name`, `res`, `placeholder:false`) and `palette.json`.
2. `python3 -I tools/validate_pack.py assets/sprites/mypack`  (sizes, pivots, anchors, binary alpha, palette, padding).
3. `python3 -I tools/build_sprite_pack.py` (embeds for file://). To make it selectable, replace the files of `native` / `x2` (or ask us to add a third button).

## EXACT filenames (native pack; the x2 pack uses the same names with all pixel numbers doubled)
All PNG: RGBA, alpha 0/255, 2 px (x2: 4 px) transparent padding, **limbs painted straight pointing right, root at the left, paired parts painted for the creature's right side**, light from the upper left, no outline required.

| File | Canvas native | Canvas x2 | pivot (px) | visible (px) | anchors (px) |
|---|---|---|---|---|---|
| `core_s1.png` | 56x52 | 112x104 | [28, 26] | [48, 44] | eye=[28, 26], leg0_R=[47, 19], leg1_R=[50, 25], crown_R=[33, 5], flank_R=[51, 22] |
| `core_s1_b.png` | 56x52 | 112x104 | [28, 26] | [48, 44] | eye=[28, 26], leg0_R=[47, 19], leg1_R=[50, 25], crown_R=[33, 5], flank_R=[51, 22] |
| `eye_socket_s1.png` | 28x28 | 56x56 | [14, 14] | [24, 24] | - |
| `eye_ball_s1.png` | 22x22 | 44x44 | [11, 11] | [18, 18] | - |
| `eye_iris_s1.png` | 14x14 | 28x28 | [7, 7] | [10, 10] | - |
| `eye_pupil_s1.png` | 8x8 | 16x16 | [4, 4] | [6, 6] | - |
| `eyelid_upper_s1.png` | 24x14 | 48x28 | [12, 13] | [22, 12] | - |
| `eyelid_lower_s1.png` | 24x10 | 48x20 | [12, 2] | [22, 8] | - |
| `leg_stub_upper_s1.png` | 18x10 | 36x20 | [5, 5] | [11, 6] | knee=[15, 5] |
| `leg_stub_lower_s1.png` | 20x10 | 40x20 | [5, 5] | [13, 6] | tip=[19, 5] |
| `hip_mound_s1.png` | 14x12 | 28x24 | [7, 6] | [12, 10] | - |
| `nub_s1_a.png` | 22x12 | 44x24 | [3, 6] | [18, 10] | tip=[20, 6] |
| `nub_s1_b.png` | 22x12 | 44x24 | [3, 6] | [18, 10] | tip=[20, 6] |
| `eye_glint.png` | 4x4 | 8x8 | [2, 2] | [3, 3] | - |
| `core_s2.png` | 68x62 | 136x124 | [34, 31] | [60, 54] | eye=[34, 31], leg0_R=[58, 23], leg1_R=[62, 29], leg2_R=[62, 33], crown_R=[41, 5] |
| `core_s2_b.png` | 68x62 | 136x124 | [34, 31] | [60, 54] | eye=[34, 31], leg0_R=[58, 23], leg1_R=[62, 29], leg2_R=[62, 33], crown_R=[41, 5] |
| `eye_socket_s2.png` | 30x30 | 60x60 | [15, 15] | [26, 26] | - |
| `eye_ball_s2.png` | 24x24 | 48x48 | [12, 12] | [20, 20] | - |
| `eye_iris_s2.png` | 16x16 | 32x32 | [8, 8] | [12, 12] | - |
| `eye_pupil_s2.png` | 8x8 | 16x16 | [4, 4] | [6, 6] | - |
| `eyelid_upper_s2.png` | 26x14 | 52x28 | [13, 13] | [24, 12] | - |
| `eyelid_lower_s2.png` | 26x10 | 52x20 | [13, 2] | [24, 8] | - |
| `hip_mound_s2.png` | 22x20 | 44x40 | [11, 10] | [18, 16] | - |
| `leg_upper_flesh_s2.png` | 38x16 | 76x32 | [6, 8] | [30, 10] | knee=[33, 8] |
| `leg_upper_flesh_s2_b.png` | 38x16 | 76x32 | [6, 8] | [30, 10] | knee=[33, 8] |
| `knee_cap_s2.png` | 16x16 | 32x32 | [8, 8] | [12, 12] | - |
| `leg_lower_bone_s2.png` | 48x16 | 96x32 | [6, 8] | [40, 9] | tip=[45, 8] |
| `leg_lower_bone_s2_b.png` | 48x16 | 96x32 | [6, 8] | [40, 9] | tip=[45, 8] |
| `leg_lower_bone_s2_L.png` | 48x16 | 96x32 | [6, 8] | [40, 9] | tip=[45, 8] |
| `antenna_s2_a.png` | 31x12 | 62x24 | [3, 6] | [27, 9] | tip=[29, 6] |
| `antenna_s2_b.png` | 31x12 | 62x24 | [3, 6] | [27, 9] | tip=[29, 6] |

Notes: `_a/_b` are interchangeable variants (same canvas/pivot/anchors +-1 px). `leg_lower_bone_s2_L` is the optional left-side version of the claw. `eye_glint.png` is shared by both stages. The anchor values listed are the rig's current defaults: the artist's manifest is authoritative.

## Manifest templates
`assets/sprites/_templates/pack.template.json` (all parts, filled with the numbers above) and `palette.template.json`. Schema of one part:
```json
"leg_lower_bone_s2": {
  "file": "leg_lower_bone_s2.png",
  "size": [48, 16],          // canvas, must equal the PNG
  "pivot": [6, 8],           // joint pixel (rotation centre). x2 pack: [12, 16]
  "visible": [40, 9],        // painted extent: used to stretch to the rig size
  "anchors": { "tip": [45, 8] },   // knee / tip: length along +x is measured pivot -> anchor
  "overlap_px": 0,           // push the segment back under its joint by this many art px
  "variants": ["leg_lower_bone_s2_b"],   // interchangeable alternates
  "left": "leg_lower_bone_s2_L"          // optional left-side replacement
}
```
