// Los 16 reos oficiales de Poleana. El orden corresponde a las cuatro piezas de cada jugador.
import * as THREE from 'three';
import { COLOR_HEX } from './geometry.js';

export const CHARACTER_ROSTER = {
  blue: [
    { code: 'A1', name: 'El Doc', trait: 'analitico', hair: 0x34251f, accessory: 0xd9c6a0 },
    { code: 'A2', name: 'El Toro', trait: 'robusto', hair: 0x201a18, accessory: 0xb9c4d0 },
    { code: 'A3', name: 'El Veloz', trait: 'agil', hair: 0x69452d, accessory: 0xe4c46b },
    { code: 'A4', name: 'El Lobo', trait: 'vigilante', hair: 0x292b30, accessory: 0x9da9b5 },
  ],
  green: [
    { code: 'V1', name: 'El Ingeniero', trait: 'preciso', hair: 0x3b3029, accessory: 0xc8b48a },
    { code: 'V2', name: 'El Sombra', trait: 'sigiloso', hair: 0x17191d, accessory: 0x8e9a91 },
    { code: 'V3', name: 'El Nómada', trait: 'inquieto', hair: 0x765039, accessory: 0xd5ad72 },
    { code: 'V4', name: 'El Árbitro', trait: 'sereno', hair: 0x51443c, accessory: 0xb6b1a5 },
  ],
  red: [
    { code: 'R1', name: 'El Chato', trait: 'desenvuelto', hair: 0x3c2922, accessory: 0xc49b82 },
    { code: 'R2', name: 'El Brutal', trait: 'contundente', hair: 0x171717, accessory: 0xaaa5a0 },
    { code: 'R3', name: 'El Zorro', trait: 'astuto', hair: 0x75462b, accessory: 0xd5b36c },
    { code: 'R4', name: 'El Táctico', trait: 'calculador', hair: 0x282d36, accessory: 0x9eaec2 },
  ],
  yellow: [
    { code: 'Y1', name: 'El Flaco', trait: 'ligero', hair: 0x4b3328, accessory: 0xd7c7a2 },
    { code: 'Y2', name: 'El Memín', trait: 'expresivo', hair: 0x211b18, accessory: 0xb9a18b },
    { code: 'Y3', name: 'El Grillo', trait: 'nervioso', hair: 0x69432e, accessory: 0xc9d08b },
    { code: 'Y4', name: 'El Juez', trait: 'imponente', hair: 0x393939, accessory: 0xb8b8b8 },
  ],
};

const skin = new THREE.MeshStandardMaterial({ color: 0xd9a982, roughness: 0.86 });
const dark = new THREE.MeshStandardMaterial({ color: 0x18212b, roughness: 0.78 });
const stripe = new THREE.MeshStandardMaterial({ color: 0xe7e2d6, roughness: 0.9 });
const eye = new THREE.MeshBasicMaterial({ color: 0x111820 });
const gold = new THREE.MeshStandardMaterial({ color: 0xe6bd62, metalness: 0.65, roughness: 0.35 });

function part(group, geometry, material, x, y, z, rx=0, ry=0, rz=0) {
  const m = new THREE.Mesh(geometry, material);
  m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
  m.castShadow = true; m.receiveShadow = true; group.add(m);
  return m;
}
function capsule(radius, length) { return new THREE.CapsuleGeometry(radius, length, 4, 8); }

function makePerson(uniformColor, police=false, profile={}) {
  const root = new THREE.Group();
  const uniform = new THREE.MeshStandardMaterial({ color: uniformColor, roughness: 0.74, metalness: 0.02, emissive: 0x000000 });
  const hair = new THREE.MeshStandardMaterial({ color: profile.hair ?? 0x382a24, roughness: 1 });
  const accent = new THREE.MeshStandardMaterial({ color: profile.accessory ?? 0xc6b18b, roughness: 0.8 });
  const bodyScale = profile.trait === 'robusto' || profile.trait === 'imponente' ? 1.08 :
    profile.trait === 'ligero' || profile.trait === 'agil' ? 0.94 : 1;
  root.scale.set(bodyScale, profile.trait === 'ligero' ? 1.04 : 1, bodyScale);

  // Piernas, zapatos y torso.
  part(root, new THREE.BoxGeometry(0.19,0.12,0.31), dark, -0.13,0.12,0.035);
  part(root, new THREE.BoxGeometry(0.19,0.12,0.31), dark, 0.13,0.12,0.035);
  part(root, capsule(0.095,0.25), dark, -0.13,0.34,0);
  part(root, capsule(0.095,0.25), dark, 0.13,0.34,0);
  part(root, capsule(0.22,0.34), uniform, 0,0.72,0);
  if (!police) {
    for (const y of [0.62,0.77,0.91]) {
      const band = part(root,new THREE.TorusGeometry(0.205,0.022,6,24),stripe,0,y,0);
      band.rotation.x = Math.PI/2;
    }
  } else {
    part(root,new THREE.BoxGeometry(0.13,0.09,0.025),gold,0.04,0.78,0.205);
    part(root,new THREE.TorusGeometry(0.205,0.025,6,24),dark,0,0.56,0).rotation.x = Math.PI/2;
  }

  // Brazos, manos y pivotes identificables para animación.
  const leftShoulder = new THREE.Group(); leftShoulder.position.set(-0.22,0.88,0);
  const rightShoulder = new THREE.Group(); rightShoulder.position.set(0.22,0.88,0);
  root.add(leftShoulder,rightShoulder);
  part(leftShoulder,capsule(0.075,0.28),uniform,-0.07,-0.15,0,0,0,-0.28);
  part(rightShoulder,capsule(0.075,0.28),uniform,0.07,-0.15,0,0,0,0.28);
  part(leftShoulder,new THREE.SphereGeometry(0.075,12,10),skin,-0.12,-0.37,0.02);
  part(rightShoulder,new THREE.SphereGeometry(0.075,12,10),skin,0.12,-0.37,0.02);

  // Cabeza y rasgos individuales.
  const headScale = profile.trait === 'expresivo' ? 1.08 : 1;
  const head = new THREE.Group(); head.position.set(0,1.13,0); head.scale.setScalar(headScale); root.add(head);
  part(head,new THREE.SphereGeometry(0.17,20,16),skin,0,0,0);
  part(head,new THREE.SphereGeometry(0.045,12,10),skin,-0.17,0,0);
  part(head,new THREE.SphereGeometry(0.045,12,10),skin,0.17,0,0);
  part(head,new THREE.SphereGeometry(0.025,10,8),eye,-0.065,0.02,0.15);
  part(head,new THREE.SphereGeometry(0.025,10,8),eye,0.065,0.02,0.15);
  part(head,new THREE.SphereGeometry(0.028,10,8),skin,0,-0.025,0.16);
  part(head,new THREE.SphereGeometry(0.174,18,10,0,Math.PI*2,0,Math.PI*0.48),police?dark:hair,0,0.05,-0.005);

  if (profile.trait === 'analitico' || profile.trait === 'preciso' || profile.trait === 'calculador') {
    part(head,new THREE.BoxGeometry(0.36,0.035,0.035),accent,0,0.055,0.17);
    part(head,new THREE.BoxGeometry(0.13,0.09,0.025),accent,0,0.12,0.16);
  }
  if (profile.trait === 'contundente' || profile.trait === 'imponente' || profile.trait === 'astuto') {
    part(head,new THREE.SphereGeometry(0.075,12,8),hair,0,-0.105,0.145);
  }
  if (police) {
    part(root,new THREE.CylinderGeometry(0.19,0.19,0.07,20),dark,0,1.31,0);
    part(root,new THREE.CylinderGeometry(0.13,0.16,0.12,20),dark,0,1.38,0);
    part(root,new THREE.CircleGeometry(0.055,16),gold,0,1.39,0.14,-0.2);
  } else {
    const band = part(root,new THREE.TorusGeometry(0.174,0.025,6,20),accent,0,1.24,0);
    band.rotation.x = Math.PI/2;
  }

  const base = new THREE.Mesh(new THREE.CylinderGeometry(0.26,0.29,0.055,28),
    new THREE.MeshStandardMaterial({color:police?0x26364a:uniformColor,roughness:0.8}));
  base.position.y = 0.035; base.castShadow = true; root.add(base);
  root.userData.body = uniform;
  root.userData.height = 1.48 * bodyScale;
  root.userData.leftArm = leftShoulder;
  root.userData.rightArm = rightShoulder;
  root.userData.head = head;
  root.userData.profile = profile.trait || 'standard';
  return root;
}

export function createPiece(color, id=0) {
  const roster = CHARACTER_ROSTER[color] || CHARACTER_ROSTER.red;
  const profile = roster[((id % 4) + 4) % 4];
  const root = makePerson(COLOR_HEX[color], false, profile);
  root.userData.color = color;
  root.userData.characterId = id;
  root.userData.code = profile.code;
  root.userData.characterName = profile.name;
  root.userData.trait = profile.trait;
  return root;
}
export function createPolice() { return makePerson(0x182d49,true); }
export const PIECE_HEIGHT = { pawn: 1.48, rook: 1.48, bishop: 1.48, knight: 1.48 };
