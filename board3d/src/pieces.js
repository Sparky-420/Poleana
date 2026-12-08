// Personajes 3D de Poleana: prisioneros estilizados, no fichas de ajedrez.
import * as THREE from 'three';
import { COLOR_HEX } from './geometry.js';

const skin = new THREE.MeshStandardMaterial({ color: 0xd9a982, roughness: 0.86 });
const dark = new THREE.MeshStandardMaterial({ color: 0x18212b, roughness: 0.78 });
const stripe = new THREE.MeshStandardMaterial({ color: 0xe7e2d6, roughness: 0.9 });
const eye = new THREE.MeshBasicMaterial({ color: 0x111820 });
const gold = new THREE.MeshStandardMaterial({ color: 0xe6bd62, metalness: 0.65, roughness: 0.35 });

function part(group, geometry, material, x, y, z, rx=0, ry=0, rz=0) {
  const m=new THREE.Mesh(geometry,material);
  m.position.set(x,y,z); m.rotation.set(rx,ry,rz);
  m.castShadow=true; m.receiveShadow=true; group.add(m);
  return m;
}
function capsule(radius,length,material) {
  return new THREE.CapsuleGeometry(radius,length,4,8);
}
function makePerson(uniformColor, police=false) {
  const root=new THREE.Group();
  const uniform=new THREE.MeshStandardMaterial({
    color:uniformColor, roughness:0.74, metalness:0.02,
    emissive:0x000000,
  });
  // Zapatos y piernas.
  part(root,new THREE.BoxGeometry(0.19,0.12,0.31),dark,-0.13,0.12,0.035);
  part(root,new THREE.BoxGeometry(0.19,0.12,0.31),dark,0.13,0.12,0.035);
  part(root,capsule(0.095,0.25,dark),-0.13,0.34,0);
  part(root,capsule(0.095,0.25,dark),0.13,0.34,0);
  // Torso y uniforme.
  part(root,capsule(0.22,0.34,uniform),0,0.72,0);
  // Franjas de uniforme de prisionero.
  if(!police){
    for(const y of [0.62,0.77,0.91]){
      const band=part(root,new THREE.TorusGeometry(0.205,0.022,6,24),stripe,0,y,0);
      band.rotation.x=Math.PI/2;
    }
  } else {
    // Placa de policía y cinturón.
    part(root,new THREE.BoxGeometry(0.13,0.09,0.025),gold,0.04,0.78,0.205);
    part(root,new THREE.TorusGeometry(0.205,0.025,6,24),dark,0,0.56,0).rotation.x=Math.PI/2;
  }
  // Brazos articulados en pose relajada.
  const leftArm=part(root,capsule(0.075,0.28,uniform),-0.29,0.73,0,0,0,-0.28);
  const rightArm=part(root,capsule(0.075,0.28,uniform),0.29,0.73,0,0,0,0.28);
  part(root,new THREE.SphereGeometry(0.075,12,10),skin,-0.34,0.51,0.02);
  part(root,new THREE.SphereGeometry(0.075,12,10),skin,0.34,0.51,0.02);
  // Cabeza, orejas, rostro y cabello.
  part(root,new THREE.SphereGeometry(0.17,20,16),skin,0,1.13,0);
  part(root,new THREE.SphereGeometry(0.045,12,10),skin,-0.17,1.13,0);
  part(root,new THREE.SphereGeometry(0.045,12,10),skin,0.17,1.13,0);
  part(root,new THREE.SphereGeometry(0.025,10,8),eye,-0.065,1.15,0.15);
  part(root,new THREE.SphereGeometry(0.025,10,8),eye,0.065,1.15,0.15);
  part(root,new THREE.SphereGeometry(0.028,10,8),skin,0,1.105,0.16);
  const hair=police?dark:matteHair();
  part(root,new THREE.SphereGeometry(0.174,18,10,0,Math.PI*2,0,Math.PI*0.48),hair,0,1.18,-0.005);
  // Gorra de policía / pañoleta del prisionero.
  if(police){
    part(root,new THREE.CylinderGeometry(0.19,0.19,0.07,20),dark,0,1.31,0);
    part(root,new THREE.CylinderGeometry(0.13,0.16,0.12,20),dark,0,1.38,0);
    part(root,new THREE.CircleGeometry(0.055,16),gold,0,1.39,0.14,-0.2);
  } else {
    part(root,new THREE.TorusGeometry(0.174,0.025,6,20),uniform,0,1.24,0).rotation.x=Math.PI/2;
  }
  // Base discreta para sombra de contacto, sin aspecto de ficha.
  const base=new THREE.Mesh(new THREE.CylinderGeometry(0.26,0.29,0.055,28),
    new THREE.MeshStandardMaterial({color:police?0x26364a:uniformColor,roughness:0.8}));
  base.position.y=0.035; base.castShadow=true; root.add(base);
  root.userData.body=uniform;
  root.userData.height=1.48;
  root.userData.leftArm=leftArm;
  root.userData.rightArm=rightArm;
  return root;
}
function matteHair(){
  return new THREE.MeshStandardMaterial({color:0x382a24,roughness:1});
}
export function createPiece(color) {
  const root=makePerson(COLOR_HEX[color],false);
  root.userData.color=color;
  return root;
}
export function createPolice() {
  return makePerson(0x182d49,true);
}
export const PIECE_HEIGHT = { pawn: 1.48, rook: 1.48, bishop: 1.48, knight: 1.48 };
