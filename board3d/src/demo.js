// Partida de demostración para ver el módulo 3D en el navegador sin la app.
// Usa el mismo protocolo que Flutter. Reglas simplificadas solo para mostrar
// el tablero; las reglas reales v1 viven en el motor de Flutter.
import { COLOR_KEYS, COLOR_NAME, COLOR_CSS, FINISH, LAST_CIRCUIT, SAFE_CELLS, circuitIndexFor } from './geometry.js';

export function startDemo(send) {
  const players = COLOR_KEYS.map((color, index) => ({ index, color, name: COLOR_NAME[color], isCpu: index !== 0 }));
  const prog = [
    [-1, -1, 8, 57],
    [-1, 2, 30, -1],
    [12, 12, -1, FINISH],
    [-1, 40, -1, 64],
  ];
  let current = 0;
  let dice = null;
  let remaining = [];
  let selected = null;
  let moves = [];
  let busy = false;
  let animId = 0;
  const waiters = {};

  const hud = document.createElement('div');
  hud.id = 'demo-hud';
  hud.innerHTML = `
    <div class="demo-top"><span class="demo-dot" id="demo-dot"></span><b id="demo-turn"></b>
      <span class="demo-badge">Demostración</span></div>
    <div class="demo-bottom">
      <div class="demo-chips" id="demo-chips"></div>
      <button id="demo-roll" data-testid="demo-roll-button">Tirar los dados</button>
    </div>`;
  document.body.appendChild(hud);
  const $ = (id) => document.getElementById(id);
  $('demo-roll').addEventListener('click', () => roll());

  const color = (p) => players[p].color;

  function legal() {
    const out = [];
    if (!remaining.length) return out;
    const options = [...new Set(remaining)];
    if (remaining.length === 2) options.push(remaining[0] + remaining[1]);
    const jail = prog[current].map((v, id) => ({ v, id })).filter((x) => x.v < 0);
    if (remaining.length === 2 && remaining[0] + remaining[1] === 6 && jail.length) {
      out.push({ pieceIds: [jail[0].id], from: -1, to: 0, steps: 6, label: 'Salir a la casilla 0', exit: true });
    }
    prog[current].forEach((v, id) => {
      if (v < 0 || v >= FINISH) return;
      [...new Set(options)].forEach((s) => {
        const to = v + s;
        if (to > FINISH) return;
        let captured = null;
        if (to <= LAST_CIRCUIT) {
          const ci = circuitIndexFor(color(current), to);
          if (!SAFE_CELLS.has(ci)) {
            prog.forEach((row, p) => {
              if (p === current) return;
              row.forEach((rv, rid) => {
                if (rv >= 0 && rv <= LAST_CIRCUIT && circuitIndexFor(color(p), rv) === ci) captured = { p, id: rid };
              });
            });
          }
        }
        out.push({ pieceIds: [id], from: v, to, steps: s, label: `Mover ${s}`, captured });
      });
    });
    return out;
  }

  function snapshot() {
    const pieces = [];
    prog.forEach((row, p) => row.forEach((progress, id) => pieces.push({ p, id, progress })));
    const human = !players[current].isCpu;
    const legalPieces = human ? [...new Set(moves.flatMap((m) => m.pieceIds.map((id) => `${current}-${id}`)))] : [];
    const targets = [];
    if (human && selected !== null) {
      moves.forEach((m, i) => {
        if (m.pieceIds.includes(selected)) targets.push({ move: i, player: current, color: color(current), progress: m.to, capture: !!m.captured });
      });
    }
    return {
      type: 'state', current, pieces, legalPieces, selected: selected === null ? null : `${current}-${selected}`,
      targets, dice, interactive: human && !busy, winner: null,
    };
  }

  function refresh() {
    send(snapshot());
    $('demo-turn').textContent = `Turno: ${players[current].name}`;
    $('demo-dot').style.background = COLOR_CSS[color(current)];
    $('demo-roll').disabled = busy || remaining.length > 0 || players[current].isCpu;
    const chips = $('demo-chips');
    chips.innerHTML = '';
    if (selected !== null && !busy) {
      moves.forEach((m, i) => {
        if (!m.pieceIds.includes(selected)) return;
        const b = document.createElement('button');
        b.className = 'demo-chip';
        b.textContent = m.label + (m.captured ? ' · come' : '');
        b.addEventListener('click', () => play(i));
        chips.appendChild(b);
      });
    }
  }

  function anim(msg) {
    const id = ++animId;
    return new Promise((resolve) => {
      waiters[id] = resolve;
      send({ ...msg, id });
      setTimeout(() => { if (waiters[id]) { delete waiters[id]; resolve(); } }, 6000);
    });
  }

  function nextTurn() {
    remaining = []; selected = null; moves = [];
    current = (current + 1) % players.length;
    refresh();
    if (players[current].isCpu) setTimeout(roll, 700);
  }

  async function roll() {
    if (busy || remaining.length) return;
    busy = true; refresh();
    const d1 = 1 + Math.floor(Math.random() * 6);
    const d2 = 1 + Math.floor(Math.random() * 6);
    await anim({ type: 'roll', d1, d2 });
    dice = [d1, d2]; remaining = [d1, d2];
    moves = legal();
    busy = false;
    afterChange();
  }

  function afterChange() {
    moves = legal();
    if (!moves.length) { refresh(); setTimeout(nextTurn, 700); return; }
    refresh();
    if (players[current].isCpu) setTimeout(() => play(Math.floor(Math.random() * moves.length)), 650);
  }

  async function play(i) {
    const m = moves[i];
    if (!m || busy) return;
    busy = true; selected = null; refresh();
    await anim({ type: 'move', player: current, pieceIds: m.pieceIds, from: m.from, to: m.to, captured: m.captured });
    m.pieceIds.forEach((id) => { prog[current][id] = m.to; });
    if (m.captured) prog[m.captured.p][m.captured.id] = -1;
    if (m.exit || (remaining.length === 2 && m.steps === remaining[0] + remaining[1])) remaining = [];
    else remaining.splice(remaining.indexOf(m.steps), 1);
    busy = false;
    if (!remaining.length) { refresh(); setTimeout(nextTurn, 500); return; }
    afterChange();
  }

  function onEvent(msg) {
    if (msg.type === 'ready') {
      send({ type: 'setup', players, viewerColor: 'red', followTurn: false, sound: true });
      refresh();
    } else if (msg.type === 'animDone' && waiters[msg.id]) {
      const w = waiters[msg.id]; delete waiters[msg.id]; w();
    } else if (msg.type === 'pieceTap' && msg.p === current && !players[current].isCpu && !busy) {
      const has = moves.some((m) => m.pieceIds.includes(msg.id));
      const jailMove = moves.find((m) => m.exit);
      if (has) selected = selected === msg.id ? null : msg.id;
      else if (prog[current][msg.id] < 0 && jailMove) selected = jailMove.pieceIds[0];
      refresh();
    } else if (msg.type === 'chooseMove') {
      play(msg.move);
    }
  }
  return onEvent;
}
