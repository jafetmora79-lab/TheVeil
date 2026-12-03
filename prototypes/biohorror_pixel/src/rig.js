/* rig.js - ONE shared rig for the whole species. Every component carries a 6-value table (stage I..VI).
 * 0 = the component does not exist yet. Evolving = tweening between two columns (emerging parts grow from 0),
 * so all six stages are guaranteed to be the same animal, and any component can be "grafted" onto another stage. */
(function () {
  const mk = PX.mk;
  const THEMES = {
    CRIMSON: {
      flesh: mk(['#0e0408', '#240a0e', '#3e1014', '#5a181a', '#78261f', '#9a3c2c', '#c46a48']),
      fleshDark: mk(['#0a0306', '#1a070b', '#2c0b10', '#431419', '#5a1c1f']),
      bone: mk(['#150e0c', '#2e211b', '#50402f', '#76634a', '#9d8a68', '#c2b088', '#e6d8b0']),
      iris: mk(['#1c0306', '#4a0c10', '#7c1a18', '#a8382a', '#c8603a']),
      glow: mk(['#5a1408', '#b4440c', '#f08a20', '#ffc050', '#fff0a0']),
      maw: mk(['#040102', '#12030a', '#26060e', '#46101a', '#6e1c24']),
      halo: 0xff1068d8 },
    NECROTIC: {
      flesh: mk(['#07120c', '#0f2a1a', '#1b4a2c', '#2c6a3c', '#488c4c', '#74b064', '#a8d488']),
      fleshDark: mk(['#030a06', '#08170d', '#0f2a18', '#184024', '#235a30']),
      bone: mk(['#10130f', '#262b24', '#444c40', '#6a7462', '#939e88', '#bcc7aa', '#e0ead0']),
      iris: mk(['#031a10', '#0a3a22', '#146438', '#26924e', '#4cc070']),
      glow: mk(['#10401a', '#2a8a20', '#7ad030', '#c8f060', '#f4ffb0']),
      maw: mk(['#010402', '#041208', '#08241a', '#0f3a24', '#185a34']),
      halo: 0xff30c868 },
    ABYSS: {
      flesh: mk(['#050812', '#0b1230', '#142252', '#223a7c', '#3558a8', '#5a82d0', '#92b4ec']),
      fleshDark: mk(['#03040a', '#070b1c', '#0d1434', '#162350', '#203470']),
      bone: mk(['#0c1014', '#202a34', '#3c4c5c', '#60788c', '#8aa4b8', '#b4cbd8', '#dceaf0']),
      iris: mk(['#02081c', '#06184a', '#102a80', '#2850b8', '#5c8ae8']),
      glow: mk(['#0a2850', '#1478c0', '#30c0f0', '#90ecff', '#e0ffff']),
      maw: mk(['#010208', '#040818', '#0a1030', '#142050', '#1c3070']),
      halo: 0xffe8a030 },
    ALBINO: {
      flesh: mk(['#2a1418', '#56282c', '#8a4448', '#b86a68', '#d89088', '#ecb8a8', '#fadccc']),
      fleshDark: mk(['#1a0a0c', '#341518', '#522124', '#733236', '#8e4448']),
      bone: mk(['#2a2420', '#5a5048', '#908274', '#bcae9a', '#dcd0bc', '#f0e8d8', '#fffaf0']),
      iris: mk(['#1c0408', '#5a0c18', '#901828', '#c03040', '#e05a64']),
      glow: mk(['#600c24', '#c01844', '#f84870', '#ff98a8', '#ffe8ec']),
      maw: mk(['#100408', '#2a0a12', '#4a1420', '#701f30', '#942c40']),
      halo: 0xff5a3cf8 }
  };
  const FIRE = PX.mk(['#2a0a04', '#7a1c06', '#c8480c', '#f08a20', '#ffd060']);
  const GROUND = PX.ramp(['#08060a', '#0f0b0d', '#171114', '#201719', '#2b2023', '#382b2d']);
  const WOOD = mk(['#0e0806', '#241710', '#3e281a', '#5c3c24', '#7e5632']);
  const SACK = mk(['#14100a', '#2e2616', '#524424', '#7a6838', '#a8925a', '#cfba7c']);
  const BAG_STR = mk(['#1c1408', '#4a3a14', '#8a7424', '#c8b048', '#f0dc78']);

  const STAGES = [
    { n: 'I', name: 'SPECIMEN', desc: 'Unstable and weak.' },
    { n: 'II', name: 'ADAPTATION', desc: 'Develops locomotion.' },
    { n: 'III', name: 'MUTATION', desc: 'Extended reach and aggression.' },
    { n: 'IV', name: 'FORTIFICATION', desc: 'Thickened flesh and armor.' },
    { n: 'V', name: 'EVOLUTION', desc: 'Multiple organs and senses.' },
    { n: 'VI', name: 'ABERRATION', desc: 'A complete biological nightmare.' }
  ];

  const RIG = {
    ext: [48, 92, 150, 140, 160, 196],          // horizontal extent (camera fit for the close-up)
    core: { rx: [15, 19, 23, 28, 32, 40], ry: [14, 17, 20, 23, 26, 31], h: [11, 24, 27, 27, 28, 29] },
    // asymmetric lumps on the core: fx/fy fraction of radii (fy up), r fraction of rx
    lumps: [
      { fx: -0.62, fy: 0.18, r: [0.26, 0.28, 0.30, 0.30, 0.34, 0.38] },
      { fx: 0.58, fy: -0.38, r: [0.0, 0.22, 0.30, 0.34, 0.38, 0.42] },
      { fx: 0.22, fy: 0.66, r: [0.0, 0.0, 0.0, 0.0, 0.30, 0.36] },
      { fx: -0.30, fy: -0.62, r: [0.0, 0.0, 0.0, 0.0, 0.0, 0.34] },
      { fx: 0.80, fy: 0.30, r: [0.0, 0.0, 0.0, 0.0, 0.22, 0.28] }
    ],
    // eyes: position as fraction of core radii (fy up). orange 0..1 = glowing amber, r in world units
    eyes: [
      { id: 'main', fx: [0, 0, 0.12, 0, 0.30, 0.34], fy: [0.0, 0.0, 0.02, -0.02, 0.14, 0.12], r: [5.6, 5.8, 6.0, 6.6, 7.6, 8.6], orange: [0, 0, 0, 0, 1, 1], pup: [0.42, 0.42, 0.42, 0.42, 0.34, 0.34] },
      { id: 'twin', fx: [0, 0, 0, 0, -0.14, -0.16], fy: [0, 0, 0, 0, 0.12, 0.08], r: [0, 0, 0, 0, 6.2, 7.2], orange: [0, 0, 0, 0, 1, 1], pup: [0.4, 0.4, 0.4, 0.4, 0.34, 0.34] },
      { id: 'third', fx: [0, 0, 0, 0, -0.52, -0.58], fy: [0, 0, 0, 0, 0.12, 0.1], r: [0, 0, 0, 0, 2.6, 4.4], orange: [0, 0, 0, 0, 1, 1], pup: [0.4, 0.4, 0.4, 0.4, 0.4, 0.4] },
      { id: 'sensor1', fx: [0, 0, 0, 0, 0, 0.62], fy: [0, 0, 0, 0, 0, 0.42], r: [0, 0, 0, 0, 0, 2.8], orange: [0, 0, 0, 0, 0, 1], pup: [0.4, 0.4, 0.4, 0.4, 0.4, 0.4] },
      { id: 'sensor2', fx: [0, 0, 0, 0, 0.62, 0.7], fy: [0, 0, 0, 0, 0.32, 0.12], r: [0, 0, 0, 0, 2.4, 3.2], orange: [0, 0, 0, 0, 0.4, 0.7], pup: [0.4, 0.4, 0.4, 0.4, 0.4, 0.4] }
    ],
    // armour / spikes on the dorsal arc. ang = degrees from straight up (screen), len/w in world units
    plates: [
      { ang: -62, len: [0, 0, 8, 12, 16, 22], w: [0, 0, 5, 7, 8, 10], lean: -0.1 },
      { ang: -46, len: [0, 0, 12, 16, 22, 30], w: [0, 0, 6, 8, 10, 12], lean: -0.1 },
      { ang: -30, len: [0, 0, 22, 18, 26, 36], w: [0, 0, 7, 9, 11, 14], lean: -0.05 },
      { ang: -14, len: [0, 0, 34, 24, 32, 44], w: [0, 0, 8, 10, 12, 15], lean: 0.0 },
      { ang: 2, len: [0, 0, 14, 20, 24, 30], w: [0, 0, 6, 9, 10, 12], lean: 0.05 },
      { ang: 16, len: [0, 0, 36, 22, 30, 42], w: [0, 0, 8, 10, 12, 16], lean: 0.1 },
      { ang: 32, len: [0, 0, 10, 18, 22, 28], w: [0, 0, 6, 8, 10, 12], lean: 0.1 },
      { ang: 48, len: [0, 0, 6, 13, 17, 22], w: [0, 0, 5, 7, 8, 10], lean: 0.1 },
      { ang: 63, len: [0, 0, 0, 8, 11, 15], w: [0, 0, 0, 5, 6, 8], lean: 0.1 }
    ],
    // legs: 4 slots per side. ax/ay anchor on core (fractions), z depth, hz foot home depth, kUp/kOut = knee bias
    legSlots: [
      { ax: 0.80, ay: 0.30, z: 14, hz: 28, spread: 0.56, kUp: 2.2, kOut: 0.5, grow: [1.0, 1.0, 1.05, 1.08, 1.12, 1.22], th: [2.4, 2.6, 2.9, 3.2, 3.5, 4.0] },
      { ax: 0.92, ay: 0.06, z: 5, hz: 9, spread: 0.62, kUp: 1.8, kOut: 0.8, grow: [1.0, 1.0, 1.0, 1.0, 1.06, 1.12], th: [2.3, 2.5, 2.8, 3.0, 3.3, 3.8] },
      { ax: 0.94, ay: -0.06, z: -6, hz: -9, spread: 0.68, kUp: 1.7, kOut: 0.9, grow: [0, 0.92, 1.0, 1.04, 1.1, 1.16], th: [0, 2.3, 2.6, 2.9, 3.2, 3.6] },
      { ax: 0.80, ay: 0.12, z: -15, hz: -28, spread: 0.56, kUp: 2.2, kOut: 0.6, grow: [0, 0, 0, 1.0, 1.06, 1.12], th: [0, 0, 0, 2.7, 3.0, 3.4] }
    ],
    leg: { L1: [7, 18, 21, 22, 25, 28], L2: [8, 25, 29, 30, 33, 37], bone: [0, 1, 1, 1, 1, 1] },
    // tentacles. ang = rest base direction for the right side (deg, 0=right, 90=up), curl = total bend (rad)
    tents: [
      { id: 'crown', side: 'both', ax: 0.22, ay: 0.95, z: -2, ang: 80, len: [10, 17, 15, 0, 0, 0], th: [3.6, 2.9, 2.5, 0, 0, 0], curl: 0.9, wave: 0.35, jitter: 1.2 },
      { id: 'flank', side: 'both', ax: 0.97, ay: 0.20, z: 2, ang: 20, len: [11, 0, 0, 0, 0, 0], th: [3.4, 0, 0, 0, 0, 0], curl: 0.7, wave: 0.4, jitter: 1.0 },
      { id: 'whipA', side: 'both', ax: 0.78, ay: 0.58, z: -7, ang: 38, len: [0, 0, 52, 60, 68, 76], th: [0, 0, 6.0, 6.4, 7.0, 7.8], curl: 2.3, wave: 0.2, jitter: 1.15, barb: true, atk: 1 },
      { id: 'whipB', side: 'both', ax: 0.86, ay: -0.02, z: 7, ang: -18, len: [0, 0, 0, 0, 50, 68], th: [0, 0, 0, 0, 6.2, 7.4], curl: -1.5, wave: 0.26, jitter: 1.3, atk: 1 },
      { id: 'hang', side: 'both', ax: 0.45, ay: -0.72, z: 12, ang: -78, len: [0, 0, 0, 0, 42, 54], th: [0, 0, 0, 0, 5.4, 6.4], curl: 1.0, wave: 0.3, jitter: 1.4, atk: 0.8 },
      { id: 'dorsal', side: 'both', ax: 0.55, ay: 0.78, z: -14, ang: 68, len: [0, 0, 0, 0, 0, 64], th: [0, 0, 0, 0, 0, 6.6], curl: 2.6, wave: 0.2, jitter: 1.1, atk: 0.7 },
      { id: 'mand', side: 'both', ax: 0.50, ay: -0.50, z: 18, ang: -55, len: [0, 0, 0, 0, 0, 28], th: [0, 0, 0, 0, 0, 4.6], curl: -0.6, wave: 0.4, jitter: 1.0, atk: 0.6 }
    ],
    mouth: { fx: -0.02, fy: [0, 0, 0, 0, 0, -0.40], w: [0, 0, 0, 0, 0, 56], teeth: 11 },
    // locomotion / action tuning per stage (heavier = slower, shorter hop, bigger landing)
    move: {
      speed: [72, 66, 58, 48, 42, 36], stepDur: [0.15, 0.19, 0.23, 0.27, 0.31, 0.37], lift: [3, 9, 11, 11, 12, 13],
      bob: [1.2, 1.8, 2.2, 2.8, 3.4, 4.0], heavy: [0, 0.05, 0.15, 0.4, 0.7, 1.0], wobble: [1.0, 0.75, 0.55, 0.38, 0.26, 0.16], thr: [0.28, 0.3, 0.3, 0.3, 0.3, 0.3]
    },
    jump: { h: [36, 31, 25, 19, 15, 12], dist: [52, 46, 38, 30, 26, 22], crouch: [0.13, 0.15, 0.19, 0.23, 0.27, 0.31], land: [0.12, 0.15, 0.2, 0.27, 0.33, 0.42] },
    atk: { range: [36, 52, 78, 74, 88, 104], lunge: [28, 26, 22, 20, 22, 26], ant: [0.30, 0.34, 0.38, 0.42, 0.46, 0.5], str: [0.10, 0.10, 0.12, 0.12, 0.13, 0.14], rec: [0.40, 0.45, 0.5, 0.55, 0.6, 0.7] }
  };
  window.RIG = RIG; window.THEMES = THEMES; window.STAGES = STAGES; window.PALS = { GROUND, WOOD, SACK, BAG_STR, FIRE };
})();
