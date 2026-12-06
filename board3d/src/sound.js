// Sonidos sintetizados (sin archivos), estilo del prototipo.
let ctx = null;
let enabled = true;

export function setSound(on) { enabled = !!on; }

function beep(freq, dur, type, vol, when) {
  if (!enabled) return;
  try {
    if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
    if (ctx.state === 'suspended') ctx.resume();
    const t = ctx.currentTime + (when || 0);
    const o = ctx.createOscillator();
    const g = ctx.createGain();
    o.type = type || 'sine';
    o.frequency.setValueAtTime(freq, t);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol || 0.1, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g); g.connect(ctx.destination);
    o.start(t); o.stop(t + dur + 0.02);
  } catch (_) { /* sin audio */ }
}

export const sfx = {
  roll() { beep(300, 0.06, 'square', 0.05, 0); beep(380, 0.06, 'square', 0.05, 0.07); beep(340, 0.06, 'square', 0.05, 0.14); },
  land() { beep(180, 0.08, 'triangle', 0.08, 0); },
  step() { beep(520, 0.05, 'sine', 0.07, 0); },
  exit() { beep(660, 0.09, 'sine', 0.11, 0); beep(880, 0.1, 'sine', 0.09, 0.08); },
  capture() { beep(320, 0.12, 'sawtooth', 0.08, 0); beep(170, 0.16, 'sawtooth', 0.08, 0.09); },
  goal() { beep(587, 0.1, 'sine', 0.11, 0); beep(880, 0.12, 'sine', 0.11, 0.09); },
  win() { [523, 659, 784, 1046].forEach((f, i) => beep(f, 0.16, 'sine', 0.12, i * 0.13)); },
  select() { beep(740, 0.04, 'sine', 0.05, 0); },
};
