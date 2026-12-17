// Puppe für die Kamera-Ansicht (specs/08-bewegungsfeedback.md, Abschnitt 3a).
// Aussehen, Maße und Armkreisen-Vorlage 1:1 nach physio-puppe/scripts/mannequin.py (Dict C, skeleton()).
// Gerechnet wird wie dort in Blender-Koordinaten: x = links der Figur, -y = vorne (zur Kamera), z = oben.
// Für three.js (y oben) wird jede Figur als Ganzes um -90° um x gedreht.
// Läuft nur im Browser. Körperpunkte werden nicht gespeichert und nicht gesendet.

// ------------------------------------------------------------------ Maße (Dict C)
export const C = {
  m: {
    ankle: 0.085, shin: 0.43, thigh: 0.45, hip: 0.095, spine: 0.52, sh: 0.195, shdrop: 0.035,
    neck: 0.09, ua: 0.30, fa: 0.265, hand: 0.19, foot: 0.25,
    r_ua: 0.052, r_fa: 0.041, r_th: 0.080, r_sh: 0.056,
    chest: [0.19, 0.12, 0.175, 0.355], abd: [0.135, 0.1, 0.15, 0.17], pel: [0.155, 0.108, 0.115, 0.03],
    head: [0.093, 0.105, 0.125], bun: false, breasts: false, neckR: 0.045, handW: 0.042,
  },
  w: {
    ankle: 0.08, shin: 0.40, thigh: 0.42, hip: 0.10, spine: 0.47, sh: 0.168, shdrop: 0.03,
    neck: 0.09, ua: 0.28, fa: 0.245, hand: 0.175, foot: 0.23,
    r_ua: 0.043, r_fa: 0.034, r_th: 0.083, r_sh: 0.051,
    chest: [0.155, 0.105, 0.15, 0.325], abd: [0.112, 0.088, 0.14, 0.165], pel: [0.165, 0.11, 0.115, 0.025],
    head: [0.087, 0.098, 0.117], bun: true, breasts: true, neckR: 0.039, handW: 0.038,
  },
};

export const COLORS = { body: '#ECEAE6', joint: '#5A7397', background: '#E6E8EC' };

// ------------------------------------------------------------------ Vektoren (Arrays [x, y, z])
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const len = (a) => Math.hypot(a[0], a[1], a[2]);
const nrm = (a) => {
  const l = len(a);
  return l > 1e-9 ? mul(a, 1 / l) : [0, 0, 1];
};
const mid = (a, b) => mul(add(a, b), 0.5);
const orth = (v, axis) => sub(v, mul(axis, dot(v, axis))); // Anteil von v senkrecht zu axis (axis normiert)

const LAT = [1, 0, 0];
const FWD = [0, -1, 0];
const UP = [0, 0, 1];
const SIDES = ['R', 'L'];

// ------------------------------------------------------------------ Geometrie
// Einheitskugel → Ellipsoid mit Verjüngung entlang z (wie ellipsoid() in mannequin.py), Normalen analytisch.
function ellipsoidGeometry(THREE, rx, ry, rz, o = {}) {
  const { cx = 0, cy = 0, cz = 0, taper = 0, seg = 40, ring = 24 } = o;
  const g = new THREE.SphereGeometry(1, seg, ring);
  const pos = g.attributes.position;
  const normal = g.attributes.normal;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i);
    const f = 1 - taper * z;
    pos.setXYZ(i, x * rx * f + cx, y * ry * f + cy, z * rz + cz);
    // Normale = J^-T · n, J = Jacobi-Matrix der Abbildung, n = (x, y, z) auf der Einheitskugel
    const A = rx * f, B = ry * f, a = -rx * taper * x, b = -ry * taper * y;
    const n = nrm([x / A, y / B, (-a * x / A - b * y / B + z) / rz]);
    normal.setXYZ(i, n[0], n[1], n[2]);
  }
  pos.needsUpdate = true;
  normal.needsUpdate = true;
  g.computeBoundingSphere();
  return g;
}

// Lokales Koordinatensystem: z = Segmentrichtung, x aus xref (wie frame() in mannequin.py).
function setFrame(obj, origin, z, xref, alt) {
  const zz = nrm(z);
  let x = orth(xref, zz);
  if (len(x) < 1e-3) x = orth(alt || UP, zz);
  if (len(x) < 1e-3) x = orth(LAT, zz);
  x = nrm(x);
  const y = cross(zz, x);
  obj.matrix.set(
    x[0], y[0], zz[0], origin[0],
    x[1], y[1], zz[1], origin[1],
    x[2], y[2], zz[2], origin[2],
    0, 0, 0, 1,
  );
  obj.matrixWorldNeedsUpdate = true;
}

/** Baut eine Puppe. gender: 'm' | 'w'. Liefert { root, gender, pose(J), dispose() }. */
export function createMannequin(THREE, gender) {
  const c = C[gender] || C.m;
  const geometries = [];
  const body = new THREE.MeshPhysicalMaterial({
    color: COLORS.body, roughness: 0.42, metalness: 0, clearcoat: 0.15, clearcoatRoughness: 0.25,
  });
  const joint = new THREE.MeshPhysicalMaterial({
    color: COLORS.joint, roughness: 0.35, metalness: 0, clearcoat: 0.2, clearcoatRoughness: 0.25,
  });

  const root = new THREE.Group();
  root.rotation.x = -Math.PI / 2; // Blender z oben → three.js y oben
  const parts = {};

  const mesh = (rx, ry, rz, o = {}, material = body) => {
    const g = ellipsoidGeometry(THREE, rx, ry, rz, o);
    geometries.push(g);
    const m = new THREE.Mesh(g, material);
    m.castShadow = true;
    return m;
  };
  const part = (name, ...meshes) => {
    const p = new THREE.Group();
    p.matrixAutoUpdate = false;
    meshes.forEach((m) => p.add(m));
    root.add(p);
    parts[name] = p;
  };
  const limb = (name, L, r, taper) => part(name, mesh(r, r, (L / 2) * 1.04, { cz: L / 2, taper }));

  for (const s of SIDES) {
    limb('ua' + s, c.ua, c.r_ua, 0.18);
    limb('fa' + s, c.fa, c.r_fa, 0.22);
    limb('th' + s, c.thigh, c.r_th, 0.25);
    limb('sn' + s, c.shin, c.r_sh, 0.2);
    // Hand: lokal x = Dicke, y = Breite, z = Länge
    part('hd' + s, mesh(0.024, c.handW, c.hand / 2, { cz: c.hand / 2 - 0.005, taper: -0.1 }));
    // Fuß: lokal z = vorne, y = oben
    part('ft' + s, mesh(0.045, 0.036, c.foot / 2, { cz: 0.065, cy: -0.045, taper: 0.1 }));
    for (const [jn, r] of [['jsh', c.r_ua], ['jel', c.r_fa * 0.95], ['jwr', c.r_fa * 0.7], ['jkn', c.r_sh * 0.92], ['jan', c.r_sh * 0.72]]) {
      part(jn + s, mesh(r, r, r, { seg: 24, ring: 12 }, joint));
    }
  }
  const [cx, cy, cz, ch] = c.chest;
  const [ax, ay, az, ah] = c.abd;
  const [px, py, pz, ph] = c.pel;
  const torso = [
    mesh(cx, cy, cz, { cz: ch, cy: 0.005, taper: -0.15 }),
    mesh(ax, ay, az, { cz: ah }),
    mesh(px, py, pz, { cz: ph, taper: 0.1 }),
  ];
  if (c.breasts) for (const sx of [-1, 1]) torso.push(mesh(0.046, 0.042, 0.044, { cx: sx * 0.068, cy: -0.072, cz: ch - 0.025 }));
  part('torso', ...torso);
  part('neck', mesh(c.neckR, c.neckR, 0.07, { cz: 0.055 }, joint));
  const [hx, hy, hz] = c.head;
  const head = [mesh(hx, hy, hz, { cz: 0.1 + hz * 0.85, cy: -0.008, taper: -0.08 })];
  if (c.bun) head.push(mesh(0.05, 0.048, 0.05, { cy: 0.09, cz: 0.1 + hz * 1.45 }));
  part('head', ...head);

  function pose(J) {
    const up = J.up;
    const shax = nrm(orth(sub(J.shL, J.shR), up));
    const fwd = cross(shax, up);
    setFrame(parts.torso, J.root, up, nrm(orth(add(shax, J.hipax || shax), up)), fwd);
    const headUp = J.headUp || up;
    const headX = J.headX || shax;
    setFrame(parts.neck, sub(J.neck, mul(up, 0.01)), headUp, headX, fwd);
    setFrame(parts.head, sub(J.neck, mul(up, 0.01)), headUp, headX, fwd);
    for (const s of SIDES) {
      const out = s === 'L' ? shax : mul(shax, -1);
      setFrame(parts['ua' + s], J['sh' + s], sub(J['el' + s], J['sh' + s]), fwd, out);
      setFrame(parts['fa' + s], J['el' + s], sub(J['wr' + s], J['el' + s]), fwd, out);
      setFrame(parts['hd' + s], J['wr' + s], J['hd' + s], J['hx' + s] || fwd, out);
      setFrame(parts['th' + s], J['hip' + s], sub(J['knee' + s], J['hip' + s]), fwd, out);
      setFrame(parts['sn' + s], J['knee' + s], sub(J['ankle' + s], J['knee' + s]), fwd, out);
      setFrame(parts['ft' + s], J['ankle' + s], J['fdir' + s], shax, up);
      for (const [jn, key] of [['jsh', 'sh'], ['jel', 'el'], ['jwr', 'wr'], ['jkn', 'knee'], ['jan', 'ankle']]) {
        setFrame(parts[jn + s], J[key + s], UP, LAT);
      }
    }
  }

  function dispose() {
    geometries.forEach((g) => g.dispose());
    body.dispose();
    joint.dispose();
  }

  return { root, gender: c === C.w ? 'w' : 'm', proportions: c, pose, dispose };
}

// ------------------------------------------------------------------ Skelett-Hilfen
const POINTS = ['root', 'neck', 'shR', 'shL', 'elR', 'elL', 'wrR', 'wrL', 'hipR', 'hipL', 'kneeR', 'kneeL', 'ankleR', 'ankleL'];
const DIRS = ['up', 'hdR', 'hdL', 'fdirR', 'fdirL', 'headUp', 'hxR', 'hxL'];

/** Spiegelt ein Skelett an der Mittelebene (x → -x) und tauscht links/rechts. */
export function mirrorSkeleton(J) {
  const m = (v) => (v ? [-v[0], v[1], v[2]] : v);
  const out = {};
  for (const k of [...POINTS, ...DIRS]) {
    const swapped = k.endsWith('R') ? k.slice(0, -1) + 'L' : k.endsWith('L') ? k.slice(0, -1) + 'R' : k;
    if (J[k]) out[swapped] = m(J[k]);
  }
  // „Nach links“ zeigende Achsen: gespiegelt und umgedreht
  for (const k of ['headX', 'hipax']) if (J[k]) out[k] = [J[k][0], -J[k][1], -J[k][2]];
  return out;
}

/** Stellt die Puppe auf den Boden (z = 0): der tiefste Punkt berührt ihn. */
function ground(J, c) {
  const lows = [];
  for (const s of SIDES) {
    lows.push(J['ankle' + s][2] - c.ankle, J['knee' + s][2] - c.r_sh, J['hip' + s][2] - c.r_th,
      J['wr' + s][2] - c.r_fa, J['el' + s][2] - c.r_fa, J['sh' + s][2] - c.r_ua);
  }
  const headUp = J.headUp || J.up;
  const headCenter = add(J.neck, mul(headUp, 0.1 + c.head[2] * 0.85));
  lows.push(headCenter[2] - c.head[2]);
  const dz = -Math.min(...lows);
  for (const k of POINTS) J[k] = add(J[k], [0, 0, dz]);
  return J;
}

// ------------------------------------------------------------------ Vorlage „armkreisen“ (skeleton() in mannequin.py)
const OUTW = { R: mul(LAT, -1), L: LAT };
const PERIOD = 2.0; // Sekunden pro Kreis
const CIRCLES = 3; // Kreise je Seite
const SWITCH = 1.0; // Sekunden Übergang zwischen den Seiten

function armDir(theta, s) {
  const v = add(add(mul(UP, -Math.cos(theta)), mul(FWD, Math.sin(theta))), mul(OUTW[s], 0.12 + 1.1 * Math.max(0, -Math.sin(theta))));
  return nrm(v);
}

function ik(sh, target, a, b, pole) {
  const dvec = sub(target, sh);
  const dd = Math.min(len(dvec), a + b - 1e-4);
  const dn = nrm(dvec);
  const x = (a * a - b * b + dd * dd) / (2 * dd);
  const hh = Math.sqrt(Math.max(a * a - x * x, 0));
  const pv = nrm(orth(pole, dn));
  return add(add(sh, mul(dn, x)), mul(pv, hh));
}

function standing(c) {
  const J = { up: UP };
  J.root = [0, 0, c.ankle + c.shin + c.thigh];
  for (const s of SIDES) {
    const side = s === 'L' ? LAT : mul(LAT, -1);
    J['hip' + s] = add(J.root, mul(side, c.hip));
    const ldir = nrm(add(mul(UP, -1), mul(side, 0.035)));
    J['knee' + s] = add(J['hip' + s], mul(ldir, c.thigh));
    J['ankle' + s] = add(J['knee' + s], mul(ldir, c.shin));
    J['fdir' + s] = nrm(add(FWD, mul(side, 0.14)));
  }
  J.neck = add(J.root, mul(UP, c.spine));
  return J;
}

function armCircleSkeleton(c, theta, circ) {
  const J = standing(c);
  const other = circ === 'R' ? 'L' : 'R';
  const lift = 0.03 * Math.max(0, -Math.cos(theta));
  for (const s of SIDES) {
    const side = s === 'L' ? LAT : mul(LAT, -1);
    let base = sub(add(J.neck, mul(side, c.sh)), mul(UP, c.shdrop));
    if (s === circ) base = add(base, mul(UP, lift));
    J['sh' + s] = base;
  }
  const dv = armDir(theta, circ);
  J['el' + circ] = add(J['sh' + circ], mul(dv, c.ua));
  J['wr' + circ] = add(J['el' + circ], mul(dv, c.fa));
  J['hd' + circ] = dv;
  J['hx' + circ] = OUTW[circ];
  // andere Hand liegt auf der Brust (2-Gelenk-IK)
  const oSide = OUTW[other];
  const tgt = add(add(sub(J.neck, mul(UP, 0.19)), mul(FWD, c.chest[1] + 0.045)), mul(oSide, 0.04));
  J['wr' + other] = tgt;
  J['el' + other] = ik(J['sh' + other], tgt, c.ua, c.fa, add(add(mul(UP, -1), mul(oSide, 0.5)), mul(FWD, -0.3)));
  J['hd' + other] = nrm(add(add(OUTW[circ], mul(UP, 0.35)), mul(FWD, 0.05)));
  J['hx' + other] = FWD;
  return J;
}

const thetaAt = (t) => {
  const u = t / PERIOD;
  return 2 * Math.PI * u + 0.12 * Math.sin(2 * Math.PI * u);
};

const smooth = (u) => u * u * (3 - 2 * u);
const nlerp = (a, b, u) => nrm(add(mul(a, 1 - u), mul(b, u)));

// Übergang zwischen zwei Skeletten: Richtungen der Arme überblenden, Längen bleiben fest.
function blendArms(c, A, B, u) {
  const J = { ...A };
  for (const s of SIDES) {
    J['sh' + s] = add(mul(A['sh' + s], 1 - u), mul(B['sh' + s], u));
    const d1 = nlerp(sub(A['el' + s], A['sh' + s]), sub(B['el' + s], B['sh' + s]), u);
    const d2 = nlerp(sub(A['wr' + s], A['el' + s]), sub(B['wr' + s], B['el' + s]), u);
    J['el' + s] = add(J['sh' + s], mul(d1, c.ua));
    J['wr' + s] = add(J['el' + s], mul(d2, c.fa));
    J['hd' + s] = nlerp(A['hd' + s], B['hd' + s], u);
    J['hx' + s] = nlerp(A['hx' + s], B['hx' + s], u);
  }
  return J;
}

export const TEMPLATES = {
  armkreisen: {
    duration: 2 * (CIRCLES * PERIOD + SWITCH),
    /** Skelett zur Zeit t (Sekunden) und die Seite, die gerade kreist ('rechts' | 'links'). */
    at(c, t) {
      const run = CIRCLES * PERIOD;
      const T = t % this.duration;
      if (T < run) return { J: armCircleSkeleton(c, thetaAt(T), 'R'), side: 'rechts' };
      if (T < run + SWITCH) {
        const u = smooth((T - run) / SWITCH);
        return { J: blendArms(c, armCircleSkeleton(c, 0, 'R'), armCircleSkeleton(c, 0, 'L'), u), side: u < 0.5 ? 'rechts' : 'links' };
      }
      if (T < 2 * run + SWITCH) return { J: armCircleSkeleton(c, thetaAt(T - run - SWITCH), 'L'), side: 'links' };
      const u = smooth((T - 2 * run - SWITCH) / SWITCH);
      return { J: blendArms(c, armCircleSkeleton(c, 0, 'L'), armCircleSkeleton(c, 0, 'R'), u), side: u < 0.5 ? 'links' : 'rechts' };
    },
  },
};

export function restSkeleton(c) {
  const J = standing(c);
  for (const s of SIDES) {
    const side = s === 'L' ? LAT : mul(LAT, -1);
    J['sh' + s] = sub(add(J.neck, mul(side, c.sh)), mul(UP, c.shdrop));
    const d = nrm(add(mul(UP, -1), mul(side, 0.12)));
    J['el' + s] = add(J['sh' + s], mul(d, c.ua));
    J['wr' + s] = add(J['el' + s], mul(d, c.fa));
    J['hd' + s] = d;
  }
  return J;
}

// ------------------------------------------------------------------ Live: Körperpunkte → Skelett
// MediaPipe-Indizes (aus Sicht der gefilmten Person)
const MP = {
  L: { sh: 11, el: 13, wr: 15, pk: 17, ix: 19, hp: 23, kn: 25, an: 27, he: 29, ft: 31, ear: 7 },
  R: { sh: 12, el: 14, wr: 16, pk: 18, ix: 20, hp: 24, kn: 26, an: 28, he: 30, ft: 32, ear: 8 },
};
const MP_PAIRS = [[1, 4], [2, 5], [3, 6], [7, 8], [9, 10], [11, 12], [13, 14], [15, 16], [17, 18], [19, 20], [21, 22], [23, 24], [25, 26], [27, 28], [29, 30], [31, 32]];
const MIN_VIS = 0.5;

/** MediaPipe-Weltkoordinaten (x rechts im Bild, y unten, z von der Kamera weg) → Blender-Koordinaten.
 *  mirror: wie ein Spiegel (x umdrehen, links/rechts tauschen). */
export function toBlender(world, vis, mirror) {
  let P = world.map((p) => [p[0], p[2], -p[1]]);
  let V = vis.slice();
  if (mirror) {
    P = P.map((p) => [-p[0], p[1], p[2]]);
    for (const [a, b] of MP_PAIRS) {
      [P[a], P[b]] = [P[b], P[a]];
      [V[a], V[b]] = [V[b], V[a]];
    }
  }
  return { P, V };
}

/** Skelett mit festen Segmentlängen aus Körperpunkten; nur Richtungen kommen aus den Punkten (08 Abschnitt 3a).
 *  memory hält die letzten gültigen Richtungen je Segment (für unsicher erkannte Punkte). */
export function liveSkeleton(c, P, V, memory) {
  const ok = (...idx) => idx.every((i) => V[i] >= MIN_VIS);
  const remember = (key, valid, compute, fallback) => {
    if (valid) memory[key] = compute();
    return memory[key] || fallback;
  };

  const hipMid = mid(P[MP.L.hp], P[MP.R.hp]);
  const shMid = mid(P[MP.L.sh], P[MP.R.sh]);
  const up = remember('up', ok(11, 12, 23, 24), () => nrm(sub(shMid, hipMid)), UP);
  const hipax = remember('hipax', ok(23, 24), () => nrm(orth(sub(P[MP.L.hp], P[MP.R.hp]), up)), LAT);
  const shax = remember('shax', ok(11, 12), () => nrm(orth(sub(P[MP.L.sh], P[MP.R.sh]), up)), hipax);
  const fwd = cross(shax, up);

  const J = { up, hipax, root: [0, 0, 0] };
  J.neck = add(J.root, mul(up, c.spine));
  const earMid = mid(P[MP.L.ear], P[MP.R.ear]);
  J.headUp = remember('headUp', ok(7, 8, 11, 12), () => nlerp(up, nrm(sub(earMid, shMid)), 0.6), up);
  J.headX = remember('headX', ok(7, 8), () => nrm(orth(sub(P[MP.L.ear], P[MP.R.ear]), J.headUp)), shax);

  for (const s of SIDES) {
    const m = MP[s];
    const side = s === 'L' ? shax : mul(shax, -1);
    const hside = s === 'L' ? hipax : mul(hipax, -1);
    J['sh' + s] = sub(add(J.neck, mul(side, c.sh)), mul(up, c.shdrop));
    const restArm = nrm(add(mul(up, -1), mul(side, 0.12)));
    const dUa = remember('ua' + s, ok(m.sh, m.el), () => nrm(sub(P[m.el], P[m.sh])), restArm);
    const dFa = remember('fa' + s, ok(m.el, m.wr), () => nrm(sub(P[m.wr], P[m.el])), dUa);
    J['el' + s] = add(J['sh' + s], mul(dUa, c.ua));
    J['wr' + s] = add(J['el' + s], mul(dFa, c.fa));
    const tip = mid(P[m.ix], P[m.pk]);
    J['hd' + s] = remember('hd' + s, ok(m.wr, m.ix, m.pk), () => nrm(sub(tip, P[m.wr])), dFa);
    J['hx' + s] = remember('hx' + s, ok(m.wr, m.ix, m.pk), () => nrm(cross(J['hd' + s], sub(P[m.ix], P[m.pk]))), fwd);

    J['hip' + s] = add(J.root, mul(hside, c.hip));
    const restLeg = nrm(add(mul(up, -1), mul(hside, 0.035)));
    const dTh = remember('th' + s, ok(m.hp, m.kn), () => nrm(sub(P[m.kn], P[m.hp])), restLeg);
    const dSn = remember('sn' + s, ok(m.kn, m.an), () => nrm(sub(P[m.an], P[m.kn])), dTh);
    J['knee' + s] = add(J['hip' + s], mul(dTh, c.thigh));
    J['ankle' + s] = add(J['knee' + s], mul(dSn, c.shin));
    J['fdir' + s] = remember('ft' + s, ok(m.he, m.ft), () => nrm(sub(P[m.ft], P[m.he])), nrm(add(fwd, mul(hside, 0.14))));
  }
  return ground(J, c);
}

/** Skelett einer Vorlage zur Zeit t, auf dem Boden, optional gespiegelt. */
export function templateSkeleton(name, c, t, mirror) {
  const tpl = TEMPLATES[name];
  if (!tpl) return null;
  const { J, side } = tpl.at(c, t);
  return { J: mirror ? mirrorSkeleton(J) : J, side };
}

// ------------------------------------------------------------------ Glättung (One-Euro-Filter)
const alpha = (cutoff, dt) => {
  const tau = 1 / (2 * Math.PI * cutoff);
  return 1 / (1 + tau / dt);
};

/** One-Euro-Filter über ein Feld fester Länge (08 Abschnitt 3a). */
export class OneEuro {
  constructor(n, { minCutoff = 1.2, beta = 0.8, dCutoff = 1.0 } = {}) {
    Object.assign(this, { n, minCutoff, beta, dCutoff });
    this.reset();
  }
  reset() {
    this.x = null;
    this.dx = new Float64Array(this.n);
    this.t = null;
  }
  filter(values, tMs) {
    if (this.x === null || this.t === null || tMs <= this.t) {
      this.x = Float64Array.from(values);
      this.t = tMs;
      return Array.from(this.x);
    }
    const dt = (tMs - this.t) / 1000;
    this.t = tMs;
    const ad = alpha(this.dCutoff, dt);
    for (let i = 0; i < this.n; i++) {
      const d = (values[i] - this.x[i]) / dt;
      this.dx[i] = this.dx[i] + ad * (d - this.dx[i]);
      const a = alpha(this.minCutoff + this.beta * Math.abs(this.dx[i]), dt);
      this.x[i] = this.x[i] + a * (values[i] - this.x[i]);
    }
    return Array.from(this.x);
  }
}

// ------------------------------------------------------------------ Bühne
/** Szene mit Licht, Boden-Schatten und Kamera. Figuren: { live, template } (template optional). */
export function createStage(THREE) {
  const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'low-power' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.AgXToneMapping;
  renderer.toneMappingExposure = 1.15;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.domElement.style.cssText = 'display:block;width:100%;height:100%;';

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(COLORS.background);

  // Lichter nach mannequin.py (key, fill, rim), umgerechnet auf y oben
  scene.add(new THREE.HemisphereLight(0xffffff, 0xc9ccd2, 1.1));
  const key = new THREE.DirectionalLight(0xfffaf2, 2.4);
  key.position.set(-2.6, 3.6, 3.2);
  key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  Object.assign(key.shadow.camera, { left: -2, right: 2, top: 2.6, bottom: -0.4, near: 0.5, far: 12 });
  key.shadow.radius = 4;
  key.shadow.bias = -0.0005;
  scene.add(key);
  const fill = new THREE.DirectionalLight(0xf2f6ff, 0.8);
  fill.position.set(3.2, 1.8, 2.6);
  scene.add(fill);
  const rim = new THREE.DirectionalLight(0xffffff, 1.3);
  rim.position.set(0.8, 3.2, -2.2);
  scene.add(rim);

  const floor = new THREE.Mesh(new THREE.PlaneGeometry(20, 20), new THREE.ShadowMaterial({ opacity: 0.16 }));
  floor.rotation.x = -Math.PI / 2;
  floor.receiveShadow = true;
  scene.add(floor);

  const camera = new THREE.PerspectiveCamera(30, 4 / 3, 0.1, 50);
  const figures = { live: null, template: null };

  function layout() {
    const two = !!figures.template;
    if (figures.live) figures.live.root.position.x = two ? 0.62 : 0;
    if (figures.template) figures.template.root.position.x = -0.62;
    // Bildausschnitt: Figur(en) mit erhobenen Armen ganz sichtbar
    const aspect = camera.aspect;
    const needH = 2.55, needW = two ? 2.9 : 1.9;
    const h = Math.max(needH, needW / aspect);
    const d = h / 2 / Math.tan((camera.fov * Math.PI) / 360);
    camera.position.set(0, 1.12, d);
    camera.lookAt(0, 1.07, 0);
  }

  function setFigure(slot, fig) {
    if (figures[slot]) {
      scene.remove(figures[slot].root);
      figures[slot].dispose();
    }
    figures[slot] = fig;
    if (fig) scene.add(fig.root);
    layout();
  }

  function resize(w, h) {
    if (w < 2 || h < 2) return;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    layout();
  }

  function render() {
    renderer.render(scene, camera);
  }

  function dispose() {
    setFigure('live', null);
    setFigure('template', null);
    floor.geometry.dispose();
    floor.material.dispose();
    renderer.dispose();
    renderer.forceContextLoss();
    renderer.domElement.remove();
  }

  return { canvas: renderer.domElement, figures, setFigure, resize, render, dispose };
}
