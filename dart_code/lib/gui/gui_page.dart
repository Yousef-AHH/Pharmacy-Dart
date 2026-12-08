// Owner: Member 3 (Interface) — the single HTML page served by GuiServer.
// Plain HTML, CSS and JavaScript; no external files, works offline.

const guiPage = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Pharmacy Tracker</title>
<style>
  :root {
    --bg: #f6f7f9; --panel: #ffffff; --text: #1c2430; --muted: #667085; --line: #e3e7ed;
    --accent: #0f766e; --accent-text: #ffffff;
    --bad: #b42318; --bad-bg: #fde8e6; --warn: #8a5a00; --warn-bg: #fdf1d6;
    --ok: #13703a; --ok-bg: #e2f5e9;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #12161c; --panel: #1b2129; --text: #e6e9ee; --muted: #98a2b3; --line: #2c3440;
      --accent: #2bb3a3; --accent-text: #0b1512;
      --bad: #ff8a80; --bad-bg: #3a1d1b; --warn: #f5c062; --warn-bg: #3a2e14;
      --ok: #7ad69b; --ok-bg: #173023;
    }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--text);
         font: 14px/1.45 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
  header { display: flex; flex-wrap: wrap; align-items: center; gap: 12px;
           padding: 14px 20px; background: var(--panel); border-bottom: 1px solid var(--line); }
  header h1 { font-size: 18px; margin: 0; }
  header .meta { color: var(--muted); }
  header .spacer { flex: 1; }
  main { max-width: 1100px; margin: 0 auto; padding: 16px; }
  .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 12px; }
  .stat { background: var(--panel); border: 1px solid var(--line); border-radius: 10px; padding: 12px 14px; }
  .stat .k { color: var(--muted); font-size: 12px; }
  .stat .v { font-size: 22px; font-weight: 600; font-variant-numeric: tabular-nums; }
  nav { display: flex; gap: 4px; margin: 18px 0 10px; flex-wrap: wrap; }
  nav button { background: none; border: 0; padding: 8px 12px; border-radius: 8px; color: var(--muted);
               font: inherit; cursor: pointer; }
  nav button.active { background: var(--panel); color: var(--text); font-weight: 600;
                      box-shadow: inset 0 0 0 1px var(--line); }
  .panel { background: var(--panel); border: 1px solid var(--line); border-radius: 10px; padding: 14px; }
  .toolbar { display: flex; gap: 8px; margin-bottom: 10px; flex-wrap: wrap; align-items: center; }
  input, select { font: inherit; color: var(--text); background: var(--bg); border: 1px solid var(--line);
                  border-radius: 8px; padding: 7px 10px; min-width: 0; }
  button.btn { font: inherit; border: 1px solid var(--line); background: var(--panel); color: var(--text);
               border-radius: 8px; padding: 6px 12px; cursor: pointer; }
  button.btn:hover { border-color: var(--accent); }
  button.primary { background: var(--accent); border-color: var(--accent); color: var(--accent-text); }
  .table-wrap { overflow-x: auto; }
  table { width: 100%; border-collapse: collapse; }
  th, td { text-align: left; padding: 8px; border-bottom: 1px solid var(--line); vertical-align: middle; }
  th { color: var(--muted); font-weight: 500; font-size: 12px; }
  td.num, th.num { text-align: right; font-variant-numeric: tabular-nums; }
  tr.med { cursor: pointer; }
  tr.med:hover { background: var(--bg); }
  tr.detail td { background: var(--bg); padding: 6px 8px 12px 28px; }
  tr.detail table td, tr.detail table th { border: 0; padding: 3px 8px; }
  .actions { white-space: nowrap; text-align: right; }
  .badge { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 600; }
  .badge.bad { background: var(--bad-bg); color: var(--bad); }
  .badge.warn { background: var(--warn-bg); color: var(--warn); }
  .badge.ok { background: var(--ok-bg); color: var(--ok); }
  .muted { color: var(--muted); }
  .expired { color: var(--bad); text-decoration: line-through; }
  .unsaved { color: var(--warn); font-weight: 600; }
  form.grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 10px; }
  form.grid label { display: flex; flex-direction: column; gap: 4px; font-size: 12px; color: var(--muted); }
  form.grid .full { grid-column: 1 / -1; }
  h2 { font-size: 15px; margin: 4px 0 12px; }
  dialog { border: 1px solid var(--line); border-radius: 12px; background: var(--panel); color: var(--text);
           padding: 18px; width: min(460px, calc(100vw - 32px)); }
  dialog::backdrop { background: rgb(0 0 0 / .35); }
  dialog .row { display: flex; gap: 8px; justify-content: flex-end; margin-top: 14px; }
  #toast { position: fixed; left: 50%; bottom: 20px; transform: translateX(-50%); max-width: calc(100vw - 32px);
           background: var(--text); color: var(--bg); padding: 10px 16px; border-radius: 10px;
           opacity: 0; transition: opacity .2s; pointer-events: none; }
  #toast.show { opacity: 1; }
  #toast.error { background: var(--bad); color: #fff; }
  ul.plain { margin: 8px 0 0; padding-left: 18px; }
</style>
</head>
<body>
<header>
  <h1>Pharmacy Tracker</h1>
  <span class="meta" id="meta"></span>
  <span class="spacer"></span>
  <span class="unsaved" id="unsaved" hidden>Unsaved changes</span>
  <button class="btn primary" id="saveBtn">Save</button>
</header>

<main>
  <section class="stats" id="stats"></section>

  <nav id="tabs">
    <button data-tab="inventory" class="active">Inventory</button>
    <button data-tab="alerts">Alerts</button>
    <button data-tab="reorders">Reorders</button>
    <button data-tab="substitutes">Substitutes</button>
    <button data-tab="add">Add / Import</button>
  </nav>

  <section class="panel tab" id="tab-inventory">
    <div class="toolbar">
      <input id="search" type="search" placeholder="Search by id, name or ingredient" style="flex:1">
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>Medicine</th><th>Ingredient</th><th class="num">Usable</th>
        <th>Status</th><th></th></tr></thead>
      <tbody id="invBody"></tbody>
    </table></div>
    <p class="muted" style="margin:10px 0 0">Click a row to see its batches (first to expire first).</p>
  </section>

  <section class="panel tab" id="tab-alerts" hidden>
    <div class="toolbar">
      <span class="spacer" style="flex:1"></span>
      <button class="btn" id="writeOffBtn">Write off expired stock</button>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>Status</th><th>ID</th><th>Medicine</th><th>Detail</th></tr></thead>
      <tbody id="alertBody"></tbody>
    </table></div>
  </section>

  <section class="panel tab" id="tab-reorders" hidden>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>Medicine</th><th class="num">Have</th><th class="num">Sells / day</th>
        <th class="num">Days left</th><th class="num">Order</th></tr></thead>
      <tbody id="reorderBody"></tbody>
    </table></div>
  </section>

  <section class="panel tab" id="tab-substitutes" hidden>
    <form class="toolbar" id="subForm">
      <input id="subQuery" placeholder="Ingredient (e.g. paracetamol) or medicine id" style="flex:1">
      <button class="btn primary">Find</button>
    </form>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>Medicine</th><th>Ingredient</th><th class="num">In stock</th><th>Status</th></tr></thead>
      <tbody id="subBody"><tr><td colspan="5" class="muted">Enter an ingredient to search.</td></tr></tbody>
    </table></div>
  </section>

  <section class="tab" id="tab-add" hidden>
    <div class="panel">
      <h2>Add medicine</h2>
      <form class="grid" id="medForm">
        <label>Brand name<input name="brandName" required></label>
        <label>Active ingredient<input name="activeIngredient" required></label>
        <label>Strength<input name="strength" placeholder="500 mg"></label>
        <label>Form<select name="form" id="formSelect"></select></label>
        <label>Reorder level<input name="reorderLevel" type="number" min="0" value="10" required></label>
        <div class="full"><button class="btn primary">Add medicine</button>
          <span class="muted">Then use "Add batch" in the inventory to stock it.</span></div>
      </form>
    </div>
    <div class="panel" style="margin-top:12px">
      <h2>Import CSV</h2>
      <form class="toolbar" id="importForm">
        <input name="path" value="data/import_sample.csv" style="flex:1">
        <button class="btn primary">Import</button>
      </form>
      <div id="importResult" class="muted"></div>
    </div>
  </section>
</main>

<dialog id="dispenseDlg">
  <form method="dialog" id="dispenseForm">
    <h2 id="dispenseTitle"></h2>
    <p class="muted" id="dispenseInfo"></p>
    <label>Quantity <input name="quantity" type="number" min="1" required autofocus></label>
    <div id="dispenseSubs"></div>
    <div class="row">
      <button class="btn" value="cancel" formnovalidate>Close</button>
      <button class="btn primary" value="ok">Dispense</button>
    </div>
  </form>
</dialog>

<dialog id="batchDlg">
  <form method="dialog" id="batchForm" class="grid">
    <h2 class="full" id="batchTitle"></h2>
    <label>Lot<input name="lot" required></label>
    <label>Expiry<input name="expiry" type="date" required></label>
    <label>Quantity<input name="quantity" type="number" min="1" required></label>
    <label>Cost price<input name="costPrice" type="number" min="0" step="0.01" required></label>
    <label class="full">Supplier (optional)<input name="supplier"></label>
    <div class="row full">
      <button class="btn" value="cancel" formnovalidate>Cancel</button>
      <button class="btn primary" value="ok">Add batch</button>
    </div>
  </form>
</dialog>

<div id="toast"></div>

<script>
let state = null;
let openRow = null;
let current = null; // medicine the open dialog is for

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) =>
  ({'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'}[c]));
const money = (n) => '$' + n.toFixed(2);
const badge = (s) => `<span class="badge ${s.level}">${esc(s.label)}</span>`;

async function api(path, body) {
  const res = await fetch(path, body === undefined ? {} : {
    method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || res.statusText);
  return data;
}

let toastTimer;
function toast(msg, error = false) {
  const t = $('toast');
  t.textContent = msg;
  t.className = 'show' + (error ? ' error' : '');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.className = '', error ? 6000 : 3500);
}

async function refresh() {
  state = await api('/api/state');
  render();
}

function render() {
  const s = state.summary;
  $('meta').textContent = `Today ${state.today} · ${state.file}`;
  $('unsaved').hidden = !state.unsaved;
  $('stats').innerHTML = [
    ['Medicines', s.medicines], ['Usable units', s.units],
    ['Stock value (cost)', money(s.stockValue)], ['Lost to expiry', money(s.expiredLoss)],
  ].map(([k, v]) => `<div class="stat"><div class="k">${k}</div><div class="v">${v}</div></div>`).join('');

  $('tabs').querySelector('[data-tab=alerts]').textContent = `Alerts (${state.alerts.length})`;
  $('tabs').querySelector('[data-tab=reorders]').textContent = `Reorders (${state.reorders.length})`;
  if (!$('formSelect').options.length) {
    $('formSelect').innerHTML = state.forms.map((f) => `<option>${esc(f)}</option>`).join('');
  }
  renderInventory();

  $('alertBody').innerHTML = state.alerts.map((a) =>
    `<tr><td>${badge(a)}</td><td>${esc(a.id)}</td><td>${esc(a.name)}</td><td>${esc(a.detail)}</td></tr>`
  ).join('') || '<tr><td colspan="4" class="muted">No alerts.</td></tr>';

  $('reorderBody').innerHTML = state.reorders.map((r) =>
    `<tr><td>${esc(r.id)}</td><td>${esc(r.name)}</td><td class="num">${r.usable}</td>
     <td class="num">${r.avgDailySales.toFixed(1)}</td>
     <td class="num">${r.daysOfCover == null ? '<span class="muted">no sales</span>' : '~' + r.daysOfCover.toFixed(0)}</td>
     <td class="num"><b>${r.suggestedQty}</b></td></tr>`
  ).join('') || '<tr><td colspan="6" class="muted">No reorders needed.</td></tr>';
}

function renderInventory() {
  const q = $('search').value.trim().toLowerCase();
  const rows = state.medicines.filter((m) => !q ||
    [m.id, m.name, m.ingredient].some((x) => x.toLowerCase().includes(q)));
  $('invBody').innerHTML = rows.map((m) => {
    const main = `<tr class="med" data-id="${esc(m.id)}">
      <td>${esc(m.id)}</td><td>${esc(m.name)}</td><td>${esc(m.ingredient)}</td>
      <td class="num">${m.usable}</td><td>${badge(m.status)}</td>
      <td class="actions"><button class="btn" data-act="dispense">Dispense</button>
        <button class="btn" data-act="batch">Add batch</button></td></tr>`;
    if (openRow !== m.id) return main;
    const batches = m.batches.map((b) =>
      `<tr class="${b.expired ? 'expired' : ''}"><td>${esc(b.lot)}</td><td>${b.expiry}</td>
       <td class="num">${b.quantity}</td><td class="num">${money(b.costPrice)}</td>
       <td>${esc(b.supplier || '')}</td></tr>`).join('');
    return main + `<tr class="detail"><td colspan="6">${m.batches.length ? `<table>
      <tr><th>Lot</th><th>Expiry</th><th class="num">Qty</th><th class="num">Cost</th><th>Supplier</th></tr>
      ${batches}</table>` : '<span class="muted">No batches.</span>'}
      <div class="muted">${esc(m.status.detail)} · reorder level ${m.reorderLevel}</div></td></tr>`;
  }).join('') || '<tr><td colspan="6" class="muted">No medicines match.</td></tr>';
}

function substitutesTable(list) {
  if (!list.length) return '<p class="muted">No substitutes found.</p>';
  return `<table><tr><th>Medicine</th><th class="num">In stock</th><th>Status</th></tr>` +
    list.map((x) => `<tr><td>${esc(x.id)} ${esc(x.name)}</td><td class="num">${x.inStock}</td>
      <td>${badge(x.status)}</td></tr>`).join('') + '</table>';
}

// ---- events ---------------------------------------------------------------

$('tabs').addEventListener('click', (e) => {
  const tab = e.target.dataset.tab;
  if (!tab) return;
  for (const b of $('tabs').children) b.classList.toggle('active', b === e.target);
  for (const sec of document.querySelectorAll('.tab')) sec.hidden = sec.id !== 'tab-' + tab;
});

$('search').addEventListener('input', renderInventory);

$('invBody').addEventListener('click', (e) => {
  const row = e.target.closest('tr.med');
  if (!row) return;
  const m = state.medicines.find((x) => x.id === row.dataset.id);
  const act = e.target.dataset.act;
  if (act === 'dispense') return openDispense(m);
  if (act === 'batch') return openBatch(m);
  openRow = openRow === m.id ? null : m.id;
  renderInventory();
});

function openDispense(m) {
  current = m;
  $('dispenseTitle').textContent = 'Dispense ' + m.name;
  $('dispenseInfo').textContent = `${m.usable} usable unit(s). Taken from the lot that expires first.`;
  $('dispenseSubs').innerHTML = '';
  $('dispenseForm').reset();
  $('dispenseDlg').showModal();
}

$('dispenseForm').addEventListener('submit', async (e) => {
  if (e.submitter?.value !== 'ok') return;
  e.preventDefault();
  const quantity = Number(new FormData(e.target).get('quantity'));
  try {
    const r = await api('/api/dispense', {id: current.id, quantity});
    $('dispenseDlg').close();
    toast(r.message);
    await refresh();
  } catch (err) {
    $('dispenseInfo').textContent = err.message;
    const subs = await api('/api/substitutes?q=' + encodeURIComponent(current.id));
    $('dispenseSubs').innerHTML = '<h2 style="margin-top:12px">Substitutes</h2>' + substitutesTable(subs);
  }
});

function openBatch(m) {
  current = m;
  $('batchTitle').textContent = 'Add batch to ' + m.name;
  $('batchForm').reset();
  $('batchDlg').showModal();
}

$('batchForm').addEventListener('submit', async (e) => {
  if (e.submitter?.value !== 'ok') return;
  e.preventDefault();
  const body = Object.fromEntries(new FormData(e.target));
  try {
    const r = await api('/api/batch', {...body, id: current.id});
    $('batchDlg').close();
    toast(r.message);
    await refresh();
  } catch (err) { toast(err.message, true); }
});

$('writeOffBtn').addEventListener('click', async () => {
  if (!confirm('Remove every expired batch from stock?')) return;
  try { toast((await api('/api/writeoff', {})).message); await refresh(); }
  catch (err) { toast(err.message, true); }
});

$('subForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  try {
    const list = await api('/api/substitutes?q=' + encodeURIComponent($('subQuery').value));
    $('subBody').innerHTML = list.map((x) =>
      `<tr><td>${esc(x.id)}</td><td>${esc(x.name)}</td><td>${esc(x.ingredient)}</td>
       <td class="num">${x.inStock}</td><td>${badge(x.status)}</td></tr>`).join('') ||
      '<tr><td colspan="5" class="muted">Nothing found.</td></tr>';
  } catch (err) { toast(err.message, true); }
});

$('medForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  try {
    const r = await api('/api/medicine', Object.fromEntries(new FormData(e.target)));
    toast(r.message);
    e.target.reset();
    await refresh();
  } catch (err) { toast(err.message, true); }
});

$('importForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  try {
    const r = await api('/api/import', Object.fromEntries(new FormData(e.target)));
    $('importResult').innerHTML = esc(r.message) +
      (r.errors.length ? '<ul class="plain">' + r.errors.map((x) => `<li>${esc(x)}</li>`).join('') + '</ul>' : '');
    await refresh();
  } catch (err) { toast(err.message, true); }
});

$('saveBtn').addEventListener('click', async () => {
  try { toast((await api('/api/save', {})).message); await refresh(); }
  catch (err) { toast(err.message, true); }
});

window.addEventListener('beforeunload', (e) => { if (state?.unsaved) e.preventDefault(); });

refresh().catch((err) => toast(err.message, true));
</script>
</body>
</html>
''';
