// Poleana 3D — escena del tablero. Solo muestra y escucha:
// las reglas y las jugadas las decide Flutter (motor v1).
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import {
  COLOR_KEYS, SIDE_THETA, FINISH, LAST_CIRCUIT, progressWorld, circuitIndexFor,
} from './geometry.js';
import { buildBoard, BOARD_TOP } from './board.js';
import { createInmate, animateInmate } from './inmates.js';
import { createDice, rollDice, orientationFor } from './dice.js';
import { sfx, setSound } from './sound.js';
import { startDemo } from './demo.js';

// ---------------- Puente ----------------
let demoHandler = null;
function post(msg) {
  try {
    if (window.PoleanaBridge && window.PoleanaBridge.postMessage) {
      window.PoleanaBridge.postMessage(JSON.stringify(msg));
    } else if (demoHandler) {
      setTimeout(() => demoHandler(msg), 0);
    }
  } catch (e) { console.error(e); }
}

function webglAvailable() {
  try {
    const c = document.createElement('canvas');
    return !!(window.WebGLRenderingContext && (c.getContext('webgl2') || c.getContext('webgl')));
  } catch (_) { return false; }
}

const root = document.getElementById('stage');
const loading = document.getElementById('loading');

if (!webglAvailable()) {
  if (loading) loading.textContent = 'Este dispositivo no puede mostrar 3D.';
  window.Board3D = { receive() {} };
  post({ type: 'error', reason: 'webgl' });
} else {
  try {
    init();
  } catch (e) {
    console.error(e);
    window.Board3D = { receive() {} };
    post({ type: 'error', reason: String(e && e.message || e) });
  }
}

function init() {
  // ---------------- Escena ----------------
  const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.setSize(root.clientWidth, root.clientHeight);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  root.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x120a05);
  scene.fog = new THREE.Fog(0x120a05, 70, 150);
  const pmrem = new THREE.PMREMGenerator(renderer);
  scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  scene.environmentIntensity = 0.32;

  const camera = new THREE.PerspectiveCamera(42, root.clientWidth / root.clientHeight, 0.5, 300);
  const controls = new OrbitControls(camera, renderer.domElement);
  controls.target.set(0, BOARD_TOP, 0);
  controls.enableDamping = true;
  controls.dampingFactor = 0.09;
  controls.enablePan = false;
  controls.minDistance = 7;
  controls.maxDistance = 80;
  controls.minPolarAngle = 0.12;
  controls.maxPolarAngle = 1.32;
  controls.rotateSpeed = 0.7;
  controls.touches = { ONE: THREE.TOUCH.ROTATE, TWO: THREE.TOUCH.DOLLY_PAN };

  scene.add(new THREE.HemisphereLight(0xffe7c4, 0x2a1608, 0.7));
  const key = new THREE.DirectionalLight(0xffdcb0, 2.6);
  key.position.set(7, 16, 5);
  key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048);
  key.shadow.camera.left = -11; key.shadow.camera.right = 11;
  key.shadow.camera.top = 11; key.shadow.camera.bottom = -11;
  key.shadow.camera.near = 2; key.shadow.camera.far = 40;
  key.shadow.bias = -0.0004;
  key.shadow.normalBias = 0.02;
  scene.add(key);
  const rim = new THREE.DirectionalLight(0xe8a33d, 0.6);
  rim.position.set(-9, 6, -8);
  scene.add(rim);
  const warm = new THREE.PointLight(0xffb060, 18, 26, 1.6);
  warm.position.set(0, 7, 0);
  scene.add(warm);

  const maxAniso = renderer.capabilities.getMaxAnisotropy();
  scene.add(buildBoard(Math.min(8, maxAniso)));

  const dice = createDice();
  dice[0].position.x = -0.5; dice[1].position.x = 0.5;
  dice[0].quaternion.copy(orientationFor(6, 0.2));
  dice[1].quaternion.copy(orientationFor(3, -0.3));
  dice.forEach((d) => scene.add(d));
  let rolling = false;
  let shownDice = [6, 3];

  // ---------------- Estado ----------------
  let players = []; // {index, color, name, isCpu}
  let viewerColor = 'red';
  let followTurn = false;
  let snapshot = null;
  let lastCurrent = -1;
  let winnerShown = false;
  const pieces = {}; // "p-id" -> { mesh, ring, p, id, color, target:{x,y,z,s} }
  const markers = [];
  const pickables = [];
  const flashes = [];

  const ringGeo = new THREE.RingGeometry(0.36, 0.47, 48);
  ringGeo.rotateX(-Math.PI / 2);

  const colorOf = (p) => (players[p] ? players[p].color : COLOR_KEYS[p]);
  const boardSideColor = (color) => color;
  const keyOf = (p, id) => `${p}-${id}`;

  function clearPieces() {
    for (const k of Object.keys(pieces)) {
      scene.remove(pieces[k].ring);
      if (pieces[k].inmate) scene.remove(pieces[k].inmate);
      delete pieces[k];
    }
    pickables.length = 0;
  }

  function setup(msg) {
    clearPieces();
    players = msg.players || [];
    viewerColor = msg.viewerColor || (players[0] && players[0].color) || 'red';
    followTurn = !!msg.followTurn;
    setSound(msg.sound !== false);
    winnerShown = false;
    lastCurrent = -1;
    players.forEach((pl) => {
      for (let id = 0; id < 4; id++) {
        const key = keyOf(pl.index, id);
        const pos = progressWorld(pl.color, -1, id);
        // La persona ES la ficha: no se crea ninguna ficha de ajedrez.
        const inmate = createInmate(pl.color, id + pl.index * 4);
        inmate.position.set(pos.x, BOARD_TOP, pos.z);
        inmate.rotation.y = Math.atan2(-pos.x, -pos.z);
        inmate.visible = true;
        scene.add(inmate);
        const ring = new THREE.Mesh(ringGeo, new THREE.MeshBasicMaterial({
          color: 0xe8a33d, transparent: true, opacity: 0, depthWrite: false,
        }));
        ring.position.set(pos.x, BOARD_TOP + 0.012, pos.z);
        scene.add(ring);
        pieces[key] = {
          ring, inmate, p: pl.index, id, color: pl.color, target: { x: pos.x, y: BOARD_TOP, z: pos.z, s: 0.72 },
          anim: false, hold: false, legal: false, selected: false,
        };
        inmate.userData.key = key;
        inmate.traverse((o) => { o.userData.key = key; });
        pickables.push(inmate);
      }
    });
    cameraTo(SIDE_THETA[viewerColor], DEFAULT_PHI, fitRadius(), 0, new THREE.Vector3(0, BOARD_TOP, 0));
  }

  // Posiciones finales de todos los personajes según el estado.
  function computeLayout(list) {
    const groups = {};
    const freeIdx = {};
    for (const pc of list) {
      const color = colorOf(pc.p);
      const routeColor = pc.routeColor || color;
      let gk; let fi = 0;
      if (pc.progress < 0) gk = `j${pc.p}-${pc.id}`;
      else if (pc.progress >= FINISH) {
        fi = freeIdx[pc.p] = (freeIdx[pc.p] === undefined ? 0 : freeIdx[pc.p] + 1);
        gk = `f${pc.p}-${fi}`;
      } else if (pc.progress <= LAST_CIRCUIT) gk = `c${circuitIndexFor(color, pc.progress)}`;
      else gk = `l${routeColor}_${pc.progress}`;
      (groups[gk] = groups[gk] || []).push({ ...pc, color: routeColor, fi });
    }
    const out = {};
    for (const gk of Object.keys(groups)) {
      const g = groups[gk];
      const base = progressWorld(g[0].color, g[0].progress, g[0].id, g[0].fi);
      const inJail = g[0].progress < 0;
      const inGoal = g[0].progress >= FINISH;
      if (g.length === 1) {
        out[keyOf(g[0].p, g[0].id)] = { x: base.x, y: BOARD_TOP, z: base.z, s: inJail ? 0.86 : inGoal ? 0.5 : 1 };
      } else if (g.length === 2 && g[0].p === g[1].p) {
        // Dos compañeros comparten casilla, pero permanecen de pie lado a lado.
        out[keyOf(g[0].p, g[0].id)] = { x: base.x - 0.2, y: BOARD_TOP, z: base.z, s: 0.72 };
        out[keyOf(g[1].p, g[1].id)] = { x: base.x + 0.2, y: BOARD_TOP, z: base.z, s: 0.72 };
      } else {
        const offs = [[-0.24, -0.24], [0.24, 0.24], [0.24, -0.24], [-0.24, 0.24]];
        g.forEach((pc, i) => {
          const o = offs[i % 4];
          out[keyOf(pc.p, pc.id)] = { x: base.x + o[0], y: BOARD_TOP, z: base.z + o[1], s: 0.6 };
        });
      }
    }
    return out;
  }

  function clearMarkers() {
    markers.forEach((m) => scene.remove(m));
    markers.length = 0;
  }

  const markerGeo = new THREE.CylinderGeometry(0.42, 0.42, 0.05, 40);
  const hitGeo = new THREE.CylinderGeometry(0.5, 0.5, 1.4, 12);
  const arrowGeo = new THREE.ConeGeometry(0.16, 0.32, 20);
  arrowGeo.rotateX(Math.PI);

  function buildMarkers(targets) {
    clearMarkers();
    (targets || []).forEach((t) => {
      const color = t.color || colorOf(t.player);
      const freeCount = snapshot ? snapshot.pieces.filter((pc) => pc.p === t.player && pc.progress >= FINISH).length : 0;
      const pos = progressWorld(color, t.progress, 0, freeCount);
      const tint = t.capture ? 0xff5a3c : 0xe8a33d;
      const g = new THREE.Group();
      g.position.set(pos.x, BOARD_TOP + 0.03, pos.z);
      const disc = new THREE.Mesh(markerGeo, new THREE.MeshBasicMaterial({ color: tint, transparent: true, opacity: 0.45, depthWrite: false }));
      const arrow = new THREE.Mesh(arrowGeo, new THREE.MeshStandardMaterial({ color: tint, emissive: tint, emissiveIntensity: 0.8 }));
      arrow.position.y = 1.35;
      const hit = new THREE.Mesh(hitGeo, new THREE.MeshBasicMaterial({ visible: false }));
      hit.position.y = 0.7;
      g.add(disc); g.add(arrow); g.add(hit);
      g.userData = { move: t.move, arrow, disc };
      hit.userData.move = t.move;
      scene.add(g);
      markers.push(g);
    });
  }

  function applyState(msg) {
    snapshot = msg;
    const layout = computeLayout(msg.pieces || []);
    for (const k of Object.keys(pieces)) {
      const pc = pieces[k];
      if (layout[k]) pc.target = layout[k];
      // El reo nunca se convierte en ficha: el mismo personaje ocupa
      // la posición de juego dentro y fuera de la cárcel.
      pc.inmate.visible = true;
      pc.hold = false;
      pc.legal = (msg.legalPieces || []).includes(k);
      pc.selected = msg.selected === k;
      if (layout[k]) {
        pc.target = { ...layout[k], s: 0.72 };
        if (!pc.anim) {
          pc.inmate.position.set(layout[k].x, BOARD_TOP, layout[k].z);
          pc.inmate.rotation.y = Math.atan2(-layout[k].x, -layout[k].z);
        }
      }
      pc.ring.visible = true;
    }
    buildMarkers(msg.targets);
    if (!rolling && Array.isArray(msg.dice) && msg.dice.length === 2 &&
        (msg.dice[0] !== shownDice[0] || msg.dice[1] !== shownDice[1])) {
      shownDice = msg.dice.slice();
      dice.forEach((d, i) => d.quaternion.copy(orientationFor(msg.dice[i], SIDE_THETA[boardSideColor(viewerColor)] + (i ? -0.25 : 0.2))));
    }
    // El cambio de turno siempre recupera el seguimiento automático.
    // La manipulación manual de cámara solo pausa el seguimiento durante
    // el turno actual; nunca debe dejar la vista bloqueada para siempre.
    if (followTurn && msg.current !== lastCurrent && players[msg.current]) {
      const active = players[msg.current];
      userZoomed = false;
      camTween = null;
      // La cámara ocupa el lado físico del jugador y mira al centro
      // completo del tablero, como desde su asiento.
      cameraTo(
        SIDE_THETA[active.color],
        DEFAULT_PHI,
        fitRadius() * 1.02,
        900,
        new THREE.Vector3(0, BOARD_TOP, 0),
      );
    }
    lastCurrent = msg.current;
    if (msg.winner !== null && msg.winner !== undefined && !winnerShown) {
      winnerShown = true;
      sfx.win();
      celebrate(msg.winner);
    }
  }

  // ---------------- Animaciones ----------------
  const easeInOut = (t) => (t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2);

  function tween(dur, fn) {
    return new Promise((resolve) => {
      const t0 = performance.now();
      function tick() {
        const t = Math.min(1, (performance.now() - t0) / dur);
        fn(t);
        if (t < 1) requestAnimationFrame(tick); else resolve();
      }
      requestAnimationFrame(tick);
    });
  }

  function hop(mesh, to, height, dur, scaleTo) {
    const from = mesh.position.clone();
    const s0 = mesh.scale.x;
    return tween(dur, (t) => {
      const e = easeInOut(t);
      mesh.position.lerpVectors(from, to, e);
      mesh.position.y = from.y + (to.y - from.y) * e + Math.sin(Math.PI * t) * height;
      if (scaleTo) mesh.scale.setScalar(s0 + (scaleTo - s0) * e);
    });
  }

  function flash(x, z, color) {
    const m = new THREE.Mesh(
      new THREE.RingGeometry(0.2, 0.32, 40).rotateX(-Math.PI / 2),
      new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 1, depthWrite: false }),
    );
    m.position.set(x, BOARD_TOP + 0.05, z);
    scene.add(m);
    const light = new THREE.PointLight(color, 30, 6, 2);
    light.position.set(x, BOARD_TOP + 1, z);
    scene.add(light);
    flashes.push({ m, light, t0: performance.now() });
  }

  // Desplazamiento de personas: la locomoción acompaña cada paso,
  // no se desliza una ficha sobre el tablero.
  function movePerson(person, to, duration, mode = 'run', jump = 0) {
    const from = person.position.clone();
    const dx = to.x - from.x;
    const dz = to.z - from.z;
    if (Math.abs(dx) + Math.abs(dz) > 0.001) person.rotation.y = Math.atan2(dx, dz);
    return tween(duration, (t) => {
      const e = easeInOut(t);
      person.position.x = from.x + dx * e;
      person.position.z = from.z + dz * e;
      person.position.y = BOARD_TOP + Math.sin(Math.PI * t) * jump;
      animateInmate(person, performance.now(), mode);
    });
  }

  async function arrestCharacter(victim, captured, informer = null) {
    const jail = progressWorld(captured.routeColor || victim.color, -1, victim.id);
    const police = createInmate(0x244b78, captured.id + 20, 'police');
    const start = victim.inmate.position.clone();
    // El policía entra desde el lado del jugador que dio el pitazo:
    // la captura se representa como una delación, no como magia.
    const signalPoint = informer ? informer.inmate.position : start;
    police.position.set(signalPoint.x - 1.65, BOARD_TOP, signalPoint.z + 1.25);
    police.rotation.y = Math.atan2(start.x - police.position.x, start.z - police.position.z);
    scene.add(police);
    victim.motion = 'arrest';
    // El policía corre hasta el fugitivo, lo esposa y lo escolta de vuelta.
    await movePerson(police, new THREE.Vector3(start.x, BOARD_TOP, start.z), 480, 'run');
    animateInmate(victim.inmate, performance.now(), 'arrest');
    const cuffs = new THREE.Mesh(
      new THREE.TorusGeometry(0.075, 0.018, 8, 18),
      new THREE.MeshStandardMaterial({ color: 0xb8c2ca, metalness: 0.85, roughness: 0.25 }),
    );
    cuffs.rotation.x = Math.PI / 2;
    cuffs.position.set(0, 0.56, -0.17);
    victim.inmate.add(cuffs);
    await tween(320, (t) => {
      police.position.y = BOARD_TOP + Math.sin(t * Math.PI * 3) * 0.025;
      animateInmate(police, performance.now(), 'cuff');
    });
    victim.motion = 'escorted';
    const steps = 5;
    for (let i = 1; i <= steps; i++) {
      const t = i / steps;
      const target = new THREE.Vector3(
        start.x + (jail.x - start.x) * t,
        BOARD_TOP,
        start.z + (jail.z - start.z) * t,
      );
      const behind = target.clone().add(new THREE.Vector3(0.35, 0, 0.35));
      await Promise.all([
        movePerson(victim.inmate, target, 190, 'escorted'),
        movePerson(police, behind, 190, 'walk'),
      ]);
    }
    scene.remove(police);
    victim.inmate.remove(cuffs);
    victim.inmate.position.set(jail.x, BOARD_TOP, jail.z);
    victim.motion = 'idle';
    victim.anim = false;
    victim.hold = true;
  }

  async function animateMove(msg) {
    const color = colorOf(msg.player);
    const group = msg.pieceIds.map((id) => pieces[keyOf(msg.player, id)]).filter(Boolean);
    clearMarkers();
    if (!group.length) {
      if (msg.captured) {
        const victim = pieces[keyOf(msg.captured.p, msg.captured.id)];
        if (victim) {
          victim.anim = true;
          await arrestCharacter(victim, msg.captured);
          flash(victim.inmate.position.x, victim.inmate.position.z, 0xff6a3c);
          sfx.capture();
        }
      }
      return;
    }

    group.forEach((pc) => {
      pc.anim = true;
      pc.hold = true;
      pc.selected = false;
      pc.motion = 'run';
    });

    const freeCount = snapshot
      ? snapshot.pieces.filter((pc) => pc.p === msg.player && pc.progress >= FINISH).length : 0;
    const path = Array.isArray(msg.path) ? msg.path : (() => {
      const fallback = [];
      if (msg.from < 0) fallback.push(msg.to);
      else for (let k = msg.from + 1; k <= msg.to; k++) fallback.push(k);
      return fallback;
    })();
    const isBonus = msg.kind === 'bonus';
    let orderingOfficer = null;
    if (isBonus && group.length) {
      // En el bono por captura con suma, la patrulla le da la orden
      // al reo que el jugador acaba de seleccionar para avanzar +10.
      const chosen = group[0].inmate;
      orderingOfficer = createInmate(0x244b78, 90 + msg.player, 'police');
      orderingOfficer.position.set(
        chosen.position.x + 0.78, BOARD_TOP, chosen.position.z + 0.72,
      );
      orderingOfficer.rotation.y = Math.atan2(
        chosen.position.x - orderingOfficer.position.x,
        chosen.position.z - orderingOfficer.position.z,
      );
      scene.add(orderingOfficer);
      animateInmate(orderingOfficer, performance.now(), 'order');
      await tween(520, () => {
        animateInmate(orderingOfficer, performance.now(), 'order');
      });
    }
    // La salida de cárcel es una fuga: se ve correr desde la celda
    // hasta la casilla de salida después de que el jugador la elige.
    for (let i = 0; i < path.length; i++) {
      const step = path[i];
      const prog = typeof step === 'number' ? step : step.progress;
      const routeColor = typeof step === 'number' ? color : (step.color || color);
      const last = i === path.length - 1;
      await Promise.all(group.map((pc, gi) => {
        const pos = progressWorld(routeColor, prog, pc.id, freeCount + gi);
        const target = new THREE.Vector3(pos.x, BOARD_TOP, pos.z);
        const distance = pc.inmate.position.distanceTo(target);
        const duration = msg.from < 0 ? 720 : Math.max(105, Math.min(210, 110 + distance * 65));
        const jump = isBonus && last ? 0.85 : (msg.from < 0 && i === 0 ? 0.38 : 0.08);
        return movePerson(pc.inmate, target, duration, 'run', jump);
      }));
      if (msg.from < 0 && i === 0) sfx.exit(); else sfx.step();
    }

    const end = progressWorld(msg.toColor || color, msg.to);
    if (isBonus) {
      // El +10 se celebra con un salto visible antes de continuar el turno.
      await Promise.all(group.map((pc) => movePerson(
        pc.inmate, pc.inmate.position.clone(), 360, 'run', 0.95,
      )));
    }
    if (msg.reachesGoal || msg.to >= FINISH) sfx.goal();
    if (msg.captured) {
      const victim = pieces[keyOf(msg.captured.p, msg.captured.id)];
      flash(end.x, end.z, 0xff6a3c);
      sfx.capture();
      if (victim) {
        victim.anim = true;
        // El jugador que comió al rival se voltea y da el pitazo.
        // Después llega la patrulla y ejecuta el arresto y traslado.
        const informer = group[0];
        if (informer && !msg.captureBySum) {
          // Con un solo dado, el delator hace el pitazo y permanece
          // en la casilla donde terminó su captura.
          informer.motion = 'signal';
          informer.inmate.rotation.y = Math.atan2(
            victim.inmate.position.x - informer.inmate.position.x,
            victim.inmate.position.z - informer.inmate.position.z,
          ) + Math.PI / 2;
          animateInmate(informer.inmate, performance.now(), 'signal');
          await tween(620, (t) => {
            animateInmate(informer.inmate, performance.now(), 'signal');
            informer.inmate.position.y = BOARD_TOP + Math.sin(t * Math.PI * 2) * 0.025;
          });
        }
        await arrestCharacter(victim, msg.captured, informer);
        if (informer) {
          informer.motion = 'idle';
          informer.inmate.position.y = BOARD_TOP;
        }
      }
    } else if (msg.from < 0) {
      flash(end.x, end.z, 0xe8a33d);
    }
    if (orderingOfficer) scene.remove(orderingOfficer);
    group.forEach((pc) => {
      pc.anim = false;
      pc.motion = 'idle';
      pc.hold = true;
    });
  }

  async function animateRoll(msg) {
    rolling = true;
    sfx.roll();
    const cur = snapshot && players[snapshot.current] ? players[snapshot.current].color : viewerColor;
    const theta = followTurn ? SIDE_THETA[cur] : currentTheta();
    await rollDice(dice, [msg.d1, msg.d2], theta, () => sfx.land());
    shownDice = [msg.d1, msg.d2];
    rolling = false;
  }

  function celebrate(winner) {
    const list = Object.values(pieces).filter((pc) => pc.p === winner);
    const t0 = performance.now();
    list.forEach((pc, i) => { pc.celebrate = { t0: t0 + i * 120 }; });
    setTimeout(() => list.forEach((pc) => {
      pc.celebrate = null;
      pc.inmate.position.y = BOARD_TOP;
    }), 4200);
  }

  // ---------------- Cámara ----------------
  // Cámara a la altura de quien está sentado frente a su lado del tablero.
  // 1.08 rad = perspectiva baja; no es la vista cenital inclinada anterior.
  const DEFAULT_PHI = 1.08;
  let camTween = null;
  function fitRadius() {
    const aspect = root.clientWidth / Math.max(1, root.clientHeight);
    const vHalf = THREE.MathUtils.degToRad(camera.fov / 2);
    const hHalf = Math.atan(Math.tan(vHalf) * aspect);
    return Math.max(8.7 / Math.tan(hHalf), 9.6 / Math.tan(vHalf));
  }
  function currentTheta() {
    const off = camera.position.clone().sub(controls.target);
    return Math.atan2(off.x, off.z);
  }

  function cameraTo(theta, phi, radius, dur, target = controls.target) {
    const off = camera.position.clone().sub(controls.target);
    const sph = new THREE.Spherical().setFromVector3(off);
    if (off.lengthSq() < 0.01) {
      sph.set(radius, phi, theta);
      controls.target.copy(target);
      camera.position.copy(controls.target).add(new THREE.Vector3().setFromSpherical(sph));
      camera.lookAt(controls.target);
      controls.update();
      return;
    }
    if (!dur) dur = 1;
    let dTheta = theta - sph.theta;
    while (dTheta > Math.PI) dTheta -= Math.PI * 2;
    while (dTheta < -Math.PI) dTheta += Math.PI * 2;
    camTween = {
      t0: performance.now(), dur,
      from: { r: sph.radius, p: sph.phi, t: sph.theta, target: controls.target.clone() },
      to: { r: radius, p: phi, t: sph.theta + dTheta, target: target.clone() },
    };
  }

  // ---------------- Toques ----------------
  const ray = new THREE.Raycaster();
  const ndc = new THREE.Vector2();
  let down = null;
  renderer.domElement.addEventListener('pointerdown', (e) => {
    down = { x: e.clientX, y: e.clientY, t: performance.now(), dragged: false };
  });
  renderer.domElement.addEventListener('pointermove', (e) => {
    if (!down || down.dragged) return;
    const moved = Math.hypot(e.clientX - down.x, e.clientY - down.y);
    if (moved > 10) {
      down.dragged = true;
      userZoomed = true;
      camTween = null;
    }
  });
  renderer.domElement.addEventListener('pointerup', (e) => {
    if (!down) return;
    const moved = Math.hypot(e.clientX - down.x, e.clientY - down.y);
    const quick = performance.now() - down.t < 600;
    const dragged = down.dragged || moved > 10;
    down = null;
    if (dragged || !quick) return;
    const rect = renderer.domElement.getBoundingClientRect();
    ndc.set(((e.clientX - rect.left) / rect.width) * 2 - 1, -((e.clientY - rect.top) / rect.height) * 2 + 1);
    ray.setFromCamera(ndc, camera);
    if (snapshot && snapshot.interactive) {
      const hitM = ray.intersectObjects(markers, true).find((h) => h.object.userData.move !== undefined);
      if (hitM) { sfx.select(); post({ type: 'chooseMove', move: hitM.object.userData.move }); return; }
    }
    const hitP = ray.intersectObjects(pickables, true)[0];
    if (hitP && hitP.object.userData.key) {
      const [p, id] = hitP.object.userData.key.split('-').map(Number);
      if (snapshot && snapshot.interactive && pieces[hitP.object.userData.key].legal) sfx.select();
      post({ type: 'pieceTap', p, id });
    }
  });

  // Botones de cámara.
  const btnSide = document.getElementById('btn-my-side');
  const btnTop = document.getElementById('btn-top-view');
  if (btnSide) btnSide.addEventListener('click', () => {
    userZoomed = false;
    const active = snapshot && players[snapshot.current] ? players[snapshot.current] : null;
    const color = followTurn && active ? active.color : viewerColor;
    const target = new THREE.Vector3(0, BOARD_TOP, 0);
    cameraTo(SIDE_THETA[boardSideColor(color)], DEFAULT_PHI, fitRadius() * 1.02, 850, target);
  });
  if (btnTop) btnTop.addEventListener('click', () => {
    userZoomed = true;
    cameraTo(currentTheta(), 0.13, fitRadius() * 0.92, 800, new THREE.Vector3(0, BOARD_TOP, 0));
  });

  // ---------------- Bucle ----------------
  function onResize() {
    const w = root.clientWidth; const h = root.clientHeight;
    if (!w || !h) return;
    renderer.setSize(w, h);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    if (!userZoomed) {
      const sph = new THREE.Spherical().setFromVector3(camera.position.clone().sub(controls.target));
      cameraTo(sph.theta, sph.phi, fitRadius(), 1);
    }
  }
  let userZoomed = false;
  renderer.domElement.addEventListener('wheel', () => { userZoomed = true; }, { passive: true });
  renderer.domElement.addEventListener('touchstart', (e) => { if (e.touches.length > 1) userZoomed = true; }, { passive: true });
  if (window.ResizeObserver) new ResizeObserver(onResize).observe(root);
  window.addEventListener('resize', onResize);

  function frame(now) {
    requestAnimationFrame(frame);
    if (camTween) {
      const t = Math.max(0, Math.min(1, (performance.now() - camTween.t0) / camTween.dur));
      const e = easeInOut(t);
      const f = camTween.from; const to = camTween.to;
      const sph = new THREE.Spherical(f.r + (to.r - f.r) * e, f.p + (to.p - f.p) * e, f.t + (to.t - f.t) * e);
      controls.target.lerpVectors(f.target, to.target, e);
      camera.position.copy(controls.target).add(new THREE.Vector3().setFromSpherical(sph));
      camera.lookAt(controls.target);
      if (t >= 1) camTween = null;
    }
    controls.update();
    const pulse = 0.5 + 0.5 * Math.sin(now / 230);
    for (const k in pieces) {
      const pc = pieces[k];
      if (pc.inmate.visible) animateInmate(pc.inmate, now, pc.motion || 'idle');
      const person = pc.inmate;
      if (!pc.anim && !pc.hold) {
        const tg = pc.target;
        const lift = pc.selected ? 0.18 : 0;
        person.position.x += (tg.x - person.position.x) * 0.22;
        person.position.z += (tg.z - person.position.z) * 0.22;
        person.position.y += (BOARD_TOP + lift - person.position.y) * 0.22;
        person.rotation.y = Math.atan2(-person.position.x, -person.position.z);
      }
      if (pc.celebrate && now > pc.celebrate.t0) {
        const ph = ((now - pc.celebrate.t0) / 520) % 1;
        person.position.y = BOARD_TOP + Math.sin(Math.PI * ph) * 0.72;
        animateInmate(person, now, 'cheer');
      }
      pc.ring.position.set(person.position.x, BOARD_TOP + 0.015, person.position.z);
      pc.ring.scale.setScalar(1);
      const show = (pc.legal || pc.selected) && !pc.anim;
      pc.ring.material.opacity = show ? (pc.selected ? 0.95 : 0.35 + 0.5 * pulse) : 0;
      pc.ring.material.color.setHex(pc.selected ? 0xffe08a : 0xe8a33d);

    }
    markers.forEach((g, i) => {
      g.userData.arrow.position.y = 1.25 + Math.sin(now / 260 + i) * 0.12;
      g.userData.arrow.rotation.y = now / 600;
      g.userData.disc.material.opacity = 0.3 + 0.3 * pulse;
    });
    for (let i = flashes.length - 1; i >= 0; i--) {
      const f = flashes[i];
      const t = (now - f.t0) / 650;
      if (t >= 1) { scene.remove(f.m); scene.remove(f.light); flashes.splice(i, 1); continue; }
      f.m.scale.setScalar(1 + t * 4);
      f.m.material.opacity = 1 - t;
      f.light.intensity = 30 * (1 - t);
    }
    renderer.render(scene, camera);
  }
  requestAnimationFrame(frame);

  // ---------------- API para Flutter ----------------
  async function receive(raw) {
    let msg = raw;
    if (typeof raw === 'string') { try { msg = JSON.parse(raw); } catch (_) { return; } }
    if (!msg || !msg.type) return;
    switch (msg.type) {
      case 'setup': setup(msg); break;
      case 'state': applyState(msg); break;
      case 'roll': await animateRoll(msg); post({ type: 'animDone', id: msg.id }); break;
      case 'move': await animateMove(msg); post({ type: 'animDone', id: msg.id }); break;
      case 'options':
        if (msg.followTurn !== undefined) {
          followTurn = !!msg.followTurn;
          if (followTurn) {
            userZoomed = false;
            const active = snapshot && players[snapshot.current] ? players[snapshot.current] : null;
            if (active) cameraTo(SIDE_THETA[boardSideColor(active.color)], DEFAULT_PHI, fitRadius() * 1.02, 850, new THREE.Vector3(0, BOARD_TOP, 0));
          }
        }
        if (msg.sound !== undefined) setSound(msg.sound);
        break;
      case 'camera': if (msg.color) cameraTo(SIDE_THETA[msg.color], DEFAULT_PHI, fitRadius(), 800); break;
      default: break;
    }
  }

  window.Board3D = { receive, version: 1, debug: () => ({ pos: camera.position.toArray(), aspect: camera.aspect, w: root.clientWidth, h: root.clientHeight, fit: fitRadius(), snap: snapshot }) };
  cameraTo(SIDE_THETA.red, DEFAULT_PHI, fitRadius(), 0);
  if (loading) loading.style.display = 'none';

  if (!(window.PoleanaBridge && window.PoleanaBridge.postMessage)) {
    demoHandler = startDemo(receive);
  }
  post({ type: 'ready', version: 1 });
}
