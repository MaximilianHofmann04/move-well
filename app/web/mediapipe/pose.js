// Haltungserkennung im Browser (specs/08-bewegungsfeedback.md, Abschnitte 3 und 3a).
// Läuft nur auf dem Gerät. Bündel, WASM, Modell und three.js kommen aus ./vendor/ (tools/fetch_mediapipe.sh), nie von einem CDN.
// Groß wird die Puppe gezeigt, das Kamerabild nur klein als Kontrollbild (3a). Bilder werden nicht gespeichert;
// Körperpunkte gehen nur an die Puppe und an den Dart-Code der App.

const vendor = new URL('vendor/', import.meta.url).href;
const RECORD_MS = 100; // Aufnahme für die Auswertung: etwa 10 Bilder pro Sekunde (Abschnitt 3)
const KEEP_FRAMES = 3000; // ohne Höchstdauer nur die letzten 5 Minuten behalten (Ablauf Punkt 4)
const DETECT_MS = 30; // Live-Puppe: höchstens etwa 33 Erkennungen pro Sekunde
const BRIGHTNESS_MS = 1000; // Helligkeit etwa einmal pro Sekunde (3a)
const DARK = 40; // mittlere Helligkeit 0–255, darunter „zu dunkel“ (vorläufig, 3a)
const LOST_MS = 600; // so lange ohne erkannte Person → „keine Person“
const KEY_POINTS = [11, 12, 23, 24, 25, 26, 27, 28]; // Schultern, Hüften, Knie, Knöchel

let landmarker = null; // wird einmal geladen und wiederverwendet
let THREE = null;
let M = null; // mannequin.js
let stream = null;
let video = null;
let stage = null;
let container = null;
let resizeObserver = null;
let raf = 0;
let recorder = null; // { frames, last, end }
let loopError = null;
let generation = 0; // erhöht bei jedem dispose; ein noch laufendes prepare gibt die Kamera dann selbst wieder frei

const config = { gender: 'm', mirror: true, template: null };
const live = { filter: null, memory: {}, lastSeen: -Infinity, lastDetect: -1, keyOk: false, brightness: 255, lastBrightness: -Infinity };
let templateStart = 0;
let templateSide = null;
let probe = null; // kleine Leinwand für die Helligkeit

async function loadLandmarker() {
  if (landmarker) return landmarker;
  const { FilesetResolver, PoseLandmarker } = await import(vendor + 'vision_bundle.mjs');
  const fileset = await FilesetResolver.forVisionTasks(vendor + 'wasm');
  landmarker = await PoseLandmarker.createFromOptions(fileset, {
    baseOptions: { modelAssetPath: vendor + 'pose_landmarker_lite.task' },
    runningMode: 'VIDEO',
    numPoses: 1,
  });
  return landmarker;
}

async function loadThree() {
  if (!THREE) THREE = await import(vendor + 'three/three.module.js');
  if (!M) M = await import(new URL('mannequin.js', import.meta.url).href);
}

function buildFigures() {
  if (!stage) return;
  if (!stage.figures.live || stage.figures.live.gender !== config.gender) {
    stage.setFigure('live', M.createMannequin(THREE, config.gender));
  }
  const tpl = config.template && M.TEMPLATES[config.template] ? config.template : null;
  if (!tpl) stage.setFigure('template', null);
  else if (!stage.figures.template || stage.figures.template.gender !== config.gender || stage.figures.template.name !== tpl) {
    const fig = M.createMannequin(THREE, config.gender);
    fig.name = tpl;
    stage.setFigure('template', fig);
  }
  if (!tpl) templateSide = null;
}

function measureBrightness(now) {
  if (now - live.lastBrightness < BRIGHTNESS_MS) return;
  live.lastBrightness = now;
  if (!probe) {
    probe = document.createElement('canvas');
    probe.width = 32;
    probe.height = 24;
  }
  const ctx = probe.getContext('2d', { willReadFrequently: true });
  ctx.drawImage(video, 0, 0, probe.width, probe.height);
  const d = ctx.getImageData(0, 0, probe.width, probe.height).data;
  let sum = 0;
  for (let i = 0; i < d.length; i += 4) sum += 0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2];
  live.brightness = sum / (d.length / 4);
}

function detect(now) {
  if (!video || video.readyState < 2 || !landmarker || loopError) return;
  if (now - live.lastDetect < DETECT_MS) return;
  live.lastDetect = now;
  measureBrightness(now);
  const r = landmarker.detectForVideo(video, now);
  const img = r.landmarks && r.landmarks[0];
  const world = r.worldLandmarks && r.worldLandmarks[0];
  if (!img || !world) return;
  live.lastSeen = now;
  const vis = img.map((p) => p.visibility ?? 0);
  live.keyOk = KEY_POINTS.every((i) => vis[i] >= 0.5);

  // Live-Puppe: geglättete Weltkoordinaten, feste Segmentlängen (3a)
  const flat = [];
  world.forEach((p) => flat.push(p.x, p.y, p.z));
  const sm = live.filter.filter(flat, now);
  const pts = [];
  for (let i = 0; i < world.length; i++) pts.push([sm[i * 3], sm[i * 3 + 1], sm[i * 3 + 2]]);
  const fig = stage && stage.figures.live;
  if (fig) {
    const { P, V } = M.toBlender(pts, vis, config.mirror);
    fig.pose(M.liveSkeleton(fig.proportions, P, V, live.memory));
  }

  // Aufnahme für die Auswertung: Bildkoordinaten wie bisher (Abschnitt 3), ungeglättet und ungespiegelt
  if (recorder && now - recorder.last >= RECORD_MS) {
    recorder.last = now;
    const f = new Float64Array(img.length * 3);
    img.forEach((p, i) => {
      f[i * 3] = p.x;
      f[i * 3 + 1] = p.y;
      f[i * 3 + 2] = p.visibility ?? 0;
    });
    recorder.frames.push(f);
    if (recorder.frames.length > KEEP_FRAMES) recorder.frames.shift(); // ältere Körperpunkte verwerfen
  }
}

function tick() {
  raf = requestAnimationFrame(tick);
  const now = performance.now();
  try {
    detect(now);
  } catch (e) {
    loopError = e; // Haltungserkennung im Browser fehlgeschlagen: kein Ergebnis, nie raten
    if (recorder) recorder.end(e);
  }
  if (!stage) return;
  const tpl = stage.figures.template;
  if (tpl) {
    const s = M.templateSkeleton(tpl.name, tpl.proportions, (now - templateStart) / 1000, config.mirror);
    tpl.pose(s.J);
    templateSide = s.side;
  }
  stage.render();
}

function dispose() {
  generation++;
  if (recorder) recorder.end();
  cancelAnimationFrame(raf);
  raf = 0;
  if (resizeObserver) resizeObserver.disconnect();
  resizeObserver = null;
  if (stream) stream.getTracks().forEach((t) => t.stop());
  stream = null;
  if (video) {
    video.srcObject = null;
    video.remove();
  }
  video = null;
  if (stage) stage.dispose();
  stage = null;
  container = null;
  loopError = null;
  live.memory = {};
  live.lastSeen = -Infinity;
  live.keyOk = false;
  live.brightness = 255;
  live.lastBrightness = -Infinity;
  templateSide = null;
}

function mount() {
  if (!container || !stage) return;
  container.style.cssText = 'width:100%;height:100%;position:relative;overflow:hidden;';
  if (stage.canvas.parentNode !== container) container.appendChild(stage.canvas);
  // Kontrollbild über der Puppe (3a)
  if (video && video.parentNode !== container) container.appendChild(video);
  if (resizeObserver) resizeObserver.disconnect();
  resizeObserver = new ResizeObserver(() => stage && stage.resize(container.clientWidth, container.clientHeight));
  resizeObserver.observe(container);
  stage.resize(container.clientWidth, container.clientHeight);
}

window.mwPose = {
  available() {
    return !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);
  },

  async prepare() {
    dispose();
    const gen = generation;
    await Promise.all([loadLandmarker(), loadThree()]);
    const s = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'user' }, audio: false });
    if (gen !== generation) {
      s.getTracks().forEach((t) => t.stop()); // Screen wurde inzwischen verlassen
      throw new Error('abgebrochen');
    }
    stream = s;
    video = document.createElement('video');
    video.autoplay = true;
    video.muted = true;
    video.playsInline = true;
    // Kontrollbild: klein unten rechts, gespiegelt wie ein Spiegel (3a). Die Auswertung nutzt das ungespiegelte Bild.
    video.style.cssText =
      'position:absolute;right:10px;bottom:10px;width:24%;aspect-ratio:4/3;object-fit:cover;transform:scaleX(-1);' +
      'border-radius:10px;border:2px solid #fff;box-shadow:0 4px 14px rgba(30,40,50,.25);background:#2a2f36;pointer-events:none;';
    video.srcObject = stream;
    await video.play();
    if (gen !== generation) throw new Error('abgebrochen');
    live.filter = new M.OneEuro(33 * 3);
    stage = M.createStage(THREE);
    buildFigures();
    stage.figures.live.pose(M.restSkeleton(stage.figures.live.proportions));
    templateStart = performance.now();
    mount();
    raf = requestAnimationFrame(tick);
  },

  attach(el) {
    container = el;
    mount();
  },

  /** Darstellung der Puppe: { gender: 'm'|'w', mirror: bool, template: string|null } (3a). */
  configure(c) {
    const before = config.template;
    if (c.gender === 'm' || c.gender === 'w') config.gender = c.gender;
    if (typeof c.mirror === 'boolean') config.mirror = c.mirror;
    if (c.template !== undefined) config.template = c.template || null;
    if (config.template !== before) templateStart = performance.now();
    if (!M || !stage) return;
    const hadLive = stage.figures.live;
    buildFigures();
    if (stage.figures.live !== hadLive) {
      live.memory = {};
      stage.figures.live.pose(M.restSkeleton(stage.figures.live.proportions));
    }
  },

  /** Zustand für die Hinweise (3a): quality = ok | none | partial | dark, side = rechts | links | null. */
  status() {
    const now = performance.now();
    let quality = 'ok';
    if (!stage) quality = 'none';
    else if (live.brightness < DARK) quality = 'dark';
    else if (now - live.lastSeen > LOST_MS) quality = 'none';
    else if (!live.keyOk) quality = 'partial';
    return { quality, side: templateSide };
  },

  record(ms) {
    return new Promise((resolve, reject) => {
      const frames = [];
      const v = video;
      const result = () => ({ width: v ? v.videoWidth : 0, height: v ? v.videoHeight : 0, frames });
      if (!v || !landmarker) return resolve(result());
      if (loopError) return reject(loopError);
      let done = false;
      const end = (error) => {
        if (done) return;
        done = true;
        if (limit) clearTimeout(limit);
        recorder = null;
        if (error) reject(error);
        else resolve(result());
      };
      const limit = ms > 0 ? setTimeout(() => end(), ms) : null; // 0: läuft bis finish() oder dispose()
      recorder = { frames, last: -Infinity, end };
    });
  },

  finish() {
    if (recorder) recorder.end();
  },

  dispose,
};
