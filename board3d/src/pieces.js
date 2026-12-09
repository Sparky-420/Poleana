// Poleana 3D — personajes humanos articulados y diferenciados.
import * as THREE from 'three';
import { COLOR_HEX } from './geometry.js';

export const CHARACTER_ROSTER = {
  blue: [
    { name: 'El Doc', trait: 'glasses', hair: 0x30251f, skin: 0xb97954, build: 1.02 },
    { name: 'El Toro', trait: 'stocky', hair: 0x211b18, skin: 0x9b6549, build: 1.16 },
    { name: 'El Veloz', trait: 'bandana', hair: 0x3a241b, skin: 0xd19a70, build: 0.91 },
    { name: 'El Lobo', trait: 'beard', hair: 0x171615, skin: 0xb77c59, build: 1.04 },
  ],
  green: [
    { name: 'El Ingeniero', trait: 'glasses', hair: 0x51402d, skin: 0xc58d69, build: 1.0 },
    { name: 'El Sombra', trait: 'hood', hair: 0x17191b, skin: 0x986448, build: 0.98 },
    { name: 'El Nómada', trait: 'bandana', hair: 0x6b432b, skin: 0xd3a17b, build: 1.08 },
    { name: 'El Árbitro', trait: 'beard', hair: 0x30231c, skin: 0xb77c5b, build: 1.02 },
  ],
  red: [
    { name: 'El Chato', trait: 'stocky', hair: 0x241b18, skin: 0xc18b69, build: 1.12 },
    { name: 'El Brutal', trait: 'beard', hair: 0x171412, skin: 0x986044, build: 1.18 },
    { name: 'El Zorro', trait: 'scar', hair: 0x4b3022, skin: 0xd3a078, build: 0.94 },
    { name: 'El Táctico', trait: 'glasses', hair: 0x30251f, skin: 0xb77c5b, build: 1.0 },
  ],
  yellow: [
    { name: 'El Flaco', trait: 'slim', hair: 0x4a3020, skin: 0xd2a17c, build: 0.88 },
    { name: 'El Memín', trait: 'bandana', hair: 0x171513, skin: 0x986044, build: 1.0 },
    { name: 'El Grillo', trait: 'scar', hair: 0x39271e, skin: 0xc58d69, build: 0.92 },
    { name: 'El Juez', trait: 'beard', hair: 0x51402d, skin: 0xb77c5b, build: 1.08 },
  ],
};

const mat = (color, roughness=0.82, metalness=0) =>
  new THREE.MeshStandardMaterial({ color, roughness, metalness });
const dark = mat(0x17202a);
const ivory = mat(0xe8e1d5);
const gold = mat(0xd6ad55, 0.42, 0.55);
const eyeMat = new THREE.MeshBasicMaterial({ color: 0x171313 });
const mouthMat = mat(0x512d29);

function mesh(parent, geometry, material, position, rotation) {
  const item = new THREE.Mesh(geometry, material);
  item.position.set(...position);
  if (rotation) item.rotation.set(...rotation);
  item.castShadow = true;
  item.receiveShadow = true;
  parent.add(item);
  return item;
}
const capsule = (r, len) => new THREE.CapsuleGeometry(r, len, 4, 8);
const sphere = (r, w=16, h=12) => new THREE.SphereGeometry(r, w, h);

function pivot(parent, position) {
  const g = new THREE.Group();
  g.position.set(...position);
  parent.add(g);
  return g;
}
function addFace(root, profile, head, skin) {
  mesh(head, sphere(0.165, 20, 16), skin, [0,0,0]);
  mesh(head, sphere(0.045), skin, [-0.16,-0.015,0]);
  mesh(head, sphere(0.045), skin, [0.16,-0.015,0]);
  mesh(head, sphere(0.021,12,10), eyeMat, [-0.062,0.018,0.145]);
  mesh(head, sphere(0.021,12,10), eyeMat, [0.062,0.018,0.145]);
  mesh(head, new THREE.BoxGeometry(0.075,0.012,0.012), mouthMat, [0,-0.075,0.151]);
  mesh(head, sphere(0.024), skin, [0,-0.025,0.15]);
  const hair = mat(profile.hair);
  mesh(head, new THREE.SphereGeometry(0.17,18,12,0,Math.PI*2,0,Math.PI*0.48), hair, [0,0.045,-0.012]);
  if (profile.trait === 'glasses') {
    const frame = mat(0x252a30,0.35,0.45);
    for (const x of [-0.06,0.06]) {
      const lens = mesh(head,new THREE.TorusGeometry(0.045,0.007,6,16),frame,[x,0.02,0.151]);
      lens.scale.set(1,0.78,1);
    }
    mesh(head,new THREE.BoxGeometry(0.035,0.008,0.008),frame,[0,0.02,0.151]);
  }
  if (profile.trait === 'beard') {
    mesh(head,new THREE.SphereGeometry(0.105,14,10,0,Math.PI*2,0,Math.PI*0.42),hair,[0,-0.09,0.055]);
  }
  if (profile.trait === 'scar') {
    mesh(head,new THREE.BoxGeometry(0.008,0.075,0.008),mat(0x8b4438),[0.105,0.035,0.151],[0,0,-0.35]);
  }
  if (profile.trait === 'bandana' || profile.trait === 'hood') {
    const cloth = mat(profile.trait === 'hood' ? 0x20252b : 0xd4c7a8);
    mesh(head,new THREE.TorusGeometry(0.166,0.025,6,20),cloth,[0,0.055,0]).rotation.x=Math.PI/2;
    if (profile.trait === 'hood') mesh(head,sphere(0.18,18,12),cloth,[0,0.055,-0.055]);
  }
  return head;
}

export function createPiece(color, id=0) {
  const profiles = CHARACTER_ROSTER[color] || CHARACTER_ROSTER.red;
  const profile = profiles[((id % 4) + 4) % 4];
  const uniform = mat(COLOR_HEX[color] ?? 0x9b3333);
  const skin = mat(profile.skin);
  const root = new THREE.Group();
  const body = pivot(root,[0,0.76,0]);
  const scale = profile.build;
  mesh(body,capsule(0.205*scale,0.31),uniform,[0,0,0]);
  // Franjas horizontales visibles del uniforme de reo.
  for (const y of [-0.12,0.02,0.16]) {
    const band = mesh(body,new THREE.TorusGeometry(0.195*scale,0.018,6,24),ivory,[0,y,0]);
    band.rotation.x=Math.PI/2;
  }
  mesh(body,new THREE.BoxGeometry(0.16,0.09,0.025),dark,[0,-0.12,0.19]);
  // Cuello y cabeza con pivote propio.
  mesh(body,capsule(0.055,0.06),skin,[0,0.245,0]);
  const head = pivot(body,[0,0.34,0]);
  addFace(root,profile,head,skin);
  // Brazos articulados en hombro, codo y muñeca.
  const arms = [];
  for (const side of [-1,1]) {
    const shoulder = pivot(body,[side*0.235,0.13,0]);
    mesh(shoulder,sphere(0.078),uniform,[0,0,0]);
    mesh(shoulder,capsule(0.065,0.17),uniform,[0,-0.12,0]);
    const elbow = pivot(shoulder,[0,-0.22,0]);
    mesh(elbow,capsule(0.057,0.16),uniform,[0,-0.105,0]);
    const wrist = pivot(elbow,[0,-0.2,0]);
    mesh(wrist,sphere(0.058),skin,[0,-0.025,0.015]);
    arms.push({ shoulder, elbow, wrist, side });
  }
  // Piernas articuladas independientes.
  const legs = [];
  for (const side of [-1,1]) {
    const hip = pivot(root,[side*0.105,0.48,0]);
    mesh(hip,capsule(0.075,0.19),uniform,[0,-0.13,0]);
    const knee = pivot(hip,[0,-0.25,0]);
    mesh(knee,capsule(0.067,0.17),uniform,[0,-0.105,0]);
    mesh(knee,new THREE.BoxGeometry(0.15,0.075,0.25),dark,[0,-0.22,0.055]);
    legs.push({ hip, knee, side });
  }
  const base = mesh(root,new THREE.CylinderGeometry(0.23,0.25,0.045,24),
    mat(COLOR_HEX[color] ?? 0x9b3333),[0,0.025,0]);
  base.castShadow = true;
  root.userData = {
    color, characterId: id, characterName: profile.name, trait: profile.trait,
    height: 1.48, body, head, arms, legs, base, uniform,
    bodyMaterial: uniform, phase: id*1.37 + (color==='red'?0:color==='blue'?1:color==='green'?2:3)*0.7,
  };
  root.scale.setScalar(1);
  return root;
}

export function createPolice() {
  const root = new THREE.Group();
  const uniform = mat(0x172b45);
  const skin = mat(0xb77c59);
  const body = pivot(root,[0,0.76,0]);
  mesh(body,capsule(0.21,0.33),uniform,[0,0,0]);
  mesh(body,new THREE.BoxGeometry(0.14,0.09,0.025),gold,[0,0.02,0.2]);
  mesh(body,new THREE.TorusGeometry(0.205,0.022,6,24),dark,[0,-0.17,0]).rotation.x=Math.PI/2;
  const head = pivot(body,[0,0.34,0]);
  mesh(head,sphere(0.165,20,16),skin,[0,0,0]);
  mesh(head,sphere(0.17,18,12,0,Math.PI*2,0,Math.PI*0.48),dark,[0,0.045,-0.012]);
  mesh(head,new THREE.CylinderGeometry(0.19,0.19,0.055,20),dark,[0,0.13,0]);
  mesh(head,new THREE.CylinderGeometry(0.14,0.16,0.1,20),dark,[0,0.2,0]);
  const arms = [];
  for (const side of [-1,1]) {
    const shoulder=pivot(body,[side*0.24,0.12,0]);
    mesh(shoulder,capsule(0.065,0.3),uniform,[0,-0.12,0]);
    arms.push({shoulder,side});
  }
  const legs=[];
  for(const side of [-1,1]){
    const hip=pivot(root,[side*0.105,0.48,0]);
    mesh(hip,capsule(0.075,0.35),uniform,[0,-0.18,0]);
    mesh(hip,new THREE.BoxGeometry(0.15,0.075,0.25),dark,[0,-0.38,0.055]);
    legs.push({hip,side});
  }
  root.userData={body,head,arms,legs,height:1.48,police:true,bodyMaterial:uniform,phase:0};
  return root;
}

// Actualiza respiración, mirada, postura y ciclo de marcha. locomotion=0..1.
export function animateCharacter(character, timeSeconds, locomotion=0, celebrate=false) {
  const d=character && character.userData;
  if(!d || !d.body) return;
  const t=timeSeconds + (d.phase || 0);
  const walk=locomotion > 0 ? Math.sin(t*12) : 0;
  d.body.scale.y=1 + Math.sin(t*2.1)*0.012;
  d.body.rotation.z=Math.sin(t*1.15)*0.012;
  d.head.rotation.y=Math.sin(t*0.8)*0.07;
  d.head.rotation.z=Math.sin(t*1.4)*0.025;
  if(d.arms) d.arms.forEach((a,i)=>{
    const sign=a.side || (i===0?-1:1);
    a.shoulder.rotation.x=walk*0.48*sign + Math.sin(t*1.7+i)*0.045;
    a.shoulder.rotation.z=-sign*0.12 + (celebrate ? -sign*0.75 : 0);
    if(a.elbow) a.elbow.rotation.x=0.12 + Math.max(0,walk)*0.2;
    if(a.wrist) a.wrist.rotation.x=Math.sin(t*2.8+i)*0.12;
  });
  if(d.legs) d.legs.forEach((leg,i)=>{
    const sign=leg.side || (i===0?-1:1);
    leg.hip.rotation.x=walk*0.52*sign;
    if(leg.knee) leg.knee.rotation.x=Math.max(0,walk*sign)*0.55;
  });
  if(celebrate) {
    d.body.rotation.z=Math.sin(t*8)*0.08;
    d.head.rotation.z=Math.sin(t*6)*0.1;
  }
}
export const PIECE_HEIGHT = { pawn: 1.48, rook: 1.48, bishop: 1.48, knight: 1.48 };
