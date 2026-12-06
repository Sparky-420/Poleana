// Fichas 3D: piezas de ajedrez torneadas teñidas del color del jugador.
import * as THREE from 'three';
import { COLOR_HEX, PIECE_TYPE } from './geometry.js';

const SEG = 40;
const cache = {};

function lathe(points) {
  return new THREE.LatheGeometry(points.map(([r, y]) => new THREE.Vector2(r, y)), SEG);
}

// Peana común (y hasta ~0.16).
const BASE = [[0, 0], [0.34, 0], [0.35, 0.03], [0.34, 0.07], [0.3, 0.09], [0.3, 0.12], [0.26, 0.15]];

function partsFor(type) {
  if (cache[type]) return cache[type];
  const parts = [];
  if (type === 'pawn') {
    parts.push({ g: lathe([...BASE, [0.2, 0.2], [0.13, 0.38], [0.11, 0.46], [0.19, 0.5], [0.19, 0.53], [0.09, 0.56], [0, 0.56]]) });
    parts.push({ g: new THREE.SphereGeometry(0.15, 32, 24), y: 0.68 });
  } else if (type === 'rook') {
    parts.push({ g: lathe([...BASE, [0.22, 0.2], [0.18, 0.28], [0.17, 0.58], [0.22, 0.62], [0.24, 0.66], [0.24, 0.76], [0.17, 0.76], [0.17, 0.72], [0, 0.72]]) });
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2;
      const b = new THREE.BoxGeometry(0.1, 0.1, 0.07);
      b.rotateY(-a);
      b.translate(Math.cos(a) * 0.205, 0.8, Math.sin(a) * 0.205);
      parts.push({ g: b });
    }
  } else if (type === 'bishop') {
    parts.push({ g: lathe([...BASE, [0.2, 0.2], [0.12, 0.42], [0.1, 0.56], [0.18, 0.6], [0.18, 0.63], [0.08, 0.66], [0, 0.66]]) });
    const mitre = new THREE.SphereGeometry(0.15, 32, 24);
    mitre.scale(1, 1.45, 1);
    parts.push({ g: mitre, y: 0.84 });
    parts.push({ g: new THREE.SphereGeometry(0.05, 16, 12), y: 1.07 });
    parts.push({ g: new THREE.BoxGeometry(0.34, 0.035, 0.05), y: 0.9, rz: -0.7, dark: true });
  } else {
    parts.push({ g: lathe([...BASE, [0.22, 0.2], [0.2, 0.26], [0.22, 0.3], [0, 0.3]]) });
    const s = new THREE.Shape();
    const pts = [
      [-0.17, 0], [0.19, 0], [0.16, 0.12], [0.09, 0.22], [0.2, 0.3], [0.28, 0.38], [0.28, 0.45],
      [0.2, 0.48], [0.07, 0.45], [0.05, 0.53], [0.0, 0.6], [-0.04, 0.53], [-0.12, 0.5],
      [-0.2, 0.36], [-0.21, 0.18],
    ];
    s.moveTo(pts[0][0], pts[0][1]);
    pts.slice(1).forEach(([x, y]) => s.lineTo(x, y));
    s.closePath();
    const head = new THREE.ExtrudeGeometry(s, {
      depth: 0.16, bevelEnabled: true, bevelThickness: 0.035, bevelSize: 0.03, bevelSegments: 4, curveSegments: 6,
    });
    head.translate(0, 0, -0.08);
    head.rotateY(-Math.PI / 2); // el hocico mira hacia +z local
    parts.push({ g: head, y: 0.27 });
    parts.push({ g: new THREE.SphereGeometry(0.035, 12, 8), y: 0.71, x: 0.105, z: 0.1, dark: true });
    parts.push({ g: new THREE.SphereGeometry(0.035, 12, 8), y: 0.71, x: -0.105, z: 0.1, dark: true });
  }
  cache[type] = parts;
  return parts;
}

export const PIECE_HEIGHT = { pawn: 0.83, rook: 0.85, bishop: 1.12, knight: 0.82 };

const goldMat = new THREE.MeshStandardMaterial({ color: 0xd8b25c, metalness: 0.85, roughness: 0.28 });
const darkMat = new THREE.MeshStandardMaterial({ color: 0x1a1008, roughness: 0.5 });
const ringGeo = new THREE.TorusGeometry(0.305, 0.022, 10, 48);
ringGeo.rotateX(Math.PI / 2);

export function createPiece(color) {
  const type = PIECE_TYPE[color];
  const group = new THREE.Group();
  const body = new THREE.MeshPhysicalMaterial({
    color: COLOR_HEX[color], roughness: 0.3, metalness: 0.05,
    clearcoat: 1, clearcoatRoughness: 0.12, emissive: 0x000000,
  });
  for (const p of partsFor(type)) {
    const m = new THREE.Mesh(p.g, p.dark ? darkMat : body);
    m.position.set(p.x || 0, p.y || 0, p.z || 0);
    if (p.rz) m.rotation.z = p.rz;
    m.castShadow = true;
    m.receiveShadow = true;
    group.add(m);
  }
  const ring = new THREE.Mesh(ringGeo, goldMat);
  ring.position.y = 0.11;
  ring.castShadow = true;
  group.add(ring);
  group.userData.body = body;
  group.userData.height = PIECE_HEIGHT[type];
  return group;
}
