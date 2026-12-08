// Dados 3D con física simple: caen sobre la bandeja del centro y
// terminan mostrando el valor que decidió el motor de Flutter.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { BOARD_TOP } from './board.js';

const S = 0.62; // lado del dado
const HALF = S / 2;
// Orden de caras de BoxGeometry: +x, -x, +y, -y, +z, -z
const FACE_VALUES = [3, 4, 1, 6, 2, 5];
const FACE_NORMALS = [
  new THREE.Vector3(1, 0, 0), new THREE.Vector3(-1, 0, 0),
  new THREE.Vector3(0, 1, 0), new THREE.Vector3(0, -1, 0),
  new THREE.Vector3(0, 0, 1), new THREE.Vector3(0, 0, -1),
];
const PIPS = {
  1: [[1, 1]], 2: [[0, 0], [2, 2]], 3: [[0, 0], [1, 1], [2, 2]],
  4: [[0, 0], [0, 2], [2, 0], [2, 2]], 5: [[0, 0], [0, 2], [1, 1], [2, 0], [2, 2]],
  6: [[0, 0], [0, 2], [1, 0], [1, 2], [2, 0], [2, 2]],
};

function faceTexture(v) {
  const c = document.createElement('canvas');
  c.width = c.height = 256;
  const g = c.getContext('2d');
  g.fillStyle = '#f6efe0';
  g.fillRect(0, 0, 256, 256);
  const grad = g.createRadialGradient(128, 128, 40, 128, 128, 190);
  grad.addColorStop(0, 'rgba(255,255,255,0)');
  grad.addColorStop(1, 'rgba(120,90,50,0.22)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 256, 256);
  for (const [cx, cy] of PIPS[v]) {
    const x = 64 + cx * 64; const y = 64 + cy * 64;
    g.beginPath();
    g.arc(x, y, v === 1 ? 30 : 22, 0, Math.PI * 2);
    g.fillStyle = v === 1 ? '#b3261e' : '#1a1008';
    g.fill();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

let materials = null;
function diceMaterials() {
  if (!materials) {
    materials = FACE_VALUES.map((v) => new THREE.MeshPhysicalMaterial({
      map: faceTexture(v), roughness: 0.32, clearcoat: 0.8, clearcoatRoughness: 0.2,
    }));
  }
  return materials;
}

export function createDice() {
  const geo = new RoundedBoxGeometry(S, S, S, 4, 0.09);
  return [0, 1].map(() => {
    const m = new THREE.Mesh(geo, diceMaterials());
    m.castShadow = true;
    m.receiveShadow = true;
    m.position.set(0, BOARD_TOP + HALF, 0);
    return m;
  });
}

// Orientación que deja [value] arriba, con giro [yaw].
export function orientationFor(value, yaw) {
  const idx = FACE_VALUES.indexOf(value);
  const q = new THREE.Quaternion().setFromUnitVectors(FACE_NORMALS[idx], new THREE.Vector3(0, 1, 0));
  const y = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw);
  return y.multiply(q);
}

// Precalcula la trayectoria (60 fps) de un dado lanzado desde [from].
function simulate(from, vel, spin, tray) {
  const frames = [];
  const p = from.clone();
  const v = vel.clone();
  const w = spin.clone();
  const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(Math.random() * 6, Math.random() * 6, Math.random() * 6));
  const floor = BOARD_TOP + HALF;
  const dt = 1 / 60;
  let bounces = 0;
  for (let i = 0; i < 72; i++) {
    v.y -= 22 * dt;
    p.addScaledVector(v, dt);
    if (p.y < floor) {
      p.y = floor;
      if (Math.abs(v.y) > 0.6) bounces++;
      v.y = -v.y * 0.42;
      v.x *= 0.7; v.z *= 0.7;
      w.multiplyScalar(0.68);
    }
    for (const ax of ['x', 'z']) {
      if (p[ax] > tray) { p[ax] = tray; v[ax] = -Math.abs(v[ax]) * 0.5; }
      if (p[ax] < -tray) { p[ax] = -tray; v[ax] = Math.abs(v[ax]) * 0.5; }
    }
    const len = w.length();
    if (len > 1e-4) {
      const dq = new THREE.Quaternion().setFromAxisAngle(w.clone().normalize(), len * dt);
      q.premultiply(dq);
    }
    frames.push({ p: p.clone(), q: q.clone() });
  }
  return { frames, bounces };
}

const ease = (t) => 1 - Math.pow(1 - t, 3);

// Lanza los dos dados desde el lado [theta] de la cámara.
export function rollDice(dice, values, theta, onLand) {
  const dirX = Math.sin(theta); const dirZ = Math.cos(theta);
  const sideX = Math.cos(theta); const sideZ = -Math.sin(theta);
  const sims = dice.map((d, i) => {
    const lane = i === 0 ? -0.55 : 0.55;
    const from = new THREE.Vector3(dirX * 3.2 + sideX * lane, BOARD_TOP + 2.6, dirZ * 4.5 + sideZ * lane);
    const vel = new THREE.Vector3(-dirX * (4.5 + Math.random() * 1.5), 1.5 + Math.random(), -dirZ * (4.5 + Math.random() * 1.5));
    vel.x += sideX * (Math.random() - 0.5) * 1.5;
    vel.z += sideZ * (Math.random() - 0.5) * 1.5;
    const spin = new THREE.Vector3((Math.random() - 0.5) * 30, (Math.random() - 0.5) * 20, (Math.random() - 0.5) * 30);
    const sim = simulate(from, vel, spin, 0.85);
    const end = new THREE.Vector3(sideX * lane * 0.62, BOARD_TOP + HALF, sideZ * lane * 0.62);
    const yaw = theta + (Math.random() - 0.5) * 0.5;
    return { ...sim, end, target: orientationFor(values[i], yaw) };
  });
  const total = sims[0].frames.length;
  const blendFrom = Math.floor(total * 0.62);
  let landed = false;
  return new Promise((resolve) => {
    const t0 = performance.now();
    function tick() {
      const f = Math.min(total - 1, Math.floor(((performance.now() - t0) / 1000) * 60));
      dice.forEach((d, i) => {
        const s = sims[i];
        const fr = s.frames[f];
        d.position.copy(fr.p);
        d.quaternion.copy(fr.q);
        if (f >= blendFrom) {
          const t = ease((f - blendFrom) / (total - 1 - blendFrom));
          d.quaternion.slerp(s.target, t);
          d.position.lerp(s.end, t);
          d.position.y = Math.max(d.position.y, BOARD_TOP + HALF);
        }
      });
      if (!landed && f > 18) { landed = true; if (onLand) onLand(); }
      if (f < total - 1) requestAnimationFrame(tick);
      else {
        dice.forEach((d, i) => { d.quaternion.copy(sims[i].target); d.position.copy(sims[i].end); });
        resolve();
      }
    }
    requestAnimationFrame(tick);
  });
}
