// Haltungserkennung im Browser (specs/08-bewegungsfeedback.md, Abschnitt 3).
// Läuft nur auf dem Gerät. Bündel, WASM und Modell kommen aus ./vendor/ (tools/fetch_mediapipe.sh), nie von einem CDN.
// Bilder werden nicht gespeichert; Körperpunkte gehen nur an den Dart-Code der App.

const vendor = new URL('vendor/', import.meta.url).href;
const FRAME_MS = 100; // etwa 10 Bilder pro Sekunde

let landmarker = null; // wird einmal geladen und wiederverwendet
let stream = null;
let video = null;
let stopRecording = null;
let generation = 0; // erhöht bei jedem dispose; ein noch laufendes prepare gibt die Kamera dann selbst wieder frei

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

function dispose() {
  generation++;
  if (stopRecording) stopRecording();
  if (stream) stream.getTracks().forEach((t) => t.stop());
  stream = null;
  if (video) {
    video.srcObject = null;
    video.remove();
  }
  video = null;
}

window.mwPose = {
  available() {
    return !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);
  },

  async prepare() {
    dispose();
    const gen = generation;
    await loadLandmarker();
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
    // Vorschau gespiegelt wie ein Spiegel; die Auswertung nutzt das ungespiegelte Bild.
    video.style.cssText = 'width:100%;height:100%;object-fit:cover;transform:scaleX(-1);';
    video.srcObject = stream;
    await video.play();
    if (gen !== generation) throw new Error('abgebrochen');
  },

  attach(container) {
    if (video && container) {
      container.style.cssText = 'width:100%;height:100%;';
      container.appendChild(video);
    }
  },

  record(ms) {
    return new Promise((resolve, reject) => {
      const frames = [];
      const v = video;
      const result = () => ({ width: v ? v.videoWidth : 0, height: v ? v.videoHeight : 0, frames });
      if (!v || !landmarker) return resolve(result());
      let timer = null;
      let done = false;
      const end = (error) => {
        if (done) return;
        done = true;
        clearTimeout(timer);
        clearTimeout(limit);
        stopRecording = null;
        if (error) reject(error);
        else resolve(result());
      };
      stopRecording = () => end();
      const limit = setTimeout(() => end(), ms);
      let last = -1;
      const tick = () => {
        if (done) return;
        try {
          detectOnce();
        } catch (e) {
          return end(e); // Haltungserkennung im Browser fehlgeschlagen: kein Ergebnis, nie raten
        }
        timer = setTimeout(tick, FRAME_MS);
      };
      const detectOnce = () => {
        if (v.readyState >= 2) {
          const now = performance.now();
          if (now > last) {
            last = now;
            const r = landmarker.detectForVideo(v, now);
            const pose = r.landmarks && r.landmarks[0];
            if (pose) {
              const flat = new Float64Array(pose.length * 3);
              pose.forEach((p, i) => {
                flat[i * 3] = p.x;
                flat[i * 3 + 1] = p.y;
                flat[i * 3 + 2] = p.visibility ?? 0;
              });
              frames.push(flat);
            }
          }
        }
      };
      tick();
    });
  },

  finish() {
    if (stopRecording) stopRecording();
  },

  dispose,
};
