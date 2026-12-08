// Owner: Member 3 (Interface) — the single HTML page served by GuiServer.
// Plain HTML, CSS and JavaScript. The IBM Plex Sans font loads from Google
// Fonts when online; offline it falls back to the system font.

const guiPage = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Pharmacy Tracker</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
  :root {
    --bg: #f5f4f0; --panel: #ffffff; --soft: #faf9f6;
    --text: #1a1a1a; --body: #4a4a4a; --muted: #6f6f6b; --line: #e6e3dc;
    --green: #22513b; --green-hover: #1a3f2e; --green-bg: #eef4f0;
    --red: #b3261e; --red-bg: #fbecea;
    --amber: #9a4a00; --amber-bg: #fdf4e3;
    --grey: #5f5f5b; --grey-bg: #efeeea;
    --radius: 14px;
  }
  * { box-sizing: border-box; }
  [hidden] { display: none !important; }
  body { margin: 0; background: var(--bg); color: var(--text);
         font: 15px/1.5 "IBM Plex Sans", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
  button, input, select { font: inherit; }
  .wrap { max-width: 1200px; margin: 0 auto; padding: 0 24px; }

  /* ---- header ---- */
  header { background: var(--panel); border-bottom: 1px solid var(--line); border-top: 3px solid var(--text);
           position: sticky; top: 0; z-index: 5; }
  header .wrap { display: flex; align-items: center; gap: 24px; min-height: 68px; flex-wrap: wrap; padding-block: 8px; }
  .logo { display: flex; align-items: center; gap: 10px; font-size: 20px; font-weight: 700; letter-spacing: -.01em; }
  .logo .mark { width: 32px; height: 32px; border-radius: 8px; background: var(--green);
                display: grid; place-items: center; }
  .logo .accent { color: var(--green); }
  nav { display: flex; gap: 4px; flex: 1; justify-content: center; flex-wrap: wrap; }
  nav button { white-space: nowrap; background: none; border: 0; padding: 8px 12px; color: var(--muted); cursor: pointer;
               border-radius: 8px; font-weight: 500; }
  nav button:hover { color: var(--text); }
  nav button.active { color: var(--text); }
  nav .count { display: inline-block; min-width: 20px; padding: 0 6px; margin-left: 4px; border-radius: 999px;
               background: var(--grey-bg); color: var(--grey); font-size: 12px; line-height: 20px; text-align: center; }
  .head-right { display: flex; align-items: center; gap: 12px; }
  .unsaved { color: var(--amber); font-size: 13px; font-weight: 500; display: flex; align-items: center; gap: 6px; }
  .unsaved::before { content: ""; width: 7px; height: 7px; border-radius: 50%; background: var(--amber); }

  /* ---- buttons, inputs ---- */
  .btn { border: 1px solid var(--line); background: var(--panel); color: var(--text); border-radius: 9px;
         padding: 7px 14px; cursor: pointer; font-weight: 500; }
  .btn:hover { border-color: #cfcbc2; }
  .btn.primary { background: var(--green); border-color: var(--green); color: #fff; }
  .btn.primary:hover { background: var(--green-hover); }
  .btn.big { padding: 11px 22px; font-size: 16px; border-radius: 10px; }
  .btn.small { padding: 5px 11px; font-size: 13px; }
  input, select { color: var(--text); background: var(--panel); border: 1px solid var(--line);
                  border-radius: 9px; padding: 9px 12px; min-width: 0; }
  input:focus, select:focus { outline: 2px solid var(--green-bg); border-color: var(--green); }

  /* ---- hero ---- */
  .hero { display: grid; grid-template-columns: 1.35fr 1fr; gap: 56px; padding: 56px 0 48px; align-items: start; }
  .hero > * { min-width: 0; }
  .eyebrow { display: flex; align-items: center; gap: 10px; color: var(--body); font-size: 15px; }
  .eyebrow::before { content: ""; width: 8px; height: 8px; border-radius: 50%; background: var(--green); }
  .hero h1 { font-size: clamp(34px, 5vw, 58px); line-height: 1.08; letter-spacing: -.025em; margin: 18px 0 20px; }
  .hero h1 .accent { color: var(--green); }
  .hero p.lead { font-size: 18px; color: var(--body); margin: 0 0 28px; max-width: 560px; }
  .searchbar { display: flex; align-items: center; gap: 8px; background: var(--panel); border: 1px solid var(--line);
               border-radius: var(--radius); padding: 6px 6px 6px 18px; box-shadow: 0 1px 2px rgb(0 0 0 / .03); }
  .searchbar svg { flex: none; color: var(--muted); }
  .searchbar input { flex: 1; border: 0; font-size: 18px; padding: 10px 6px; background: transparent; }
  .searchbar input:focus { outline: none; }
  .searchbar:focus-within { border-color: var(--green); }
  .hero .fine { color: var(--muted); font-size: 13px; margin-top: 16px; overflow-wrap: anywhere; }

  /* ---- cards ---- */
  .card { background: var(--panel); border: 1px solid var(--line); border-radius: var(--radius);
          box-shadow: 0 8px 24px rgb(30 30 20 / .05); overflow: hidden; }
  .card-head { display: flex; justify-content: space-between; align-items: center; gap: 12px;
               padding: 18px 22px; border-bottom: 1px solid var(--line); }
  .card-head .k { color: var(--muted); font-size: 13px; }
  .card-head .t { font-size: 18px; font-weight: 600; }
  .card-foot { padding: 14px 22px; background: var(--soft); color: var(--muted); font-size: 13px;
               border-top: 1px solid var(--line); }
  .list-row { display: flex; justify-content: space-between; align-items: center; gap: 12px;
              padding: 14px 22px; border-bottom: 1px solid var(--line); }
  .list-row:last-child { border-bottom: 0; }
  .list-row .name { font-weight: 500; }
  .list-row .sub { color: var(--muted); font-size: 13px; }
  .card-body { padding: 20px 22px; }

  /* ---- pills ---- */
  .pill { display: inline-flex; align-items: center; gap: 6px; padding: 4px 11px; border-radius: 8px;
          font-size: 13px; font-weight: 500; white-space: nowrap; }
  .pill svg { width: 14px; height: 14px; }
  td.pills { white-space: normal; }
  td.pills .pill { margin: 2px 6px 2px 0; }
  .pill.ok { background: var(--green-bg); color: var(--green); }
  .pill.warn { background: var(--amber-bg); color: var(--amber); }
  .pill.bad { background: var(--red-bg); color: var(--red); }
  .pill.none { background: var(--grey-bg); color: var(--grey); }

  /* ---- stats band ---- */
  .stats { background: var(--panel); border-top: 1px solid var(--line); border-bottom: 1px solid var(--line); }
  .stats .wrap { display: grid; grid-template-columns: repeat(4, 1fr); }
  .stat { padding: 28px 24px; border-left: 1px solid var(--line); }
  .stat:first-child { border-left: 0; padding-left: 0; }
  .stat .k { color: var(--muted); font-size: 15px; }
  .stat .v { font-size: clamp(28px, 3.5vw, 44px); font-weight: 700; letter-spacing: -.02em;
             font-variant-numeric: tabular-nums; line-height: 1.15; margin-top: 6px; }

  /* ---- sections & tables ---- */
  section.page { padding: 40px 0 64px; }
  .section-title { display: flex; justify-content: space-between; align-items: end; gap: 16px; margin-bottom: 16px;
                   flex-wrap: wrap; }
  .section-title h2 { font-size: 26px; letter-spacing: -.015em; margin: 0; }
  .section-title p { color: var(--muted); margin: 4px 0 0; }
  .table-wrap { overflow-x: auto; }
  table { width: 100%; border-collapse: collapse; }
  th, td { text-align: left; padding: 13px 16px; border-bottom: 1px solid var(--line); vertical-align: middle; }
  th { color: var(--muted); font-weight: 500; font-size: 13px; background: var(--soft); }
  tbody tr:last-child > td { border-bottom: 0; }
  td.num, th.num { text-align: right; font-variant-numeric: tabular-nums; }
  td .sub { color: var(--muted); font-size: 13px; }
  tr.med { cursor: pointer; }
  tr.med:hover > td { background: var(--soft); }
  tr.detail > td { background: var(--soft); padding: 4px 16px 16px 40px; }
  tr.detail table th, tr.detail table td { background: none; border: 0; padding: 4px 12px 4px 0; font-size: 14px; }
  .actions { white-space: nowrap; text-align: right; }
  .actions .btn + .btn { margin-left: 6px; }
  .muted { color: var(--muted); }
  .expired td { color: var(--red); text-decoration: line-through; }
  .empty { padding: 28px 16px; text-align: center; color: var(--muted); }

  form.grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 14px; }
  form.grid label { display: flex; flex-direction: column; gap: 6px; font-size: 13px; color: var(--muted); font-weight: 500; }
  form.grid .full { grid-column: 1 / -1; }
  .hint { font-size: 12px; font-weight: 400; color: var(--muted); }
  input::placeholder { color: #a5a39c; }
  .two { display: grid; grid-template-columns: 1fr 1fr; gap: 20px; }

  dialog { border: 1px solid var(--line); border-radius: var(--radius); background: var(--panel); color: var(--text);
           padding: 24px; width: min(480px, calc(100vw - 32px)); box-shadow: 0 20px 50px rgb(0 0 0 / .15); }
  dialog::backdrop { background: rgb(26 26 26 / .35); }
  dialog h2 { margin: 0 0 6px; font-size: 20px; }
  dialog .row { display: flex; gap: 8px; justify-content: flex-end; margin-top: 18px; }
  dialog label { display: flex; flex-direction: column; gap: 6px; font-size: 13px; color: var(--muted); font-weight: 500; }
  #dispenseInfo.error { color: var(--red); }

  #toast { position: fixed; left: 50%; bottom: 24px; transform: translateX(-50%); max-width: calc(100vw - 32px);
           background: var(--text); color: #fff; padding: 12px 18px; border-radius: 10px;
           opacity: 0; transition: opacity .2s; pointer-events: none; z-index: 10; }
  #toast.show { opacity: 1; }
  #toast.error { background: var(--red); }
  ul.plain { margin: 8px 0 0; padding-left: 18px; }

  @media (max-width: 900px) {
    .hero { grid-template-columns: 1fr; gap: 32px; padding-top: 36px; }
    .stats .wrap { grid-template-columns: 1fr 1fr; }
    .stat:nth-child(3) { border-left: 0; padding-left: 0; }
    .stat:nth-child(n+3) { border-top: 1px solid var(--line); }
    .two { grid-template-columns: 1fr; }
  }
  @media (max-width: 640px) {
    .wrap { padding: 0 16px; }
    nav { order: 3; flex-basis: 100%; justify-content: flex-start; overflow-x: auto; flex-wrap: nowrap; }
    header .wrap { gap: 8px 16px; }
    .head-right { margin-left: auto; }
    .btn.big { padding: 9px 16px; font-size: 15px; }
    .stat { padding: 20px 12px; }
    .eyebrow { font-size: 13px; }
    .searchbar input { font-size: 16px; }
    .list-row { padding: 12px 16px; }
    .card-head { padding: 16px; }
  }
</style>
</head>
<body>
<header>
  <div class="wrap">
    <div class="logo">
      <span class="mark"><svg width="18" height="18" viewBox="0 0 18 18" aria-hidden="true">
        <path d="M6.5 1.5h5v5h5v5h-5v5h-5v-5h-5v-5h5z" fill="#fff"/></svg></span>
      <span>Pharmacy<span class="accent">Tracker</span></span>
    </div>
    <nav id="tabs">
      <button data-tab="inventory" class="active">Inventory</button>
      <button data-tab="alerts">Alerts<span class="count" id="alertCount">0</span></button>
      <button data-tab="reorders">Reorders<span class="count" id="reorderCount">0</span></button>
      <button data-tab="substitutes">Substitutes</button>
      <button data-tab="add">Add / Import</button>
    </nav>
    <div class="head-right">
      <span class="unsaved" id="unsaved" hidden>Unsaved</span>
      <button class="btn primary big" id="saveBtn">Save</button>
    </div>
  </div>
</header>

<div class="wrap">
  <section class="hero" id="hero">
    <div>
      <div class="eyebrow" id="eyebrow"></div>
      <h1>Track every batch. <span class="accent">Sell what expires first.</span></h1>
      <p class="lead">Search your stock, dispense first-expiry-first-out, and see at a glance
        which medicines are expired, running low or need reordering.</p>
      <form class="searchbar" id="heroSearch">
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
             stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>
        <input id="search" type="search" placeholder="Panadol" autocomplete="off" aria-label="Search medicines">
        <button class="btn primary big">Search</button>
      </form>
      <p class="fine" id="fileNote"></p>
    </div>

    <div class="card">
      <div class="card-head">
        <div><div class="k">Needs attention today</div><div class="t" id="attnTitle"></div></div>
        <button class="btn small" id="attnAll">View all</button>
      </div>
      <div id="attnList"></div>
      <div class="card-foot" id="attnFoot"></div>
    </div>
  </section>
</div>

<div class="stats"><div class="wrap" id="stats"></div></div>

<div class="wrap">
  <section class="page tab" id="tab-inventory">
    <div class="section-title">
      <div><h2>Inventory</h2><p id="invNote">Click a medicine to see its batches, first to expire first.</p></div>
    </div>
    <div class="card table-wrap"><table>
      <thead><tr><th>Medicine</th><th>Ingredient</th><th class="num">Usable</th><th>Status</th><th></th></tr></thead>
      <tbody id="invBody"></tbody>
    </table></div>
  </section>

  <section class="page tab" id="tab-alerts" hidden>
    <div class="section-title">
      <div><h2>Alerts</h2><p>Expired, out of stock, expiring soon and low stock, most urgent first.</p></div>
      <button class="btn" id="writeOffBtn">Write off expired stock</button>
    </div>
    <div class="card" id="alertList"></div>
  </section>

  <section class="page tab" id="tab-reorders" hidden>
    <div class="section-title">
      <div><h2>Reorder suggestions</h2><p>Based on the last 30 days of sales, soonest to run out first.</p></div>
    </div>
    <div class="card table-wrap"><table>
      <thead><tr><th>Medicine</th><th class="num">Have</th><th class="num">Sells / day</th>
        <th class="num">Days left</th><th class="num">Order</th></tr></thead>
      <tbody id="reorderBody"></tbody>
    </table></div>
  </section>

  <section class="page tab" id="tab-substitutes" hidden>
    <div class="section-title">
      <div><h2>Substitutes</h2><p>Every medicine with the same active ingredient, best stocked first.</p></div>
    </div>
    <form class="searchbar" id="subForm" style="margin-bottom:20px">
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
           stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>
      <input id="subQuery" placeholder="paracetamol, acetaminophen or MED-005" autocomplete="off">
      <button class="btn primary big">Find</button>
    </form>
    <div class="card" id="subList"><div class="empty">Enter an ingredient or a medicine id.</div></div>
  </section>

  <section class="page tab" id="tab-add" hidden>
    <div class="two">
      <div class="card">
        <div class="card-head"><div><div class="k">New product</div><div class="t">Add medicine</div></div></div>
        <div class="card-body">
          <form class="grid" id="medForm">
            <label>Brand name<input name="brandName" placeholder="Panadol" required></label>
            <label>Active ingredient<input name="activeIngredient" placeholder="Paracetamol" required></label>
            <label>Strength<input name="strength" placeholder="500 mg"></label>
            <label>Form<select name="form" id="formSelect"></select></label>
            <label>Reorder level<input name="reorderLevel" type="number" min="0" value="10" required></label>
            <div class="full"><button class="btn primary">Add medicine</button></div>
          </form>
        </div>
        <div class="card-foot">Then use “Add batch” in the inventory to stock it.</div>
      </div>
      <div class="card">
        <div class="card-head"><div><div class="k">Bulk</div><div class="t">Import CSV</div></div></div>
        <div class="card-body">
          <form class="grid" id="importForm">
            <label class="full">File path<input name="path" value="data/import_sample.csv"></label>
            <div class="full"><button class="btn primary">Import</button></div>
          </form>
          <div id="importResult" class="muted" style="margin-top:14px"></div>
        </div>
        <div class="card-foot">Parsed on a background isolate. Bad rows are listed, not imported.</div>
      </div>
    </div>
  </section>
</div>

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
    <label>Lot<input name="lot" placeholder="P-2405" required>
      <span class="hint">Lot or batch number printed on the box, next to the expiry date.</span></label>
    <label>Expiry<input name="expiry" type="date" required>
      <span class="hint">Expiry date printed on the box.</span></label>
    <label>Quantity<input name="quantity" type="number" min="1" placeholder="100" required>
      <span class="hint">Units received (tablets, bottles…).</span></label>
    <label>Cost price<input name="costPrice" type="number" min="0" step="0.01" placeholder="0.45" required>
      <span class="hint">Price you paid per unit, in $.</span></label>
    <label class="full">Supplier (optional)<input name="supplier" placeholder="Pharma Distributor Co."></label>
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
const money = (n) => '$' + n.toLocaleString('en-US', {minimumFractionDigits: 2, maximumFractionDigits: 2});
const num = (n) => n.toLocaleString('en-US');

const ICONS = {
  ok: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  warn: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
  bad: '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>',
};
const icon = (level) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"
  stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[level]}</svg>`;
// Labels are written in sentence case to match the design.
const nice = (label) => label.charAt(0) + label.slice(1).toLowerCase();
// Extra red pill when expired units are still on the shelf (not sellable).
const expiredPill = (m) => m.expiredUnits
  ? `<span class="pill bad" title="Use Write off expired stock in Alerts">${icon('bad')}${num(m.expiredUnits)} expired to remove</span>`
  : '';
const pill = (s) => `<span class="pill ${s.level}">${icon(s.level)}${esc(nice(s.label))}</span>`;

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
  $('eyebrow').textContent = `${num(s.medicines)} medicines · ${num(s.units)} usable units · today ${state.today}`;
  $('fileNote').textContent = `Inventory file: ${state.file}. Expiry warning window: ${state.warningDays} days.`;
  $('unsaved').hidden = !state.unsaved;
  $('alertCount').textContent = state.alerts.length;
  $('reorderCount').textContent = state.reorders.length;

  $('stats').innerHTML = [
    ['Medicines', num(s.medicines)], ['Usable units', num(s.units)],
    ['Stock value (cost)', money(s.stockValue)], ['Lost to expiry', money(s.expiredLoss)],
  ].map(([k, v]) => `<div class="stat"><div class="k">${k}</div><div class="v">${v}</div></div>`).join('');

  // "Needs attention" card: the five most urgent alerts.
  const top = state.alerts.slice(0, 5);
  $('attnTitle').textContent = state.alerts.length
    ? `${state.alerts.length} alert${state.alerts.length === 1 ? '' : 's'}` : 'All clear';
  $('attnList').innerHTML = top.map((a) => `<div class="list-row">
      <div><div class="name">${esc(a.name)}</div><div class="sub">${esc(a.detail)}</div></div>${pill(a)}</div>`
  ).join('') || '<div class="empty">Nothing needs attention.</div>';
  $('attnFoot').textContent = state.alerts.length > top.length
    ? `Showing the ${top.length} most urgent. ${state.alerts.length - top.length} more in Alerts.`
    : 'Statuses update as you dispense, restock and write off.';

  if (!$('formSelect').options.length) {
    $('formSelect').innerHTML = state.forms.map((f) => `<option>${esc(f)}</option>`).join('');
  }
  renderInventory();

  $('alertList').innerHTML = state.alerts.map((a) => `<div class="list-row">
      <div><div class="name">${esc(a.name)} <span class="sub">${esc(a.id)}</span></div>
      <div class="sub">${esc(a.detail)}</div></div>${pill(a)}</div>`
  ).join('') || '<div class="empty">No alerts. Everything is in stock and in date.</div>';

  $('reorderBody').innerHTML = state.reorders.map((r) =>
    `<tr><td>${esc(r.name)}<div class="sub">${esc(r.id)}</div></td><td class="num">${r.usable}</td>
     <td class="num">${r.avgDailySales.toFixed(1)}</td>
     <td class="num">${r.daysOfCover == null ? '<span class="muted">no sales</span>' : '~' + r.daysOfCover.toFixed(0)}</td>
     <td class="num"><b>${num(r.suggestedQty)}</b></td></tr>`
  ).join('') || '<tr><td colspan="5" class="empty">No reorders needed.</td></tr>';
}

function renderInventory() {
  const q = $('search').value.trim().toLowerCase();
  const rows = state.medicines.filter((m) => !q ||
    [m.id, m.name, m.ingredient].some((x) => x.toLowerCase().includes(q)));
  $('invNote').textContent = q
    ? `${rows.length} of ${state.medicines.length} medicines match “${$('search').value.trim()}”.`
    : 'Click a medicine to see its batches, first to expire first.';
  $('invBody').innerHTML = rows.map((m) => {
    const main = `<tr class="med" data-id="${esc(m.id)}">
      <td><b>${esc(m.name)}</b><div class="sub">${esc(m.id)}</div></td><td>${esc(m.ingredient)}</td>
      <td class="num">${num(m.usable)}</td><td class="pills">${pill(m.status)}${expiredPill(m)}</td>
      <td class="actions"><button class="btn small" data-act="dispense">Dispense</button><button
        class="btn small" data-act="batch">Add batch</button></td></tr>`;
    if (openRow !== m.id) return main;
    const batches = m.batches.map((b) =>
      `<tr class="${b.expired ? 'expired' : ''}"><td>${esc(b.lot)}</td><td>${b.expiry}</td>
       <td class="num">${b.quantity}</td><td class="num">${money(b.costPrice)}</td>
       <td>${esc(b.supplier || '')}</td></tr>`).join('');
    return main + `<tr class="detail"><td colspan="5">${m.batches.length ? `<table>
      <tr><th>Lot</th><th>Expiry</th><th class="num">Qty</th><th class="num">Unit cost</th><th>Supplier</th></tr>
      ${batches}</table>` : '<span class="muted">No batches.</span>'}
      <div class="sub" style="margin-top:6px">${esc(m.status.detail)} · reorder level ${m.reorderLevel}${m.expiredUnits ? ` · ${num(m.expiredUnits)} expired unit(s) still on the shelf: write them off in Alerts` : ''}</div></td></tr>`;
  }).join('') || '<tr><td colspan="5" class="empty">No medicines match.</td></tr>';
}

function substituteRows(list) {
  return list.map((x) => `<div class="list-row">
      <div><div class="name">${esc(x.name)} <span class="sub">${esc(x.id)}</span></div>
      <div class="sub">${esc(x.ingredient)} · ${num(x.inStock)} in stock</div></div>${pill(x.status)}</div>`
  ).join('') || '<div class="empty">No substitutes found.</div>';
}

function showTab(tab) {
  for (const b of $('tabs').children) b.classList.toggle('active', b.dataset.tab === tab);
  for (const sec of document.querySelectorAll('.tab')) sec.hidden = sec.id !== 'tab-' + tab;
}

// ---- events ---------------------------------------------------------------

$('tabs').addEventListener('click', (e) => {
  const b = e.target.closest('button');
  if (!b) return;
  showTab(b.dataset.tab);
  document.querySelector('#tab-' + b.dataset.tab).scrollIntoView({behavior: 'smooth', block: 'start'});
});

$('attnAll').addEventListener('click', () => {
  showTab('alerts');
  $('tab-alerts').scrollIntoView({behavior: 'smooth', block: 'start'});
});

$('search').addEventListener('input', () => { showTab('inventory'); renderInventory(); });
$('heroSearch').addEventListener('submit', (e) => {
  e.preventDefault();
  showTab('inventory');
  renderInventory();
  $('tab-inventory').scrollIntoView({behavior: 'smooth', block: 'start'});
});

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
  $('dispenseInfo').className = 'muted';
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
    $('dispenseInfo').className = 'error';
    $('dispenseInfo').textContent = err.message;
    const subs = await api('/api/substitutes?q=' + encodeURIComponent(current.id));
    $('dispenseSubs').innerHTML = '<p class="muted" style="margin:16px 0 8px">Substitutes</p>' +
      `<div class="card">${substituteRows(subs)}</div>`;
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
    $('subList').innerHTML = substituteRows(list);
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
