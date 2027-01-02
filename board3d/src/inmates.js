// Reos 3D de Poleana: personajes humanoides pequeños para las cárceles.
import * as THREE from 'three';

const SKIN = 0xd6a078;
const HAIR = 0x302016;
const CLOTH = 0xe7d8b8;
const METAL = 0x9aa2a8;

function material(color, roughness = 0.78, metalness = 0) {
  return new THREE.MeshStandardMaterial({ color, roughness, metalness });
}

const skinMat = material(SKIN);
const hairMat = material(HAIR);
const stripeMat = material(CLOTH);
const shoeMat = material(0x171717);
const eyeMat = material(0x17120f);
const cuffMat = material(METAL, 0.3, 0.75);

function sphere(radius, mat, segments = 12) {
  return new THREE.Mesh(new THREE.SphereGeometry(radius, segments, 10), mat);
}

function limb(length, radius, mat) {
  const mesh = new THREE.Mesh(
    new THREE.CylinderGeometry(radius * 0.82, radius, length, 8),
    mat,
  );
  mesh.position.y = -length * 0.5;
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  return mesh;
}

export function createInmate(color, number = 1, role = 'inmate') {
  const root = new THREE.Group();
  const uniform = material(role === 'police' ? 0x244b78 : color);
  const pantsMat = material(role === 'police' ? 0x202a36 : color);
  const outfitStyle = number % 2 === 0 ? 'stripes' : 'sweatshirt';
  const stripeEnabled = role !== 'police' && outfitStyle === 'stripes';
  const darkUniform = material(new THREE.Color(role === 'police' ? 0x172f4d : color).multiplyScalar(0.58));
  const torso = new THREE.Group();
  torso.position.y = 0.43;
  root.add(torso);

  // Pantalón y zapatos.
  const hips = new THREE.Mesh(new THREE.BoxGeometry(0.27, 0.18, 0.18), pantsMat);
  hips.position.y = 0.23;
  hips.castShadow = true;
  root.add(hips);
  const legs = [];
  for (const side of [-1, 1]) {
    const pivot = new THREE.Group();
    pivot.position.set(side * 0.075, 0.2, 0);
    const leg = limb(0.22, 0.055, pantsMat);
    pivot.add(leg);
    const shoe = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.055, 0.19), shoeMat);
    shoe.position.set(0, -0.22, 0.035);
    shoe.castShadow = true;
    pivot.add(shoe);
    root.add(pivot);
    legs.push(pivot);
  }

  // Torso a rayas: bandas visibles desde la cámara de juego.
  const body = new THREE.Mesh(new THREE.BoxGeometry(0.35, 0.37, 0.22), uniform);
  body.castShadow = true;
  body.receiveShadow = true;
  torso.add(body);
  // Sudadera: capucha y bolsillo frontal; uniforme alterno: franjas claras.
  if (outfitStyle === 'sweatshirt' && role !== 'police') {
    const hood = new THREE.Mesh(new THREE.TorusGeometry(0.09, 0.025, 7, 14), darkUniform);
    hood.position.set(0, 0.12, -0.105);
    hood.rotation.x = Math.PI / 2;
    torso.add(hood);
    const pocket = new THREE.Mesh(new THREE.BoxGeometry(0.17, 0.075, 0.012), darkUniform);
    pocket.position.set(0, -0.105, 0.115);
    torso.add(pocket);
  }
  for (let i = 0; stripeEnabled && i < 3; i++) {
    const stripe = new THREE.Mesh(
      new THREE.BoxGeometry(0.326, 0.045, 0.204),
      stripeMat,
    );
    stripe.position.y = -0.11 + i * 0.105;
    torso.add(stripe);
  }
  const numberPatch = new THREE.Mesh(
    new THREE.BoxGeometry(0.09, 0.075, 0.012),
    darkUniform,
  );
  numberPatch.position.set(0.09, -0.015, 0.108);
  torso.add(numberPatch);
  if (role === 'police') {
    const belt = new THREE.Mesh(new THREE.BoxGeometry(0.33, 0.055, 0.215), darkUniform);
    belt.position.y = -0.13;
    torso.add(belt);
    const badge = new THREE.Mesh(new THREE.CircleGeometry(0.045, 12), material(0xe3bd55, 0.3, 0.7));
    badge.position.set(-0.085, 0.075, 0.108);
    torso.add(badge);
  }

  // Brazos articulados y esposas pequeñas.
  const arms = [];
  for (const side of [-1, 1]) {
    const pivot = new THREE.Group();
    pivot.position.set(side * 0.19, 0.12, 0);
    const sleeve = limb(0.23, 0.047, uniform);
    pivot.add(sleeve);
    const cuff = new THREE.Mesh(new THREE.TorusGeometry(0.043, 0.009, 6, 12), cuffMat);
    cuff.rotation.x = Math.PI / 2;
    cuff.position.y = -0.19;
    pivot.add(cuff);
    const hand = sphere(0.048, skinMat, 10);
    hand.position.y = -0.24;
    pivot.add(hand);
    torso.add(pivot);
    arms.push(pivot);
  }

  // Cuello, cabeza y rasgos sencillos, legibles a escala pequeña.
  const neck = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.06, 0.09, 10), skinMat);
  neck.position.y = 0.19;
  torso.add(neck);
  const headPivot = new THREE.Group();
  headPivot.position.set(0, 0.31, 0.005);
  torso.add(headPivot);
  const head = sphere(0.145, skinMat, 16);
  head.scale.set(0.9, 1.08, 0.92);
  headPivot.add(head);
  const hair = new THREE.Mesh(new THREE.SphereGeometry(0.153, 14, 9, 0, Math.PI * 2, 0, Math.PI * 0.5), hairMat);
  hair.position.set(0, 0.055, -0.005);
  hair.rotation.x = -0.12;
  headPivot.add(hair);
  // Copete lateral voluminoso, inspirado en la referencia caricaturesca.
  const quiff = sphere(0.105, hairMat, 12);
  quiff.scale.set(1.35, 0.58, 0.9);
  quiff.position.set(0.055, 0.115, 0.055);
  headPivot.add(quiff);
  for (const side of [-1, 1]) {
    const eyeWhite = sphere(0.029, material(0xfff5e8), 10);
    eyeWhite.position.set(side * 0.05, 0.005, 0.119);
    headPivot.add(eyeWhite);
    const eye = sphere(0.018, eyeMat, 8);
    eye.position.set(side * 0.05, 0.005, 0.144);
    headPivot.add(eye);
    const brow = new THREE.Mesh(new THREE.BoxGeometry(0.075, 0.018, 0.025), hairMat);
    brow.position.set(side * 0.05, 0.052, 0.132);
    brow.rotation.z = side * -0.16;
    headPivot.add(brow);
  }
  const mouth = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.018, 0.018), material(0x301813));
  mouth.position.set(0, -0.075, 0.133);
  mouth.rotation.z = -0.08;
  headPivot.add(mouth);
  const nose = new THREE.Mesh(new THREE.ConeGeometry(0.022, 0.055, 6), skinMat);
  nose.rotation.x = Math.PI / 2;
  nose.position.set(0, -0.025, 0.14);
  headPivot.add(nose);

  // El número identifica a cada reo dentro de su cárcel.
  const idTag = new THREE.Mesh(
    new THREE.BoxGeometry(0.075, 0.055, 0.014),
    material(0xf0e6d1),
  );
  idTag.position.set(-0.095, -0.015, 0.11);
  torso.add(idTag);

  root.scale.setScalar(0.72);
  if (role === 'police') {
    const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.15, 0.075, 12), darkUniform);
    cap.position.set(0, 1.02, 0);
    root.add(cap);
    const brim = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.025, 0.12), darkUniform);
    brim.position.set(0, 0.99, 0.12);
    root.add(brim);
    // Baliza roja y azul montada sobre la gorra policial.
    const beaconBase = new THREE.Mesh(new THREE.BoxGeometry(0.105, 0.025, 0.07), material(0x111820, 0.35, 0.4));
    beaconBase.position.set(0, 1.065, 0);
    root.add(beaconBase);
    const redBeacon = new THREE.Mesh(new THREE.SphereGeometry(0.027, 10, 8), new THREE.MeshStandardMaterial({ color: 0xff1828, emissive: 0xff0010, emissiveIntensity: 2.2, roughness: 0.25 }));
    redBeacon.position.set(-0.027, 1.09, 0);
    root.add(redBeacon);
    const blueBeacon = new THREE.Mesh(new THREE.SphereGeometry(0.027, 10, 8), new THREE.MeshStandardMaterial({ color: 0x168cff, emissive: 0x006bff, emissiveIntensity: 2.2, roughness: 0.25 }));
    blueBeacon.position.set(0.027, 1.09, 0);
    root.add(blueBeacon);
    const redLight = new THREE.PointLight(0xff1828, 0.7, 1.1);
    redLight.position.copy(redBeacon.position);
    root.add(redLight);
    const blueLight = new THREE.PointLight(0x168cff, 0.7, 1.1);
    blueLight.position.copy(blueBeacon.position);
    root.add(blueLight);
  }
  root.userData.role = role;
  root.userData.animation = { torso, headPivot, arms, legs, phase: number * 1.7 };
  root.traverse((o) => {
    if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; }
  });
  return root;
}

export function animateInmate(inmate, time, mode = 'idle') {
  const a = inmate.userData.animation;
  if (!a) return;
  const t = time * 0.001 + a.phase;
  // Respiración, pequeños cambios de apoyo y mirada: movimiento continuo,
  // deliberadamente discreto para no distraer durante la partida.
  if (mode === 'signal') {
    // El delator levanta el brazo y hace señas a la patrulla.
    a.torso.position.y = 0.43;
    a.headPivot.rotation.y = Math.sin(t * 4) * 0.12;
    a.arms[0].rotation.x = -2.35;
    a.arms[0].rotation.z = 0.62;
    a.arms[1].rotation.x = 0.12;
    a.arms[1].rotation.z = -0.08;
    a.legs[0].rotation.x = 0;
    a.legs[1].rotation.x = 0;
    return;
  }
  if (mode === 'order') {
    // El policía señala el circuito y le ordena avanzar al reo elegido.
    a.torso.position.y = 0.43;
    a.headPivot.rotation.y = Math.sin(t * 2) * 0.05;
    a.arms[0].rotation.x = -1.45;
    a.arms[0].rotation.z = 0.95;
    a.arms[1].rotation.x = 0.08;
    a.arms[1].rotation.z = -0.08;
    a.legs[0].rotation.x = 0;
    a.legs[1].rotation.x = 0;
    return;
  }
  if (mode === 'cuff') {
    a.torso.position.y = 0.43;
    a.arms[0].rotation.x = -0.9;
    a.arms[1].rotation.x = -0.9;
    a.arms[0].rotation.z = 0.45;
    a.arms[1].rotation.z = -0.45;
    a.legs[0].rotation.x = 0;
    a.legs[1].rotation.x = 0;
    return;
  }
  if (mode === 'escorted') {
    const stride = 0.28;
    a.torso.position.y = 0.43 + Math.abs(Math.sin(t * 7)) * 0.018;
    a.arms[0].rotation.x = -2.0;
    a.arms[1].rotation.x = -2.0;
    a.arms[0].rotation.z = 0.2;
    a.arms[1].rotation.z = -0.2;
    a.legs[0].rotation.x = -Math.sin(t * 7) * stride;
    a.legs[1].rotation.x = Math.sin(t * 7) * stride;
    return;
  }
  if (mode === 'cheer') {
    a.torso.position.y = 0.43 + Math.abs(Math.sin(t * 8)) * 0.07;
    a.headPivot.rotation.y = Math.sin(t * 3) * 0.16;
    a.arms[0].rotation.x = -2.45 + Math.sin(t * 8) * 0.2;
    a.arms[1].rotation.x = -2.45 - Math.sin(t * 8) * 0.2;
    a.arms[0].rotation.z = 0.45;
    a.arms[1].rotation.z = -0.45;
    a.legs[0].rotation.x = Math.sin(t * 8) * 0.28;
    a.legs[1].rotation.x = -Math.sin(t * 8) * 0.28;
    return;
  }
  if (mode === 'arrest') {
    a.torso.position.y = 0.43;
    a.headPivot.rotation.y = Math.sin(t) * 0.08;
    a.arms[0].rotation.x = -2.15;
    a.arms[1].rotation.x = -2.15;
    a.arms[0].rotation.z = 0.35;
    a.arms[1].rotation.z = -0.35;
    a.legs[0].rotation.x = 0;
    a.legs[1].rotation.x = 0;
    return;
  }
  const moving = mode === 'run' || mode === 'walk';
  const speed = mode === 'run' ? 13 : mode === 'walk' ? 7 : 2.1;
  const stride = mode === 'run' ? 0.78 : mode === 'walk' ? 0.48 : 0.025;
  a.torso.position.y = 0.43 + (moving ? Math.abs(Math.sin(t * speed)) * stride * 0.08 : Math.sin(t * speed) * 0.012);
  a.headPivot.rotation.y = Math.sin(t * (moving ? 2 : 0.72)) * (moving ? 0.06 : 0.18);
  a.headPivot.rotation.x = Math.sin(t * 1.35) * 0.035;
  a.arms[0].rotation.x = moving ? Math.sin(t * speed) * stride : -0.08 + Math.sin(t * 1.7) * 0.055;
  a.arms[1].rotation.x = moving ? -Math.sin(t * speed) * stride : 0.08 - Math.sin(t * 1.7 + 0.8) * 0.055;
  a.arms[0].rotation.z = 0;
  a.arms[1].rotation.z = 0;
  a.legs[0].rotation.x = moving ? -Math.sin(t * speed) * stride : Math.sin(t * 0.9) * 0.025;
  a.legs[1].rotation.x = moving ? Math.sin(t * speed) * stride : -Math.sin(t * 0.9) * 0.025;
}
