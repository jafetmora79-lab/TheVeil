# Artist asset specification - Stage I and Stage II sprite experiment

Status: **spec for approval. No sprite rendering is implemented yet.** The animation system, IK, tentacle physics,
evolution and UI stay as they are; only the *drawing* of each component gets a sprite path (procedural stays as fallback).

## 0. Global rules (apply to every file)

| Item | Requirement |
|---|---|
| Format | PNG, **indexed colour** (8-bit palette) using `palette_indexed_1px.png` (35 entries, index 0 = transparent). Exact colours only, no anti-aliasing, **alpha is 0 or 255 only**. |
| Why indexed | The engine recolours (CRIMSON / NECROTIC / ABYSS / ALBINO), pulses tissue and flashes by shifting palette indices. Off-palette colours cannot be recoloured. If the artist needs extra colours, tell us first (we extend the palette; we do not guess). |
| Ramps | flesh idx 1-7, bone 8-14, iris 15-19, glow 20-24, maw 25-29, flesh-dark 30-34. Within a ramp, darker = lower index. Index 1 (#0e0408) is the **outline colour**. |
| Pixel density | **1 art pixel = 1 buffer pixel at 1x.** The game buffer is 320x200. Never rescale artwork to hit these sizes; paint at final size. No mixels: one pixel grid, no rotated/scaled pixels inside a sprite. |
| Outline | 1 px dark outline (idx 1) on the outer silhouette of every part. Interior overlaps between parts are hidden by layering, so do not paint outlines where another part will cover. |
| Light | From the **upper left**, ~45 deg, slightly toward the viewer. Same on every part (the engine does not relight). Dither is allowed (Bayer-style, as in the current prototype); keep it ordered, not noisy. |
| View | Front 3/4, camera about 30 deg above the ground. Same view for all parts. |
| Padding | 2 px of transparent border on every side of every canvas. Even canvas dimensions. |
| Side | Paint paired parts (legs, nubs, antennae) for the creature's **RIGHT side (viewer's right)**. The engine mirrors them for the left. Asymmetry comes from supplying a second variant `_b` (see 3), not from mirroring. |
| Limb direction | Limbs and tentacles are painted **straight, pointing right (+X)**, root on the left edge, vertically symmetric about the centre row (light still from upper left). The engine rotates/bends them. |
| Deliverable layout | One PNG per component + one JSON manifest per PNG (pivot, anchors). File names exactly as in section 3. |
| Silhouette | Irregular, organic, asymmetric. No perfect circles/ellipses or ruler-straight edges. Bone: ridged, chipped, sharp. Flesh: mottled, wet speculars (idx 7 as 1-2 px highlights), dark pores. |

Rotation/scale note: the engine rotates sprites with nearest-neighbour using a RotSprite-style pass (upscale x3, rotate, nearest-downsample) so
edges stay crisp; limb sprites will be rotated through large angles, so keep their internal detail **bold (>= 2 px features)**.
Growth during evolution scales along the limb axis only; parts are painted at final size.

## 1. Coordinate convention (manifests)

Pixel coordinates are measured from the **top-left pixel (0,0) of the PNG, x right, y down**. A coordinate names a pixel; rotation happens about that pixel's centre.

```json
{
  "name": "leg2_lower_bone_a",
  "pivot": [6, 7],
  "anchors": { "tip": [44, 7] },
  "overlap_px": 3,
  "variant_of": "leg2_lower_bone"
}
```
`pivot` = the point that sits on the parent's attachment point and rotates. `anchors` = named points the engine reads (children attach there, or it measures length from pivot to the distal anchor). `overlap_px` = how many px at the root the part is designed to overlap its parent so the joint is hidden.

## 2. Sizes (derived from the current rig: 1 rig unit = 1.6 px)

### Stage I - SPECIMEN
| File | Canvas (w x h) | Content | Pivot | Anchors |
|---|---|---|---|---|
| `core_s1.png` | 56 x 52 | Body, 48 x 44 visible. Irregular blob with 1-2 low lumps, mottled flesh. **No eye, limbs, nubs painted in.** A recessed socket area at centre is painted (dark flesh-dark ring, no eyeball). | centre (28,26) | `eye` (28,26); `leg0_R` (47,19); `leg1_R` (50,25); `crown_R` (33,5); `flank_R` (51,22) - **guide values; the artist's manifest is authoritative**; left side mirrored automatically |
| `core_s1_b.png` | 56 x 52 | Alternate (different lump layout), same anchors. Optional but wanted for asymmetry. | same | same |
| `eye_socket_s1.png` | 28 x 28 | Dark flesh-dark ring, puffy lip (24 x 24 visible). | (14,14) | - |
| `eye_ball_s1.png` | 22 x 22 | Pale eyeball, 18 x 18 visible, bone ramp, bloodshot veins in flesh ramp (sparse). | (11,11) | - |
| `eye_iris_s1.png` | 14 x 14 | Red iris ring, 10 x 10 visible (iris ramp). | (7,7) | - |
| `eye_pupil_s1.png` | 8 x 8 | Black pupil (maw idx 1), 6 x 6. | (4,4) | - |
| `eye_glint.png` | 4 x 4 | 2 x 2 specular (bone idx 14) + 1 px secondary. | (2,2) | - |
| `eyelid_upper_s1.png` | 24 x 14 | Upper lid, flesh, convex, lower edge outlined, covers the top half of the 18 px ball when closed. | (12,13) lower-edge centre | - |
| `eyelid_lower_s1.png` | 24 x 10 | Lower lid, thinner. | (12,2) | - |
| `leg_stub_upper_s1.png` | 18 x 10 | Flesh stub, 11 x 6, blunt. | (5,5) | `knee` (15,5) |
| `leg_stub_lower_s1.png` | 20 x 10 | Flesh stub tapering 6 -> 3 px, 13 long. | (5,5) | `tip` (19,5) |
| `hip_mound_s1.png` | 14 x 12 | Tissue bulge that overlaps core and the root of the stub (hides the joint). | (7,6) | - |
| `nub_s1_a.png`, `nub_s1_b.png` | 22 x 12 | Short tentacle nub, 18 long, base diameter 10 -> tip 2, painted straight. | (3,6) | `tip` (20,6) |

### Stage II - ADAPTATION
| File | Canvas | Content | Pivot | Anchors |
|---|---|---|---|---|
| `core_s2.png` (+ `_b`) | 68 x 62 | Body 60 x 54 visible, more mass and 3-4 lumps, same species as s1 (same socket style). No limbs/eye painted. | (34,31) | `eye` (34,31); `leg0_R` (58,23); `leg1_R` (62,29); `leg2_R` (62,34); `crown_R` (41,5) |
| `eye_*_s2.png` | same files as s1, **eye is 20 x 20 ball, 26 socket** (re-paint at this size; do not scale s1) | | | |
| `hip_mound_s2.png` | 22 x 20 | Muscular mound, overlaps core edge and leg root. | (11,10) | - |
| `leg_upper_flesh_s2.png` (+`_b`) | 38 x 16 | 30 long, 11 -> 9 px thick, tendon/muscle texture, painted straight. | (6,8) | `knee` (33,8) |
| `knee_cap_s2.png` | 16 x 16 | Flesh-to-bone joint cap, 12 x 12, small bone nub. Overlaps both segments. | (8,8) | - |
| `leg_lower_bone_s2.png` (+`_b`) | 48 x 16 | **Bone claw**: 40 long, 9 px thick at the knee tapering to a 1 px sharp point, ridged joint rings, chipped edge. | (6,8) | `tip` (45,8) |
| `antenna_s2_a.png`, `_b` | 31 x 12 | Thin feeler, 27 long, base diameter 9 -> tip 2, painted straight. | (3,6) | `tip` (29,6) |

Leg slot count in stage II = 3 per side (slots 0-2). Slot 3 begins in Stage IV (not in this experiment).

## 3. Naming, variants, replaceability

- Pattern: `<part>_<stage>[_<variant>].png`, lower snake case, stage `s1`/`s2`. Variants `_a`, `_b`, `_c` are *interchangeable* (same canvas, pivot and anchors +/- 1 px): the engine assigns them per limb for asymmetry.
- **Replaceable parts**: eyes (ball/iris/pupil/lids), claws (`leg_lower_*`), armour (later), nubs/antennae. A replacement must keep the same canvas, pivot and tip-anchor distance; the engine reads the manifest, so a longer claw may be supplied with a different `tip`, and leg reach is then recomputed from it.
- Later stages will add `plate_*`, `claw_*`, `mouth_*`, `tentacle_*`; same rules.

## 4. Tentacles (flexible, textured)

One **straight horizontal strip** per tentacle (the nub/antenna rows above; larger ones in later stages: up to 120 x 16). The engine slices it into 1-px columns and lays them along the physics spine (perpendicular offset, nearest neighbour), so the texture bends with the body. Requirements: root on the left, tip on the right, tapered, vertically symmetric, texture/ring detail **perpendicular to the length** (rings, suckers as 2-3 px features), no outline along the *long* edges except the 1-px silhouette edge, and the first 3 px of the root column must be a wider rounded cap (they sit under the hip/crown overlap).

## 5. Layering (back to front) and occlusion

Painted parts must assume this order (engine z):

1. back legs/nubs (slots with negative depth) ->
2. back tentacles/antennae (`crown`) ->
3. `core_*` ->
4. core lumps/details if supplied as `core_overlay_*` (optional) ->
5. `eye_socket` -> `eye_ball` -> `eye_iris` -> `eye_pupil` -> `eye_glint` -> `eyelid_upper/lower` ->
6. front legs: `leg_upper` -> `leg_lower` -> `knee_cap` -> **`hip_mound` on top of the leg root** (so the hip mound hides the joint) ->
7. front nubs.

Because the hip mound and knee cap sit on top of the joints, upper/lower leg sprites must **extend 3 px under** them (`overlap_px`). Do not paint the joint cap onto the leg.

## 6. Animation-relevant authoring notes

- Squash/stretch and breathing scale the core by whole pixel rows/columns (nearest-neighbour); avoid 1-px horizontal lines running across the whole core (they will duplicate). Prefer mottling.
- Eyes: the pupil and iris move independently inside the ball (up to +/-3 px); keep the ball's rim free of detail the iris would cover wrongly.
- Blink: lids slide over the ball; no painted shadow of the lids on the ball.
- Tissue pulse: the engine shifts flesh pixels up one palette index on heartbeat; avoid using idx 7 for large areas (it is the highlight).

## 7. Delivery checklist (per file)
- [ ] indexed PNG, palette matches `palette_indexed_1px.png`, alpha only 0/255
- [ ] canvas size exactly as listed, 2 px transparent padding
- [ ] 1 px outline idx 1 on outer silhouette
- [ ] light from upper left
- [ ] limbs pointing right, root left, vertically centred
- [ ] manifest JSON with `pivot` and anchors
- [ ] variants `_a/_b` where listed

## 8. What I will build once you approve (engineering, no art)

1. `src/sprites.js`: atlas/manifest loader, palette-index recolour, RotSprite rotation, 1-px column-slice bending along the tentacle spine, whole-pixel squash.
2. Per-component drawing branches (`core`, `eye`, `leg`, `tent`) that use sprites when present and fall back to the procedural renderer, plus a RENDERER toggle (PROCEDURAL / SPRITES) and a per-component fallback if a file is missing.
3. Integer-ratio camera in sprite mode (1x gameplay, 2x close-up) so sprite pixels are never fractionally scaled.
4. A placeholder pack (grey-boxed parts with correct sizes/pivots, generated by script) so the pipeline can be verified before the real art arrives. These placeholders will be clearly marked and not shaped like the monster.

---
## REVISION 2 (supersedes the conflicting parts above) - see `SPRITE_PIPELINE.md` for the exact filenames and manifests
- **No outline requirement.** Section 0 "1 px dark outline" and the delivery-checklist outline item are void. Use soft shadow/irregular edges as in the reference.
- **Palette is configurable** (`palette.json`, any number of shades per ramp). The 35-entry palette in this folder is only the default; PNGs are plain RGBA, matched by exact colour (indexed PNG not required).
- **Two packs:** native (1x) and 2x artwork; same names, all numbers doubled, 4 px padding for the 2x pack.
- **All pivots, anchors, sizes, overlaps live in the JSON manifest**, nothing is hard-coded.
- **Joints are hidden by overlap only** (hip mound, knee cap, tentacle root cap); no visible round mechanical joints.
- **Asymmetry** via `_a/_b` variants and optional `left` files; no animation changes needed.
