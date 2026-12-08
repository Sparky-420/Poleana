// Poleana — escenario penitenciario tipo maqueta.
// Capa visual independiente: no modifica coordenadas, reglas ni protocolo Flutter.
// Three.js r170
import * as THREE from 'three';
import {
  COLOR_KEYS, COLOR_HEX, COLOR_CSS, SIDE_LABELS, SIDE_TEXT_ROT,
  trackCell, STAIRS, ROWS, YARD, BLOCKS, GOAL_OUTER, GOAL_INNER,
} from './geometry.js';

export const PRISON_BOARD_TOP = 0.5;
const SIZE = 17;
const TOP = PRISON_BOARD_TOP;

function mat(color, roughness = 0.88, metalness = 0.02) {
  return new THREE.MeshStandardMaterial({ color, roughness, metalness });
}
// Textura procedural de nogal: veta discreta, sin depender de imágenes externas.
function woodMat(base, light, dark) {
  const canvas = document.createElement('canvas');
  canvas.width = 512; canvas.height = 512;
  const ctx = canvas.getContext('2d');
  const gradient = ctx.createLinearGradient(0, 0, 512, 512);
  gradient.addColorStop(0, light);
  gradient.addColorStop(0.48, base);
  gradient.addColorStop(1, dark);
  ctx.fillStyle = gradient;
  ctx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 150; i++) {
    const y = Math.random() * 512;
    ctx.beginPath();
    ctx.moveTo(0, y);
    ctx.bezierCurveTo(140, y + Math.random() * 12 - 6, 360, y + Math.random() * 12 - 6, 512, y + Math.random() * 8 - 4);
    ctx.strokeStyle = i % 5 === 0 ? 'rgba(35,16,8,.20)' : 'rgba(255,210,150,.055)';
    ctx.lineWidth = i % 7 === 0 ? 2 : 1;
    ctx.stroke();
  }
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = texture.wrapT = THREE.RepeatWrapping;
  texture.repeat.set(1.4, 1.4);
  return new THREE.MeshStandardMaterial({ map: texture, roughness: 0.68, metalness: 0.025 });
}
const concrete = woodMat('#754326', '#9b6339', '#452414');
const concreteLight = woodMat('#a66b3e', '#c58a55', '#704326');
const concreteDark = woodMat('#382016', '#5b321e', '#21120d');
const asphalt = woodMat('#241710', '#3a2518', '#140d09');
const iron = new THREE.MeshStandardMaterial({ color: 0x252b35, roughness: 0.38, metalness: 0.78 });
const rust = new THREE.MeshStandardMaterial({ color: 0x98703b, roughness: 0.38, metalness: 0.68 });
const fadedWhite = mat(0xe2d4b9);
const accent = COLOR_KEYS.map((k) => mat(COLOR_HEX[k], 0.72));

function box(group, w, h, d, x, y, z, material, cast = true) {
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), material);
  mesh.position.set(x, y, z);
  mesh.castShadow = cast;
  mesh.receiveShadow = true;
  group.add(mesh);
  return mesh;
}
function world(c, r) { return [c + 0.5 - 8, r + 0.5 - 8]; }
function tile(group, c, r, label, color = fadedWhite, w = 0.94, d = 0.94) {
  const [x, z] = world(c, r);
  box(group, w, 0.09, d, x, TOP + 0.045, z, color);
  if (label !== null && label !== undefined) {
    const canvas = document.createElement('canvas');
    canvas.width = 128; canvas.height = 128;
    const ctx = canvas.getContext('2d');
    ctx.clearRect(0, 0, 128, 128);
    ctx.fillStyle = '#202421';
    ctx.font = 'bold 54px Arial';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText(String(label), 64, 66);
    const tex = new THREE.CanvasTexture(canvas);
    tex.colorSpace = THREE.SRGBColorSpace;
    const plane = new THREE.Mesh(new THREE.PlaneGeometry(w * 0.72, d * 0.72),
      new THREE.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false }));
    plane.rotation.x = -Math.PI / 2;
    plane.position.set(x, TOP + 0.096, z);
    group.add(plane);
  }
}
function wall(group, x1, z1, x2, z2, height = 1.1, thickness = 0.16, material = concreteLight) {
  const dx = x2 - x1, dz = z2 - z1;
  const length = Math.hypot(dx, dz);
  const m = box(group, length, height, thickness, (x1+x2)/2, TOP+height/2, (z1+z2)/2, material);
  m.rotation.y = -Math.atan2(dz, dx);
  return m;
}
function bars(group, x, z, width, depth, height = 1.45, spacing = 0.16) {
  const y0 = TOP + 0.1;
  const countX = Math.max(2, Math.floor(width / spacing));
  const countZ = Math.max(2, Math.floor(depth / spacing));
  for (let i=0;i<=countX;i++) {
    const xx=x-width/2+width*i/countX;
    box(group,0.035,height,0.035,xx,y0+height/2,z,iron,false);
  }
  for (let i=0;i<=countZ;i++) {
    const zz=z-depth/2+depth*i/countZ;
    box(group,0.035,height,0.035,x,y0+height/2,zz,iron,false);
  }
  box(group,width+0.08,0.055,0.055,x,y0+height,z-depth/2,iron,false);
  box(group,width+0.08,0.055,0.055,x,y0+height,z+depth/2,iron,false);
}
function cellBlock(group, side) {
  const cells = YARD[side];
  const tint = accent[side];
  cells.forEach(([c,r],i) => {
    const [x,z]=world(c,r);
    box(group,0.92,0.13,0.92,x,TOP+0.065,z,concreteDark);
    // Cuatro celdas abiertas por arriba: se distinguen los barrotes y el interior.
    bars(group,x,z,0.82,0.82,1.22,0.14);
    box(group,0.62,0.025,0.62,x,TOP+0.15,z,mat(0x575b55),false);
    box(group,0.12,0.08,0.12,x-0.23,TOP+0.22,z+0.2,tint,false);
    if (i===0) {
      // Placa esmaltada de identificación del pabellón.
      box(group,0.22,0.13,0.035,x,TOP+0.55,z-0.43,tint,false);
    }
  });
  // Muro posterior del pabellón y pasarela de vigilancia.
  const center = cells.reduce((a,[c,r])=>[a[0]+c/4,a[1]+r/4],[0,0]);
  const [x,z]=world(center[0],center[1]);
  box(group,2.35,0.18,0.22,x,TOP+1.34,z-0.62,concreteLight);
  box(group,2.15,0.08,0.12,x,TOP+1.48,z-0.62,rust);
}
function watchTower(group,x,z) {
  box(group,0.78,1.65,0.78,x,TOP+0.825,z,concreteDark);
  box(group,0.94,0.14,0.94,x,TOP+1.68,z,concreteLight);
  box(group,0.52,0.52,0.52,x,TOP+2.0,z,iron);
  box(group,0.58,0.08,0.58,x,TOP+2.29,z,rust);
  const lamp = new THREE.PointLight(0xffc477, 1.2, 4);
  lamp.position.set(x,TOP+2.1,z); group.add(lamp);
}
function perimeter(group) {
  const y=TOP+0.95, h=1.9, half=7.85;
  // Malla perimetral segmentada con postes de hormigón y montantes metálicos.
  for(let i=0;i<=16;i++){
    const p=-half+i*(2*half/16);
    box(group,0.09,h,0.09,p,y,-half,concreteDark);
    box(group,0.09,h,0.09,p,y,half,concreteDark);
    box(group,0.09,h,0.09,-half,y,p,concreteDark);
    box(group,0.09,h,0.09,half,y,p,concreteDark);
    if(i<16){
      const q=p+(2*half/16)/2;
      box(group,0.025,h,0.025,q,y,-half,iron,false);
      box(group,0.025,h,0.025,q,y,half,iron,false);
      box(group,0.025,h,0.025,-half,y,q,iron,false);
      box(group,0.025,h,0.025,half,y,q,iron,false);
    }
  }
  box(group,16.1,0.08,0.08,0,TOP+1.9,-half,iron,false);
  box(group,16.1,0.08,0.08,0,TOP+1.9,half,iron,false);
  box(group,0.08,0.08,16.1,-half,TOP+1.9,0,iron,false);
  box(group,0.08,0.08,16.1,half,TOP+1.9,0,iron,false);
}
function centralYard(group) {
  // Patio central de cemento, drenajes y garita de vigilancia.
  box(group,4.0,0.12,4.0,0,TOP+0.06,0,asphalt);
  for(let i=-1;i<=1;i++){
    box(group,3.65,0.018,0.025,0,TOP+0.13,i*0.9,concreteLight,false);
    box(group,0.025,0.018,3.65,i*0.9,TOP+0.13,0,concreteLight,false);
  }
  watchTower(group,0,0);
  // Bancas y luminarias en el patio.
  for(const [x,z] of [[-1.35,-1.25],[1.35,1.25]]){
    box(group,0.85,0.12,0.24,x,TOP+0.25,z,rust);
    box(group,0.08,0.32,0.08,x-0.28,TOP+0.16,z,iron);
    box(group,0.08,0.32,0.08,x+0.28,TOP+0.16,z,iron);
  }
}
function labelTrack(group) {
  for(let t=0;t<60;t++){
    const [c,r]=trackCell(t);
    const pos=t%15, side=Math.floor(t/15), label=SIDE_LABELS[pos];
    tile(group,c,r,label,label===null?accent[side]:(pos===0||pos===9?mat(0xb9b4a5):fadedWhite));
  }
  for(let side=0;side<4;side++){
    STAIRS[side].forEach(([c,r],i)=>tile(group,c,r,i+1,accent[side]));
    ROWS[side].forEach(([c,r],i)=>tile(group,c,r,i+1,fadedWhite));
  }
}
function prisonBuildings(group) {
  // Los cuatro bloques quedan en las zonas de cárcel originales.
  for(let side=0;side<4;side++){
    const pts=BLOCKS[side];
    const cx=pts.reduce((s,p)=>s+p[0],0)/pts.length;
    const cz=pts.reduce((s,p)=>s+p[1],0)/pts.length;
    const [x,z]=world(cx,cz);
    box(group,3.6,0.16,3.6,x,TOP+0.08,z,concrete);
    // Volúmenes bajos de dormitorios alrededor del patio de celdas.
    box(group,2.45,0.72,0.36,x,TOP+0.52,z-1.28,concreteLight);
    box(group,0.36,0.72,2.45,x-1.28,TOP+0.52,z,concreteLight);
    box(group,0.36,0.72,2.45,x+1.28,TOP+0.52,z,concreteLight);
    cellBlock(group,side);
    // Banda de color de cada pabellón, como señalización institucional.
    box(group,2.2,0.08,0.12,x,TOP+0.93,z-1.12,accent[side]);
  }
}
function goal(group) {
  const [a,b]=GOAL_OUTER,[c,d]=GOAL_INNER;
  const size=b-a;
  box(group,size,0.18,size,0,TOP+0.09,0,concreteDark);
  box(group,d-c,0.06,d-c,0,TOP+0.21,0,mat(0x262b29));
  // Cuatro accesos de meta marcados en el suelo.
  for(const [x,z] of [[-0.72,-0.72],[0.72,-0.72],[-0.72,0.72],[0.72,0.72]]){
    box(group,0.58,0.035,0.58,x,TOP+0.26,z,concreteLight,false);
  }
}

export function buildPrisonEnvironment(maxAniso=1, colors=['red','blue','green','yellow']) {
  const group=new THREE.Group();
  // Plataforma principal de nogal con cantos oscuros y superficie de juego.
  box(group,17.2,1.0,17.2,0,0,0,concreteDark);
  box(group,16.85,0.08,16.85,0,TOP+0.04,0,concrete);
  // Juntas del entablado y marcas discretas de circulación.
  for(let i=-7;i<=7;i++){
    box(group,16.2,0.012,0.018,0,TOP+0.09,i,concreteDark,false);
    box(group,0.018,0.012,16.2,i,TOP+0.09,0,concreteDark,false);
  }
  labelTrack(group);
  prisonBuildings(group);
  centralYard(group);
  goal(group);
  perimeter(group);
  // Torres en esquinas, separadas de los cuatro pabellones.
  for(const [x,z] of [[-7.25,-7.25],[7.25,-7.25],[7.25,7.25],[-7.25,7.25]]) watchTower(group,x,z);
  return group;
}
