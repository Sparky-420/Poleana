// Personajes 3D individuales de Poleana.
// Cuatro identidades por equipo: uniforme a rayas, chaqueta y rasgos propios.
// Modelado procedural para que cada reo pueda caminar, girar, ser seleccionado
// y participar en las animaciones sin depender de sprites planos.
import * as THREE from 'three';
import { COLOR_HEX } from './geometry.js';

const skin = new THREE.MeshStandardMaterial({ color: 0xd9a982, roughness: 0.86 });
const stripe = new THREE.MeshStandardMaterial({ color: 0xe7e2d6, roughness: 0.9 });
const eye = new THREE.MeshBasicMaterial({ color: 0x111820 });
const gold = new THREE.MeshStandardMaterial({ color: 0xe6bd62, metalness: 0.65, roughness: 0.35 });
const shoe = new THREE.MeshStandardMaterial({ color: 0x171b22, roughness: 0.82 });

function part(group, geometry, material, x, y, z, rx=0, ry=0, rz=0) {
  const mesh = new THREE.Mesh(geometry, material);
  mesh.position.set(x,y,z);
  mesh.rotation.set(rx,ry,rz);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  group.add(mesh);
  return mesh;
}
function capsule(radius,length) { return new THREE.CapsuleGeometry(radius,length,5,10); }

function makePerson(uniformColor, variant=0, police=false) {
  const root = new THREE.Group();
  const color = new THREE.Color(uniformColor);
  const jacketColor = color.clone().multiplyScalar([0.72,0.58,0.82,0.66][variant % 4]);
  const pantsColor = new THREE.Color(0x242a32).lerp(color, 0.13);
  const jacket = new THREE.MeshStandardMaterial({ color:jacketColor, roughness:0.78 });
  const pants = new THREE.MeshStandardMaterial({ color:pantsColor, roughness:0.88 });
  const hair = new THREE.MeshStandardMaterial({ color:[0x211a17,0x38251c,0x111315,0x59402d][variant%4], roughness:0.98 });
  const beard = new THREE.MeshStandardMaterial({ color:[0x171412,0x4a3328,0x171717,0x76553d][variant%4], roughness:1 });
  const uniform = new THREE.MeshStandardMaterial({ color:uniformColor, roughness:0.82 });
  const dark = new THREE.MeshStandardMaterial({ color:0x18212b, roughness:0.78 });

  // Calzado, pantalón y piernas articulables.
  part(root,new THREE.BoxGeometry(0.2,0.12,0.32),shoe,-0.13,0.12,0.04);
  part(root,new THREE.BoxGeometry(0.2,0.12,0.32),shoe,0.13,0.12,0.04);
  const leftLeg = part(root,capsule(0.095,0.27),pants,-0.13,0.35,0);
  const rightLeg = part(root,capsule(0.095,0.27),pants,0.13,0.35,0);

  // Camiseta a rayas: las bandas rodean el torso y se leen desde la cámara.
  part(root,capsule(0.22,0.36),uniform,0,0.77,0);
  for (const y of [0.63,0.77,0.91]) {
    const band = part(root,new THREE.TorusGeometry(0.205,0.027,8,28),stripe,0,y,0);
    band.rotation.x = Math.PI/2;
  }
  // Chaqueta abierta, como en las ilustraciones del manual.
  if (!police) {
    part(root,new THREE.BoxGeometry(0.105,0.39,0.105),jacket,-0.145,0.77,0.145,0,0,-0.04);
    part(root,new THREE.BoxGeometry(0.105,0.39,0.105),jacket,0.145,0.77,0.145,0,0,0.04);
    part(root,new THREE.BoxGeometry(0.30,0.055,0.035),jacket,0,0.96,0.12);
    // Bolsillo/insignia de identificación individual.
    const patch = new THREE.MeshStandardMaterial({color:0xe9e5d9,roughness:0.9});
    part(root,new THREE.BoxGeometry(0.095,0.075,0.018),patch,0.09,0.83,0.205);
    part(root,new THREE.BoxGeometry(0.012,0.045,0.008),gold,0.09,0.83,0.218);
  } else {
    part(root,new THREE.BoxGeometry(0.13,0.09,0.025),gold,0.04,0.78,0.205);
    part(root,new THREE.TorusGeometry(0.205,0.025,6,24),dark,0,0.56,0).rotation.x=Math.PI/2;
  }

  // Brazos y manos; pequeñas diferencias de postura por personaje.
  const armSpread = [0.28,0.38,0.25,0.33][variant%4];
  const leftArm = part(root,capsule(0.075,0.30),police?dark:jacket,-0.29,0.75,0,0,0,-armSpread);
  const rightArm = part(root,capsule(0.075,0.30),police?dark:jacket,0.29,0.75,0,0,0,armSpread);
  part(root,new THREE.SphereGeometry(0.075,14,12),skin,-0.35,0.53,0.02);
  part(root,new THREE.SphereGeometry(0.075,14,12),skin,0.35,0.53,0.02);
  // Tatuajes discretos para distinguir siluetas, no sustituyen las rayas.
  if (variant===1 || variant===3) {
    const ink = new THREE.MeshStandardMaterial({color:0x34302d,roughness:1});
    part(root,new THREE.TorusGeometry(0.078,0.012,5,16),ink,-0.29,0.65,0.01,0,0,-0.3);
  }

  // Cabeza, orejas, ojos y cabello con cuatro variantes reconocibles.
  const headScale = [1,1.04,0.96,1.02][variant%4];
  part(root,new THREE.SphereGeometry(0.17*headScale,22,18),skin,0,1.17,0);
  part(root,new THREE.SphereGeometry(0.045,12,10),skin,-0.17,1.17,0);
  part(root,new THREE.SphereGeometry(0.045,12,10),skin,0.17,1.17,0);
  part(root,new THREE.SphereGeometry(0.024,10,8),eye,-0.065,1.19,0.15);
  part(root,new THREE.SphereGeometry(0.024,10,8),eye,0.065,1.19,0.15);
  part(root,new THREE.SphereGeometry(0.028,10,8),skin,0,1.145,0.16);
  if (variant===0) {
    part(root,new THREE.SphereGeometry(0.174,18,12,0,Math.PI*2,0,Math.PI*0.52),hair,0,1.23,-0.008);
  } else if (variant===1) {
    part(root,new THREE.SphereGeometry(0.18,18,12,0,Math.PI*2,0,Math.PI*0.35),hair,0,1.24,-0.005);
    part(root,new THREE.SphereGeometry(0.115,14,10),beard,0,1.06,0.105);
  } else if (variant===2) {
    part(root,new THREE.SphereGeometry(0.17,18,12,0,Math.PI*2,0,Math.PI*0.25),hair,0,1.25,-0.005);
    for(let i=0;i<5;i++) part(root,new THREE.SphereGeometry(0.045,10,8),hair,-0.14+i*0.07,1.30,0.015);
  } else {
    part(root,new THREE.SphereGeometry(0.174,18,12,0,Math.PI*2,0,Math.PI*0.48),hair,0,1.23,-0.005);
    part(root,new THREE.SphereGeometry(0.12,14,10),beard,0,1.055,0.105);
  }
  if (police) {
    part(root,new THREE.CylinderGeometry(0.19,0.19,0.07,20),dark,0,1.34,0);
    part(root,new THREE.CylinderGeometry(0.13,0.16,0.12,20),dark,0,1.41,0);
    part(root,new THREE.CircleGeometry(0.055,16),gold,0,1.42,0.14,-0.2);
  }

  // Base de contacto fina; la silueta sigue siendo un humano, no una ficha.
  const base = new THREE.Mesh(new THREE.CylinderGeometry(0.24,0.27,0.045,28),
    new THREE.MeshStandardMaterial({color:police?0x26364a:uniformColor,roughness:0.82}));
  base.position.y=0.025; base.castShadow=true; root.add(base);
  root.userData.body = uniform;
  root.userData.height = 1.5;
  root.userData.leftArm = leftArm;
  root.userData.rightArm = rightArm;
  root.userData.legs = [leftLeg,rightLeg];
  root.userData.variant = variant;
  return root;
}

export function createPiece(color, inmateId=0) {
  const root = makePerson(COLOR_HEX[color], inmateId % 4, false);
  root.userData.color = color;
  root.userData.inmateId = inmateId;
  return root;
}
export function createPolice() { return makePerson(0x182d49,0,true); }
export const PIECE_HEIGHT = { pawn:1.5, rook:1.5, bishop:1.5, knight:1.5 };
