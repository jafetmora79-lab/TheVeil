# Specimen Lab - biological horror 2D pixel prototype

Open `index.html` in any browser (no server, no dependencies, works from `file://`).
Runtime size: ~1.5 MB (code + font + embedded reference crops); the folder is larger only because of screenshots.

**Controls:** WASD/arrows move, SPACE jump, F attack, E evolve, 1-6 pick stage, V close-up/gameplay view, P attachment points.
Buttons IDLE / WALK / ATTACK / JUMP run each animation on a loop (WALK patrols an ellipse; ATTACK keeps hitting the training dummy; JUMP keeps hopping). EVOLVE = 1.7 s biological transition.
Right panel: speed, zoom, REFERENCE overlay (the extracted reference crop of the current stage), MODULAR LAB (graft any component set from any stage, core size, mirror, recolor).

## Layout
```
index.html  css/style.css  fonts/ (Pixel Operator, CC0)
src/raster.js    software pixel rasteriser (shaded blobs, tapered capsules, bevelled polygons, dithering, 1-px outlines)
src/rig.js       ONE rig for the species: every component has a 6-value table (stage I..VI), palettes/themes
src/creature.js  animation state machines, IK legs, verlet tentacles, evolve tween, all component drawing
src/world.js     pixel ground, training dummy, particles
src/main.js      UI, camera, loop, window.Lab test API
src/assets_data.js  GENERATED: tissue tile + reference crops embedded as data URIs
tools/extract_reference.py  crops / palette / tissue tile from the reference
tools/capture.js, sheet.js, smoke.js  Playwright screenshot + component export tools
assets/reference/reference_untouched.png   the original, never modified
assets/reference_crops/  per-stage crops of the reference     assets/extracted/  palette.png/json, tissue_tile.png
assets/components/       exported component sprites (x4)      assets/screenshots/  all screenshots and animation sheets
```

## Technique (short)
- **Rendering.** A 320x200 framebuffer written pixel by pixel by my own rasteriser (no canvas paths, so no anti-aliasing), shown at integer scale with nearest filtering. Shading picks from 7-colour palette ramps with a narrow Bayer-dithered transition and 1-px dark outlines. The core's surface detail is a height-field **extracted from the reference image** (mirror-tiled), and the ramps follow the colours k-means'd out of it. Nothing is a filtered/pixelated illustration; zoom changes the geometry, never the pixel size.
- **One species.** Each component (core+lumps, eyes, 8 leg slots, 14 tentacles, 9 armour plates, mouth) has per-stage size/position tables. Stage = column. Evolve tweens columns; parts that are 0 in the old column grow from nothing with an overshoot, eyes open late, particles spray. Grafting = reading a component's column from another stage.
- **Legs.** Real feet planted in world space, 2-bone IK with a high-knee bias, alternating two-group gait (a leg may only step while the other group is grounded), foot arcs, footfall impulses into a body spring, dust and screen shake for heavy stages. Light stages: short quick steps, wobble; heavy: slow, big bob.
- **Tentacles.** Verlet chains pulled towards a desired pose (idle wave / coil / strike), so they trail the body, whip with overshoot and settle after landings. Ripple travels along the radius.
- **Idle.** Irregular breathing (summed incommensurate sines + occasional deep breath), heartbeat tissue pulse, independent blink timers and saccades per eye, random leg twitches and tentacle kicks.
- **Attack** = anticipation (recoil, squash, tentacles coil away, jaws open) -> strike (lunge, tentacles/legs snap to the target, jaw snaps shut) -> recovery. Stage II jabs with front legs, III+ sweep claws, VI bites. **Jump** = crouch, launch stretch, tuck/extend limbs, separate dithered shadow, landing squash with spring, limbs and tentacles overshoot. Higher gravity-constant hop, lower/shorter for big stages.

## Candid assessment
**What works:** the pipeline is real and fast. Six stages share one rig, all four animations plus evolve run at 60 FPS with room to spare (software rasteriser, ~64k ground pixels + ~200 primitives per frame). Walk/attack/jump read clearly even at gameplay scale, and grafting/recolouring components genuinely works because everything is parametric. Adding a creature variant is a data change, not new art.

**What does not match the reference (be aware before committing to 7 days):**
- It is *not* the reference's quality. The reference is hand-painted-looking with ~1000 px detail per creature; mine is procedural shapes with outlines. It is clearly pixel art and clearly the same species, but more "clean/graphic" than "wet, grotesque". Flesh lumps, glistening, fine spines, skin folds, the open gaping Stage VI mouth with surrounding spines are weaker than the source.
- Legs are a bit stiff (flat rods, ball joints); tentacle ribs look uniform; the Stage VI mouth is small and partly hidden by leg/tentacle overlap; the dorsal armour looks like a ridged cap.
- The body is a front-facing sphere; it crab-walks in any direction instead of turning. Real directional facing would need extra work (or sprite sheets).
- Modular lab: **works but looks worse than the original artwork** when mixing stages (proportions of foreign parts do not fit; seams are only hidden by outlines/overlap). Fine for variants/mutations, not for matching the six hero designs.
- Not tuned: gameplay-scale detail below ~0.5 scale collapses (thin tentacles/claws become 1-px lines).

**Viability for a 7-day game:** YES for a lightweight game if you accept this procedural look (or a polished version of it: ~1-2 extra days of art-direction polish on shapes, richer tissue textures, bigger mouth, bone detail). NO if the bar is "indistinguishable from the reference image". A hybrid is the realistic best: keep this rig/animation system, and hand-paint (or generate and clean) a few high-detail overlay sprites for the hero parts (Stage VI maw, armour crest, eyes) drawn on top of the procedural limbs.
