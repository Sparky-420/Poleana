// Tablero real de Poleana en madera con relieve.
import * as THREE from 'three';
import {
  COLOR_KEYS, COLOR_CSS, SIDE, SIDE_LABELS, SIDE_TEXT_ROT, trackCell, STAIRS, ROWS, YARD,
  BLOCKS, BARS, GOAL_OUTER, GOAL_INNER, START_CELLS,
} from './geometry.js';

const PX = 120; // píxeles por unidad (casilla = 1)
const SIZE = 17; // 16 casillas + marco
const BOARD_H = 0.5;
const TILE_H = 0.12;
export const BOARD_TOP = BOARD_H + TILE_H; // superficie superior real de las casillas

// Coordenada de borde (0..16) -> píxel del canvas.
function e2p(v) { return (v + 0.5) * PX; }

function mix(hex, other, t) {
  const a = parseInt(hex.slice(1), 16);
  const b = parseInt(other.slice(1), 16);
  const ch = (s) => Math.round(((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t);
  return `rgb(${ch(16)},${ch(8)},${ch(0)})`;
}

function rrect(g, x, y, w, h, r) {
  g.beginPath();
  g.moveTo(x + r, y);
  g.arcTo(x + w, y, x + w, y + h, r);
  g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r);
  g.arcTo(x, y, x + w, y, r);
  g.closePath();
}

function text(g, str, cx, cy, size, rot, color, weight = 800) {
  g.save();
  g.translate(cx, cy);
  g.rotate(rot);
  g.font = `${weight} ${size}px 'Arial Narrow', 'Roboto Condensed', Arial, sans-serif`;
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.fillStyle = color;
  g.fillText(str, 0, size * 0.05);
  g.restore();
}

// Vetas de madera procedurales.
export function woodCanvas(w, h, base, dark, light, seed = 1, rings = 38) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const g = c.getContext('2d');
  g.fillStyle = base;
  g.fillRect(0, 0, w, h);
  let s = seed;
  const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  for (let i = 0; i < rings; i++) {
    const y0 = rnd() * h;
    const amp = 6 + rnd() * 26;
    const freq = 0.002 + rnd() * 0.006;
    const ph = rnd() * 10;
    g.strokeStyle = rnd() > 0.5 ? dark : light;
    g.globalAlpha = 0.12 + rnd() * 0.22;
    g.lineWidth = 1 + rnd() * 5;
    g.beginPath();
    for (let x = 0; x <= w; x += 8) {
      const y = y0 + Math.sin(x * freq + ph) * amp + Math.sin(x * freq * 3.1 + ph) * amp * 0.25;
      if (x === 0) g.moveTo(x, y); else g.lineTo(x, y);
    }
    g.stroke();
  }
  g.globalAlpha = 1;
  const img = g.getImageData(0, 0, w, h);
  for (let i = 0; i < img.data.length; i += 4) {
    const n = (rnd() - 0.5) * 14;
    img.data[i] += n; img.data[i + 1] += n; img.data[i + 2] += n;
  }
  g.putImageData(img, 0, 0);
  return c;
}

// Dibuja el tablero real. mode 'color' o 'bump'.
function drawBoard(g, mode, colors) {
  const bump = mode === 'bump';
  const W = SIZE * PX;
  const groove = bump ? '#000' : 'rgba(23,17,10,0.85)';
  const ink = bump ? '#181818' : '#16130f';
  const ivory = '#f8efdb';
  if (bump) { g.fillStyle = '#808080'; g.fillRect(0, 0, W, W); }
  const sideColor = (side) => COLOR_CSS[colors[side]];
  const jailWood = '#e2c98d';
  const markWood = '#d9bd7f';
  const NAMES = { red: 'PEONES', blue: 'TORRES', green: 'ALFILES', yellow: 'CABALLOS' };

  // Una casilla: (cx, cy) esquina en coordenadas de borde, tamaño w x h.
  const tile = (cx, cy, w, h, fill, label, rot, labelColor, size = 0.5) => {
    const m = 0.045;
    rrect(g, e2p(cx + m), e2p(cy + m), (w - 2 * m) * PX, (h - 2 * m) * PX, PX * 0.07);
    g.fillStyle = bump ? '#b4b4b4' : fill;
    g.fill();
    g.lineWidth = PX * 0.04;
    g.strokeStyle = groove;
    g.stroke();
    if (label) {
      text(g, label, e2p(cx + w / 2), e2p(cy + h / 2), PX * size, rot, bump ? ink : labelColor);
    }
  };

  // Bloques de cárcel (de color, como el tablero de madera pintado).
  for (let side = 0; side < 4; side++) {
    const pts = BLOCKS[side];
    g.beginPath();
    pts.forEach(([x, y], i) => (i ? g.lineTo(e2p(x), e2p(y)) : g.moveTo(e2p(x), e2p(y))));
    g.closePath();
    g.fillStyle = bump ? '#909090' : jailWood;
    g.fill();
    g.lineWidth = PX * 0.05;
    g.strokeStyle = groove;
    g.stroke();
    // El patio antiguo queda decorativo: los presos están en la jaula de salida.
    // Nombre de la pieza grabado bajo la cárcel.
    const ys = YARD[side];
    const ycx = (ys[0][0] + ys[3][0]) / 2 + 0.5;
    const ycy = (ys[0][1] + ys[3][1]) / 2 + 0.5;
    const rot = SIDE_TEXT_ROT[side];
    const off = 1.45;
    text(g, NAMES[colors[side]], e2p(ycx - Math.sin(rot) * off), e2p(ycy + Math.cos(rot) * off),
      PX * 0.34, rot, bump ? '#202020' : 'rgba(23,17,10,0.8)', 800);
    text(g, '●', e2p(ycx - Math.sin(rot) * (off + 0.42)), e2p(ycy + Math.cos(rot) * (off + 0.42)),
      PX * 0.3, rot, bump ? '#808080' : sideColor(side), 800);
    // Barra de color pegada al circuito.
    const [bx, by, bw, bh] = BARS[side];
    g.fillStyle = bump ? '#909090' : markWood;
    g.fillRect(e2p(bx), e2p(by), bw * PX, bh * PX);
    g.strokeRect(e2p(bx), e2p(by), bw * PX, bh * PX);
  }

  // Escaleras en zigzag: 7 casillas del color del jugador, número blanco.
  for (let side = 0; side < 4; side++) {
    STAIRS[side].slice(0, 6).forEach(([c, r], k) => {
      tile(c, r, 1, 1, ivory, String(k + 1), SIDE_TEXT_ROT[side], ink);
    });
  }

  // Zona segura blanca 1-7 encima de cada cárcel.
  for (let side = 0; side < 4; side++) {
    const horiz = side === 0 || side === 2;
    ROWS[side].forEach(([c, r], k) => {
      if (k >= 1 && k <= 5) {
        const w = horiz ? 1.24 : 1; const h = horiz ? 1 : 1.24;
        tile(c + 0.5 - w / 2, r + 0.5 - h / 2, w, h, ivory, String(k + 1), SIDE_TEXT_ROT[side], ink);
      } else {
        tile(c, r, 1, 1, ivory, String(k + 1), SIDE_TEXT_ROT[side], ink);
      }
    });
  }

  // Circuito de 60: esquina 9, salida y casilla 3 de color; el resto blanco.
  for (let t = 0; t < 60; t++) {
    const [c, r] = trackCell(t);
    const pos = t % 15;
    const side = Math.floor(t / 15);
    const lab = SIDE_LABELS[pos];
    const colored = lab === null || pos === 0 || pos === 9;
    tile(c, r, 1, 1, colored ? markWood : ivory, lab, SIDE_TEXT_ROT[side],
      ink, lab && lab.length > 1 ? 0.44 : 0.5);
    if (lab === null && !bump) {
      // Salida: flecha grabada en el sentido de la marcha.
      g.save();
      g.translate(e2p(c + 0.5), e2p(r + 0.5));
      g.rotate(SIDE_TEXT_ROT[side]);
      g.beginPath();
      g.moveTo(-PX * 0.2, -PX * 0.12); g.lineTo(PX * 0.18, 0); g.lineTo(-PX * 0.2, PX * 0.12);
      g.closePath();
      g.fillStyle = 'rgba(23,17,10,0.8)';
      g.fill();
      g.restore();
    }
  }

  // Hueco central: marco de madera y fondo oscuro (la meta).
  const [o0, o1] = GOAL_OUTER;
  const [i0, i1] = GOAL_INNER;
  rrect(g, e2p(o0), e2p(o0), (o1 - o0) * PX, (o1 - o0) * PX, PX * 0.22);
  g.fillStyle = bump ? '#a0a0a0' : '#c9a86a';
  g.fill();
  g.lineWidth = PX * 0.06; g.strokeStyle = groove; g.stroke();
  rrect(g, e2p(i0), e2p(i0), (i1 - i0) * PX, (i1 - i0) * PX, PX * 0.12);
  g.fillStyle = bump ? '#202020' : '#241708';
  g.fill();

  // Filete del marco exterior.
  g.lineWidth = PX * 0.07;
  g.strokeStyle = bump ? '#202020' : 'rgba(23,17,10,0.7)';
  g.strokeRect(e2p(-0.06), e2p(-0.06), PX * 16.12, PX * 16.12);
}

export function buildBoard(maxAniso, colors = ['red', 'yellow', 'green', 'blue']) {
  const group = new THREE.Group();
  const W = SIZE * PX;

  const colorC = woodCanvas(W, W, '#ecd9a8', '#b48a4e', '#f7ebcb', 7, 70);
  drawBoard(colorC.getContext('2d'), 'color', colors);
  const bumpC = document.createElement('canvas');
  bumpC.width = W; bumpC.height = W;
  drawBoard(bumpC.getContext('2d'), 'bump', colors);

  const map = new THREE.CanvasTexture(colorC);
  map.colorSpace = THREE.SRGBColorSpace;
  map.anisotropy = maxAniso;
  const bumpMap = new THREE.CanvasTexture(bumpC);
  bumpMap.anisotropy = maxAniso;

  const topMat = new THREE.MeshStandardMaterial({
    map, bumpMap, bumpScale: 2.2, roughness: 0.48, metalness: 0.02,
  });
  const sideTex = new THREE.CanvasTexture(woodCanvas(512, 64, '#6b3f1d', '#3b200c', '#8c5a2e', 3, 14));
  sideTex.colorSpace = THREE.SRGBColorSpace;
  const sideMat = new THREE.MeshStandardMaterial({ map: sideTex, roughness: 0.6 });

  const slab = new THREE.Mesh(
    new THREE.BoxGeometry(SIZE, BOARD_H, SIZE),
    [sideMat, sideMat, topMat, sideMat, sideMat, sideMat],
  );
  slab.position.y = BOARD_H / 2;
  slab.receiveShadow = true;
  slab.castShadow = true;
  group.add(slab);

  // ---------------- Casillas y cárceles con volumen real ----------------
  // La textura conserva la identidad gráfica, pero cada casilla ahora es
  // una pieza física independiente con canto, sombra y altura.
  const sideWood = new THREE.MeshStandardMaterial({
    color: 0x68401f, roughness: 0.58, metalness: 0.02,
  });
  const tileTextures = new Map();
  const tileTexture = (label, rot, fill) => {
    if (!label) return null;
    const key = `${label}|${Math.round(rot * 100)}|${fill}`;
    if (tileTextures.has(key)) return tileTextures.get(key);
    const canvas = document.createElement('canvas');
    canvas.width = 160; canvas.height = 160;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = fill;
    ctx.fillRect(0, 0, 160, 160);
    ctx.strokeStyle = 'rgba(42,25,12,0.8)';
    ctx.lineWidth = 5;
    ctx.strokeRect(4, 4, 152, 152);
    ctx.save();
    ctx.translate(80, 80);
    ctx.rotate(rot);
    ctx.fillStyle = '#21170e';
    ctx.font = '800 66px Arial, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(label, 0, 2);
    ctx.restore();
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = maxAniso;
    tileTextures.set(key, texture);
    return texture;
  };
  const raisedTile = (c, r, w, h, fill, label, rot = 0, depth = TILE_H) => {
    const top = new THREE.MeshStandardMaterial({
      color: 0xffffff,
      map: tileTexture(label, rot, fill),
      roughness: 0.48,
      metalness: 0.015,
    });
    const geometry = new THREE.BoxGeometry(
      Math.max(0.12, w - 0.075), depth, Math.max(0.12, h - 0.075),
    );
    const mesh = new THREE.Mesh(geometry, [
      sideWood, sideWood, top, sideWood, sideWood, sideWood,
    ]);
    mesh.position.set(c + w / 2 - 8, BOARD_H + depth / 2, r + h / 2 - 8);
    mesh.castShadow = true;
    mesh.receiveShadow = true;
    group.add(mesh);
  };

  // Circuito exterior: 60 piezas elevadas, con la numeración orientada
  // hacia el lado al que pertenece cada tramo.
  for (let t = 0; t < 60; t++) {
    const [c, r] = trackCell(t);
    const side = Math.floor(t / 15);
    const pos = t % 15;
    const label = SIDE_LABELS[pos] === null ? '➤' : SIDE_LABELS[pos];
    const fill = pos === 0 || pos === 9 || pos === 6
      ? '#d9bd7f' : '#f8efdb';
    raisedTile(c, r, 1, 1, fill, label, SIDE_TEXT_ROT[side]);
  }

  // Las siete casillas de cada escalera y las siete de cada zona segura.
  for (let side = 0; side < 4; side++) {
    STAIRS[side].forEach(([c, r], k) => {
      raisedTile(c, r, 1, 1, COLOR_CSS[colors[side]], String(k + 1),
        SIDE_TEXT_ROT[side]);
    });
    const horiz = side === 0 || side === 2;
    ROWS[side].forEach(([c, r], k) => {
      const w = k >= 1 && k <= 5 && horiz ? 1.24 : 1;
      const h = k >= 1 && k <= 5 && !horiz ? 1.24 : 1;
      raisedTile(c + 0.5 - w / 2, r + 0.5 - h / 2, w, h,
        '#f8efdb', String(k + 1), SIDE_TEXT_ROT[side]);
    });
  }

  // Cada cárcel es una plataforma poligonal extruida, no una ilustración
  // pegada al tablero. Los cuatro huecos se modelan como alojamientos.
  const jailMat = new THREE.MeshStandardMaterial({
    color: 0xe2c98d, roughness: 0.62, metalness: 0.015,
  });
  const jailHoleMat = new THREE.MeshStandardMaterial({
    color: 0x382311, roughness: 0.82,
  });
  const jailRimMat = new THREE.MeshStandardMaterial({
    color: 0xb98d52, roughness: 0.48, metalness: 0.08,
  });
  for (let side = 0; side < 4; side++) {
    const shape = new THREE.Shape();
    BLOCKS[side].forEach(([c, r], i) => {
      const x = c - 8;
      const y = 8 - r;
      if (i === 0) shape.moveTo(x, y); else shape.lineTo(x, y);
    });
    shape.closePath();
    const jailGeometry = new THREE.ExtrudeGeometry(shape, {
      depth: TILE_H - 0.05, bevelEnabled: true, bevelThickness: 0.025,
      bevelSize: 0.025, bevelSegments: 2, steps: 1,
    });
    jailGeometry.rotateX(-Math.PI / 2);
    const jail = new THREE.Mesh(jailGeometry, jailMat);
    jail.position.y = BOARD_H;
    jail.castShadow = true;
    jail.receiveShadow = true;
    group.add(jail);

    // Sin celdas en el patio antiguo: la prisión está sobre la salida.

  }

  // Jaula elevada sobre la casilla inicial de salida de cada color.
  const cageMat = new THREE.MeshStandardMaterial({ color: 0x51483b, metalness: 0.72, roughness: 0.32 });
  const cageW = 1.08, cageH = 1.42;
  const cageRail = (a, b, radius = 0.022) => {
    const delta = new THREE.Vector3().subVectors(b, a);
    const mesh = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, delta.length(), 8), cageMat);
    mesh.position.copy(a).add(b).multiplyScalar(0.5);
    mesh.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), delta.normalize());
    mesh.castShadow = true;
    group.add(mesh);
  };
  for (let side = 0; side < 4; side++) {
    const [c, r] = START_CELLS[side], x = c + 0.5 - 8, z = r + 0.5 - 8;
    const h = cageW / 2, y0 = BOARD_TOP + 0.02, y1 = BOARD_TOP + cageH;
    const corners = [[x-h,z-h],[x+h,z-h],[x+h,z+h],[x-h,z+h]];
    corners.forEach(([cx,cz]) => cageRail(new THREE.Vector3(cx,y0,cz),new THREE.Vector3(cx,y1,cz),0.026));
    for (const y of [y0,y0+0.48,y1]) for (let i=0;i<4;i++) {
      const a=corners[i], bb=corners[(i+1)%4];
      cageRail(new THREE.Vector3(a[0],y,a[1]),new THREE.Vector3(bb[0],y,bb[1]),0.021);
    }
    for (const dx of [-0.16,0,0.16]) cageRail(
      new THREE.Vector3(x+dx,y0,z+h),new THREE.Vector3(x+dx,y1,z+h),0.018);
  }

  // Marco de nogal en relieve.
  const rimTex = new THREE.CanvasTexture(woodCanvas(1024, 64, '#4a2a12', '#24130a', '#6e4220', 11, 18));
  rimTex.colorSpace = THREE.SRGBColorSpace;
  const rimMat = new THREE.MeshStandardMaterial({ map: rimTex, roughness: 0.42, metalness: 0.05 });
  const rimW = 0.5; const rimH = 0.22;
  const mk = (w, d, x, z) => {
    const m = new THREE.Mesh(new THREE.BoxGeometry(w, rimH, d), rimMat);
    m.position.set(x, BOARD_H + rimH / 2, z);
    m.castShadow = true; m.receiveShadow = true;
    group.add(m);
  };
  const o = SIZE / 2 - rimW / 2 + 0.02;
  mk(SIZE + 0.04, rimW, 0, -o);
  mk(SIZE + 0.04, rimW, 0, o);
  mk(rimW, SIZE - 2 * rimW + 0.04, -o, 0);
  mk(rimW, SIZE - 2 * rimW + 0.04, o, 0);

  // Marco en relieve del hueco central (meta).
  const [go0, go1] = GOAL_OUTER;
  const [gi0, gi1] = GOAL_INNER;
  const fw = gi0 - go0; const fl = go1 - go0; const fh = 0.16;
  const frameMk = (w, d, x, z) => {
    const m = new THREE.Mesh(new THREE.BoxGeometry(w, fh, d), rimMat);
    m.position.set(x, BOARD_H + fh / 2, z);
    m.castShadow = true; m.receiveShadow = true;
    group.add(m);
  };
  const fo = fl / 2 - fw / 2;
  const cOff = (go0 + go1) / 2 - 8;
  frameMk(fl, fw, cOff, cOff - fo);
  frameMk(fl, fw, cOff, cOff + fo);
  frameMk(fw, fl - 2 * fw, cOff - fo, cOff);
  frameMk(fw, fl - 2 * fw, cOff + fo, cOff);

  // Mesa de madera oscura.
  const tableTex = new THREE.CanvasTexture(woodCanvas(1024, 1024, '#2a190e', '#130a05', '#3d2513', 5, 60));
  tableTex.colorSpace = THREE.SRGBColorSpace;
  tableTex.wrapS = tableTex.wrapT = THREE.RepeatWrapping;
  tableTex.repeat.set(3, 3);
  tableTex.anisotropy = maxAniso;
  const table = new THREE.Mesh(
    new THREE.PlaneGeometry(90, 90),
    new THREE.MeshStandardMaterial({ map: tableTex, roughness: 0.75 }),
  );
  table.rotation.x = -Math.PI / 2;
  table.receiveShadow = true;
  group.add(table);

  return group;
}
