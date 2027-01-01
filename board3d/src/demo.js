// Partida de demostración para ver el módulo 3D en el navegador sin la app.
// Usa el mismo protocolo y el grafo canónico que el motor Kotlin; reglas
// simplificadas solo para mostrar el tablero.
import {
  COLOR_KEYS, COLOR_NAME, COLOR_CSS, SAFE_CELLS, START_OFFSET, walk,
} from './geometry.js';

export function startDemo(send) {
  const players = COLOR_KEYS.map((color, index) => ({ index, color, name: COLOR_NAME[color], isCpu: index !== 0 }));
  // Estado por ficha: nodo del grafo + movimientos desde la X (-1 = patio).
  const start = (color, progress) => ({
    node: progress < 0 ? 'PATIO' : `PERIMETER:${(START_OFFSET[color] + progress) % 60}`,
    progress,
  });
  const state = COLOR_KEYS.map((color, p) =>
    [[-1, -1, 8, 20], [-1, 2, 30, -1], [12, 12, -1, 40], [-1, 33, -1, 50]][p]
      .map((progress) => start(color, progress)));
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
  const isMeta = (node) => node.startsWith('META:') && node.endsWith(':7');

  function legal() {
    const out = [];
    if (!remaining.length) return out;
    const options = [...new Set(remaining)];
    if (remaining.length === 2) options.push(remaining[0] + remaining[1]);
    const inPatio = state[current]
      .map((v, id) => ({ v, id }))
      .filter((x) => x.v.node === 'PATIO');
    if (remaining.length === 2 && remaining[0] + remaining[1] === 6 && inPatio.length) {
      const toNode = `PERIMETER:${START_OFFSET[color(current)]}`;
      out.push({
        pieceIds: [inPatio[0].id], from: -1, to: 0, steps: 6,
        label: 'Salir a la X', exit: true, toNode, path: [{ node: toNode }],
      });
    }
    state[current].forEach((v, id) => {
      if (v.node === 'PATIO' || isMeta(v.node)) return;
      [...new Set(options)].forEach((s) => {
        for (const w of walk(color(current), v.node, s)) {
          const toNode = w.path[w.path.length - 1];
          let captured = null;
          if (toNode.startsWith('PERIMETER:')) {
            const ci = Number(toNode.split(':')[1]);
            if (!SAFE_CELLS.has(ci)) {
              state.forEach((row, p) => {
                if (p === current) return;
                row.forEach((rv, rid) => {
                  if (rv.node === toNode) captured = { p, id: rid };
                });
              });
            }
          }
          const route = w.choices.length ? ` · ${w.choices.join(' + ')}` : '';
          out.push({
            pieceIds: [id], from: v.progress, to: v.progress + s, steps: s,
            label: `Mover ${s}${route}`, captured, toNode,
            path: w.path.slice(1).map((node) => ({ node })),
          });
        }
      });
    });
    return out;
  }

  function snapshot() {
    const pieces = [];
    state.forEach((row, p) => row.forEach((v, id) =>
      pieces.push({ p, id, progress: v.progress, node: v.node })));
    const human = !players[current].isCpu;
    const legalPieces = human ? [...new Set(moves.flatMap((m) => m.pieceIds.map((id) => `${current}-${id}`)))] : [];
    const targets = [];
    if (human && selected !== null) {
      moves.forEach((m, i) => {
        if (m.pieceIds.includes(selected)) {
          targets.push({
            move: i, player: current, color: color(current),
            progress: m.to, node: m.toNode, capture: !!m.captured,
          });
        }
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
    await anim({
      type: 'move', player: current, pieceIds: m.pieceIds,
      from: m.from, to: m.to, toNode: m.toNode, path: m.path, captured: m.captured,
    });
    m.pieceIds.forEach((id) => {
      state[current][id] = { node: m.toNode, progress: m.to };
    });
    if (m.captured) state[m.captured.p][m.captured.id] = { node: 'PATIO', progress: -1 };
    if (m.exit || (remaining.length === 2 && m.steps === remaining[0] + remaining[1])) remaining = [];
    else remaining.splice(remaining.indexOf(m.steps), 1);
    busy = false;
    if (!remaining.length) { refresh(); setTimeout(nextTurn, 500); return; }
    afterChange();
  }

  function onEvent(msg) {
    if (msg.type === 'ready') {
      send({ type: 'setup', players, viewerColor: 'blue', followTurn: false, sound: true });
      refresh();
    } else if (msg.type === 'animDone' && waiters[msg.id]) {
      const w = waiters[msg.id]; delete waiters[msg.id]; w();
    } else if (msg.type === 'pieceTap' && msg.p === current && !players[current].isCpu && !busy) {
      const has = moves.some((m) => m.pieceIds.includes(msg.id));
      const exitMove = moves.find((m) => m.exit);
      if (has) selected = selected === msg.id ? null : msg.id;
      else if (state[current][msg.id].node === 'PATIO' && exitMove) selected = exitMove.pieceIds[0];
      refresh();
    } else if (msg.type === 'chooseMove') {
      play(msg.move);
    }
  }
  return onEvent;
}
