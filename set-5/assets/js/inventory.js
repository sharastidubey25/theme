/* FixPapa · Set 5 · My Account › Inventory (account.html#inventory)
   Mirrors the live fixpapa.com/account/inventory flow in the Set 5 theme:
   - one card per "system": a main device assigned to a user (name, designation, mobile, email, employee ID,
     department / location, branch) plus its other items (sub inventories: monitor, keyboard, UPS …)
   - Add device / Edit / Add other item open one dialog: assigned to → device (category, brand, serial, auto SKU and the
     category's own spec fields, same rules as the live form) → warranty status + dates, antivirus status
   - Upload inventory: download master data + format, then upload a filled .xlsx / .csv
   - Book a service call opens the repair booking with category, brand and serial filled in
   - Firm / government accounts (not sub users) also filter by branch and user, like the live page.
   Field names follow the live API (device_user_full_name, product_category_name, warranty_end_on …).
   Demo mode keeps devices in localStorage 'fp-inventory' (seeded with samples). A backend plugs in through
   window.FPInventoryApi = { list(), add(item), update(item), upload(file, { branchID, subCustomerID }) → Promise<{ added }>,
   branches(), subUsers(), masterUrl, formatUrl } (functions return Promises; masterUrl / formatUrl are optional links). */
(() => {
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const panel = $('#p-inventory'); if (!panel) return;
  const esc = (v) => String(v == null ? '' : v).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const toast = (m) => (window.FPAccountToast ? FPAccountToast(m) : console.log(m));
  const load = (k, d) => { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } };
  const save = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} };

  /* ---------- catalogue: categories, icons, brands, spec fields (live rules) ---------- */
  const CATS = [
    ['Laptop', 'i-laptop'], ['Desktop', 'i-desktop'], ['Monitor', 'i-monitor'], ['Printer', 'i-printer'], ['Plotter', 'i-printer'],
    ['Projector', 'i-projector'], ['CCTV', 'i-cctv'], ['Security Systems', 'i-finger'], ['Networking', 'i-network'],
    ['Power Solution', 'i-ups'], ['Storage Devices', 'i-server'], ['Keyboard & Mouse', 'i-box'], ['Other', 'i-box']
  ];
  const ICON = Object.fromEntries(CATS);
  const BRANDS = {
    Laptop: 'Dell,HP,Lenovo,Apple,Asus,Acer,MSI,Microsoft', Desktop: 'Dell,HP,Lenovo,Acer,Asus,HCL,Apple', Monitor: 'Dell,HP,Lenovo,Samsung,LG,Acer,Asus,BenQ',
    Printer: 'HP,Canon,Epson,Brother,Samsung,Kyocera', Plotter: 'HP,Canon,Epson', Projector: 'Epson,BenQ,Sony,ViewSonic,HP',
    CCTV: 'CP Plus,Hikvision,Dahua,Godrej', 'Security Systems': 'Hikvision,CP Plus,ZKTeco,eSSL,Matrix', Networking: 'Cisco,TP-Link,D-Link,Netgear,Ubiquiti,Juniper',
    'Power Solution': 'APC,Luminous,Microtek,Numeric,V-Guard', 'Storage Devices': 'Synology,WD,Seagate,QNAP,Dell', 'Keyboard & Mouse': 'Logitech,Dell,HP,Lenovo,Zebronics', Other: ''
  };
  // [field, label, placeholder | options, categories]
  const L = 'Laptop', D = 'Desktop', SS = 'Security Systems';
  const SPECS = [
    ['processor', 'Processor', 'e.g. Intel Core i5-1135G7', [L, D]],
    ['ram', 'RAM', 'e.g. 16 GB', [L, D, SS]],
    ['storage', 'Storage', 'e.g. 512 GB SSD', [L, D, 'Storage Devices', SS]],
    ['graphic_card', 'Graphic card', 'e.g. Intel Iris Xe', [L, D]],
    ['screen_size', 'Screen size', 'e.g. 14 inch', [L, 'Monitor']],
    ['screen_type', 'Screen type', [['touch', 'Touch Screen'], ['non_touch', 'Non Touch']], [L, 'Monitor']],
    ['printer_type', 'Printer type', [['Ink Jet', 'Ink Jet'], ['Laser Jet', 'Laser Jet'], ['Dot Matrix', 'Dot Matrix'], ['POS Printer', 'POS Printer']], ['Printer']],
    ['printer_cartridge', 'Printer cartridge', 'e.g. HP 88A', ['Printer']],
    ['ups_type', 'UPS type', [['online', 'Online'], ['offline', 'Offline']], ['Power Solution']],
    ['ups_capacity', 'UPS capacity', 'e.g. 1 kVA', ['Power Solution']],
    ['camera_resolution', 'CCTV resolution', 'e.g. 4 MP', ['CCTV', SS]],
    ['camera_chanel', 'CCTV channels', 'e.g. 8', ['CCTV', SS]],
    ['projector_type', 'Projector type', [['VGA', 'VGA'], ['HGA', 'HGA'], ['Full HD', 'Full HD'], ['4K', '4K']], ['Projector']],
    ['projector_lumen', 'Projector lumen', 'e.g. 3600', ['Projector']],
    ['network_device_type', 'Network device', [['LAN', 'LAN'], ['Wi-Fi', 'Wi-Fi'], ['Router', 'Router'], ['Switch', 'Switch'], ['Access Point', 'Access Point']], ['Networking']],
    ['ip_address', 'IP address', 'e.g. 192.168.1.24', [L, D, 'Printer', 'Plotter', 'Networking', 'CCTV', SS]]
  ];
  const AV_CATS = [L, D];
  const WAR = { active: 'Active', expired: 'Expired', blocked: 'Blocked', not_applicable: 'Not applicable' };
  const AV = { active: 'Active', expired: 'Expired', not_installed: 'Not installed', not_required: 'Not required' };
  const LABEL = Object.fromEntries(SPECS.map(([f, l, p]) => [f, l]));
  const OPT = Object.fromEntries(SPECS.filter((s) => Array.isArray(s[2])).map(([f, , o]) => [f, Object.fromEntries(o)]));
  // inventory category → repair booking category (repair.html ?device=…)
  const REPAIR = { Laptop: 'Laptop', Desktop: 'Desktop', Monitor: 'Monitor', Printer: 'Printer', Plotter: 'Printer', Projector: 'Projector', CCTV: 'CCTV',
    'Security Systems': 'Biometric', Networking: 'Networking / LAN', 'Power Solution': 'UPS', 'Storage Devices': 'Server' };

  /* ---------- dates ---------- */
  const day = 864e5, today = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return d; };
  const iso = (d) => new Date(d.getTime() - d.getTimezoneOffset() * 6e4).toISOString().slice(0, 10);
  const plus = (n) => iso(new Date(today().getTime() + n * day));
  const fmt = (s) => (s ? new Date(s + 'T00:00').toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : '');
  const daysLeft = (s) => Math.round((new Date(s + 'T00:00') - today()) / day);
  // effective warranty: an "active" warranty whose end date has passed counts as expired
  const war = (it) => {
    if (it.warranty_status === 'active' && it.warranty_end_on) {
      const n = daysLeft(it.warranty_end_on);
      if (n < 0) return { k: 'expired', t: 'Expired', sub: `on ${fmt(it.warranty_end_on)}` };
      if (n <= 30) return { k: 'soon', t: n === 0 ? 'Ends today' : `${n} day${n > 1 ? 's' : ''} left`, sub: `till ${fmt(it.warranty_end_on)}` };
      return { k: 'active', t: 'Active', sub: `till ${fmt(it.warranty_end_on)}` };
    }
    const k = it.warranty_status || 'not_applicable';
    return { k, t: WAR[k] || 'Not applicable', sub: k === 'expired' && it.warranty_end_on ? `on ${fmt(it.warranty_end_on)}` : '' };
  };

  /* ---------- demo store + api ---------- */
  const KEY = 'fp-inventory', CUSTOMER = 1042;
  const DEMO_BRANCHES = [{ id: 'b-hq', name: 'Head Office', city: 'Jaipur' }, { id: 'b-mn', name: 'Malviya Nagar', city: 'Jaipur' }];
  const DEMO_USERS = [
    { id: 'u1', full_name: 'Rahul Verma', mobile: '9876543210', email: 'rahul.verma@example.com', designation: 'IT Admin' },
    { id: 'u2', full_name: 'Neha Sharma', mobile: '9829012345', email: 'neha.sharma@example.com', designation: 'Accounts Manager' },
    { id: 'u3', full_name: 'Front Desk', mobile: '9414098765', email: '', designation: 'Reception' }
  ];
  const seed = () => {
    const u = (id, extra) => { const s = DEMO_USERS.find((x) => x.id === id); return { sub_customer_id: id, device_user_full_name: s.full_name, device_user_mobile: s.mobile, device_user_email: s.email, device_user_designation: s.designation, ...extra }; };
    return [
      { id: 1, sku: `FXP_CUS_${CUSTOMER}_INV_1`, branch_id: 'b-hq', ...u('u1', { device_user_employee_id: 'EMP-104', department: 'IT, 1st floor' }),
        product_category_name: 'Laptop', brand_name: 'Dell', serial_number: '5CD2147XQ9', processor: 'Intel Core i5-1135G7', ram: '16 GB', storage: '512 GB SSD',
        graphic_card: 'Intel Iris Xe', screen_size: '14 inch', screen_type: 'non_touch', ip_address: '192.168.1.24', antivirus_status: 'active',
        warranty_status: 'active', warranty_start_on: plus(-420), warranty_end_on: plus(310),
        sub_inventories: [
          { id: 11, sku: `FXP_CUS_${CUSTOMER}_INV_1-1`, product_category_name: 'Monitor', brand_name: 'Dell', serial_number: 'CN0P2422H7', screen_size: '24 inch', screen_type: 'non_touch', warranty_status: 'active', warranty_start_on: plus(-715), warranty_end_on: plus(15) },
          { id: 12, sku: `FXP_CUS_${CUSTOMER}_INV_1-2`, product_category_name: 'Keyboard & Mouse', brand_name: 'Logitech', serial_number: 'MK270-88213', warranty_status: 'not_applicable' }
        ] },
      { id: 2, sku: `FXP_CUS_${CUSTOMER}_INV_2`, branch_id: 'b-mn', ...u('u2', { device_user_employee_id: 'EMP-117', department: 'Accounts' }),
        product_category_name: 'Printer', brand_name: 'HP', serial_number: 'VNB3K12345', printer_type: 'Laser Jet', printer_cartridge: 'HP 88A', ip_address: '192.168.1.50',
        warranty_status: 'expired', warranty_start_on: plus(-800), warranty_end_on: plus(-70), sub_inventories: [] },
      { id: 3, sku: `FXP_CUS_${CUSTOMER}_INV_3`, branch_id: 'b-hq', ...u('u3', { department: 'Reception, ground floor' }),
        product_category_name: 'CCTV', brand_name: 'Hikvision', serial_number: 'DS7208-HQHI', camera_resolution: '4 MP', camera_chanel: '8', ip_address: '192.168.1.80',
        warranty_status: 'active', warranty_start_on: plus(-200), warranty_end_on: plus(530),
        sub_inventories: [{ id: 31, sku: `FXP_CUS_${CUSTOMER}_INV_3-1`, product_category_name: 'Power Solution', brand_name: 'APC', serial_number: 'BX1100C-IN7', ups_type: 'offline', ups_capacity: '1.1 kVA', warranty_status: 'blocked' }] }
    ];
  };
  let items = load(KEY, null); if (!Array.isArray(items)) { items = seed(); save(KEY, items); }
  const persist = () => save(KEY, items);
  const nextId = () => Math.max(0, ...items.flatMap((m) => [m.id, ...(m.sub_inventories || []).map((s) => s.id)])) + 1;
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const demoBranches = () => { const own = load('fp-addresses', []).filter((a) => a.kind === 'branch').map((a) => ({ id: a.id, name: a.branch, city: a.city })); return own.length ? own : DEMO_BRANCHES; };
  const api = window.FPInventoryApi || {
    list: () => Promise.resolve(items),
    add: async (it) => {
      await wait(350); const id = nextId();
      if (it.main_inventory_id) {
        const m = items.find((x) => x.id === it.main_inventory_id);
        m.sub_inventories = m.sub_inventories || [];
        m.sub_inventories.push({ ...it, id, sku: it.sku || `${m.sku}-${m.sub_inventories.length + 1}` });
      } else items.push({ ...it, id, sku: it.sku || `FXP_CUS_${CUSTOMER}_INV_${items.length + 1}`, sub_inventories: [] });
      persist(); return items;
    },
    update: async (it) => {
      await wait(350);
      if (it.main_inventory_id) { const m = items.find((x) => x.id === it.main_inventory_id); m.sub_inventories = m.sub_inventories.map((s) => (s.id === it.id ? { ...s, ...it } : s)); }
      else items = items.map((m) => (m.id === it.id ? { ...m, ...it, sub_inventories: m.sub_inventories } : m));
      persist(); return items;
    },
    upload: async (file, opts) => {
      await wait(700);
      if (!/\.csv$/i.test(file.name)) throw new Error('Excel files are read by the server. In this preview, upload the CSV format.');
      const rows = parseCsv(await file.text()); if (!rows.length) throw new Error('The sheet has no device rows.');
      const groups = new Map();
      rows.forEach((r) => { const k = (r.device_user_full_name || '') + '|' + (r.device_user_mobile || ''); if (!groups.has(k)) groups.set(k, []); groups.get(k).push(r); });
      let added = 0;
      for (const list of groups.values()) {
        const [main, ...rest] = list; const id = nextId();
        const m = { ...main, branch_id: opts.branchID || main.branch_id || '', sub_customer_id: opts.subCustomerID || '', id, sku: `FXP_CUS_${CUSTOMER}_INV_${items.length + 1}`, sub_inventories: [] };
        items.push(m); added++;
        rest.forEach((r, i) => { m.sub_inventories.push({ ...r, id: nextId(), sku: `${m.sku}-${i + 1}` }); added++; });
      }
      persist(); return { added, items };
    },
    branches: () => Promise.resolve(demoBranches()),
    subUsers: () => Promise.resolve(load('fp-sub-users', DEMO_USERS))
  };

  /* ---------- spreadsheet format (CSV) ---------- */
  const COLS = [['device_user_full_name', 'User Name'], ['device_user_mobile', 'User Mobile'], ['device_user_email', 'User Email'], ['device_user_designation', 'Designation'],
    ['device_user_employee_id', 'Employee ID'], ['department', 'Department'], ['product_category_name', 'Product Category'], ['brand_name', 'Brand'], ['serial_number', 'Serial Number'],
    ...SPECS.map(([f, l]) => [f, l]), ['antivirus_status', 'Antivirus Status'], ['warranty_status', 'Warranty Status'], ['warranty_start_on', 'Warranty Start (YYYY-MM-DD)'], ['warranty_end_on', 'Warranty End (YYYY-MM-DD)']];
  const csvCell = (v) => (/[",\n]/.test(v) ? `"${String(v).replace(/"/g, '""')}"` : v);
  function parseCsv(text) {
    const out = []; let row = [], cell = '', q = false;
    for (let i = 0; i < text.length; i++) {
      const c = text[i];
      if (q) { if (c === '"' && text[i + 1] === '"') { cell += '"'; i++; } else if (c === '"') q = false; else cell += c; }
      else if (c === '"') q = true; else if (c === ',') { row.push(cell); cell = ''; }
      else if (c === '\n' || c === '\r') { if (c === '\r' && text[i + 1] === '\n') i++; row.push(cell); out.push(row); row = []; cell = ''; }
      else cell += c;
    }
    if (cell || row.length) { row.push(cell); out.push(row); }
    const [head, ...body] = out.filter((r) => r.some((c) => c.trim()));
    if (!head) return [];
    const byLabel = Object.fromEntries(COLS.map(([f, l]) => [l.toLowerCase(), f]));
    const keys = head.map((h) => byLabel[h.trim().toLowerCase()] || h.trim());
    const lower = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v.toLowerCase().replace(/\s+/g, '_')]));
    const warMap = lower(Object.fromEntries(Object.entries(WAR).map(([k, v]) => [v, k]))), avMap = lower(Object.fromEntries(Object.entries(AV).map(([k, v]) => [v, k])));
    return body.map((r) => {
      const o = {}; keys.forEach((k, i) => { o[k] = (r[i] || '').trim(); });
      const w = (o.warranty_status || '').toLowerCase().replace(/\s+/g, '_'); o.warranty_status = WAR[w] ? w : (Object.keys(warMap).find((k) => warMap[k] === w) || 'not_applicable');
      const a = (o.antivirus_status || '').toLowerCase().replace(/\s+/g, '_'); o.antivirus_status = AV[a] ? a : (Object.keys(avMap).find((k) => avMap[k] === a) || '');
      return o;
    }).filter((o) => o.product_category_name && o.serial_number);
  }
  const download = (name, text) => {
    const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob(['﻿' + text], { type: 'text/csv;charset=utf-8' })); a.download = name;
    document.body.appendChild(a); a.click(); setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 500);
  };
  $('#invMaster').addEventListener('click', () => {
    if (api.masterUrl) return void open(api.masterUrl, '_blank');
    download('inventory_master_data.csv', ['Product Category,Brand', ...CATS.flatMap(([c]) => (BRANDS[c] ? BRANDS[c].split(',') : ['(any)']).map((b) => `${csvCell(c)},${csvCell(b)}`))].join('\n'));
  });
  $('#invFormat').addEventListener('click', () => {
    if (api.formatUrl) return void open(api.formatUrl, '_blank');
    const ex = { device_user_full_name: 'Rahul Verma', device_user_mobile: '9876543210', product_category_name: 'Laptop', brand_name: 'Dell', serial_number: '5CD2147XQ9', processor: 'Intel Core i5', ram: '8 GB', storage: '512 GB SSD', antivirus_status: 'Active', warranty_status: 'Active', warranty_start_on: plus(-30), warranty_end_on: plus(335) };
    download('inventory_format.csv', [COLS.map(([, l]) => csvCell(l)).join(','), COLS.map(([f]) => csvCell(ex[f] || '')).join(',')].join('\n'));
  });

  /* ---------- account type, branches, users ---------- */
  let profile = load('fp-profile', null) || load('fp-auth', {}), branches = [], users = [];
  const isBiz = () => profile.type && profile.type !== 'individual' && !profile.is_sub_customer;
  const branchName = (id) => (branches.find((b) => b.id === id) || {}).name || '';
  const branchCity = (id) => (branches.find((b) => b.id === id) || {}).city || '';
  const opts = (list, first, val = (x) => x.id, txt = (x) => x.name) => `<option value="">${first}</option>` + list.map((x) => `<option value="${esc(val(x))}">${esc(txt(x))}</option>`).join('');
  function fillPickers() {
    $$('[data-biz-only]').forEach((el) => { el.hidden = !isBiz(); });
    const keepB = $('#invBranch').value, keepU = $('#invUser').value;
    $('#invBranch').innerHTML = opts(branches, 'All branches'); $('#invBranch').value = keepB;
    const names = [...new Set(items.map((m) => m.device_user_full_name).filter(Boolean))].sort();
    $('#invUser').innerHTML = opts(names.map((n) => ({ id: n, name: n })), 'All users'); $('#invUser').value = keepU;
    F('branch_id').innerHTML = opts(branches, 'Select branch', (b) => b.id, (b) => `${b.name}${b.city ? ' · ' + b.city : ''}`);
    F('sub_customer_id').innerHTML = opts(users, 'Select user', (u) => u.id, (u) => `${u.full_name}${u.designation ? ' · ' + u.designation : ''}`);
    $('#invUpBranch').innerHTML = F('branch_id').innerHTML; $('#invUpUser').innerHTML = F('sub_customer_id').innerHTML;
  }
  document.addEventListener('fp:profile', (e) => { profile = e.detail || {}; fillPickers(); render(); });

  /* ---------- filters ---------- */
  const cats = [...new Set(CATS.map(([c]) => c))];
  $('#invCat').innerHTML += cats.map((c) => `<option>${esc(c)}</option>`).join('');
  const flt = { q: '', cat: '', war: '', branch: '', user: '' };
  const IDS = { q: '#invQ', cat: '#invCat', war: '#invWar', branch: '#invBranch', user: '#invUser' };
  Object.entries(IDS).forEach(([k, s]) => $(s).addEventListener(k === 'q' ? 'input' : 'change', (e) => { flt[k] = e.target.value; render(); }));
  const clearAll = () => { Object.keys(flt).forEach((k) => { flt[k] = ''; $(IDS[k]).value = ''; }); render(); };
  $('#invClear').addEventListener('click', clearAll);
  $('#invChips').addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (!b) return; if (b.dataset.k === 'all') return clearAll(); flt[b.dataset.k] = ''; $(IDS[b.dataset.k]).value = ''; render(); });
  const hay = (it, m) => [it.serial_number, it.brand_name, it.product_category_name, it.sku, m.device_user_full_name, m.device_user_employee_id, m.department].join(' ').toLowerCase();
  const itemOk = (it, m) => (!flt.cat || it.product_category_name === flt.cat) && (!flt.war || war(it).k === flt.war || (flt.war === 'active' && war(it).k === 'soon'));

  /* ---------- render ---------- */
  const pill = (k, t, sub) => `<span class="inv-pill inv-pill--${k}"${t === 'Not applicable' ? ' title="Not applicable"' : ''}><i></i>${esc(t === 'Not applicable' ? 'N/A' : t)}</span>${sub ? `<small>${esc(sub)}</small>` : ''}`;
  const specLine = (it) => SPECS.filter(([f, , , c]) => c.includes(it.product_category_name) && it[f] && f !== 'ip_address').slice(0, 3).map(([f]) => (OPT[f] ? OPT[f][it[f]] || it[f] : it[f])).join(' · ');
  const initials = (n) => (n || '?').trim().split(/\s+/).slice(0, 2).map((w) => w[0]).join('').toUpperCase();
  const open_ = new Set(load('fp-inventory-open', [])); // systems whose other items are expanded
  const detailsOpen = new Set();

  function row(it, m, sub) {
    const w = war(it), av = AV_CATS.includes(it.product_category_name) && it.antivirus_status ? it.antivirus_status : '';
    const key = `${m.id}:${it.id}`, open = detailsOpen.has(key);
    const details = [['SKU', it.sku]].concat(SPECS.filter(([f, , , c]) => c.includes(it.product_category_name) && it[f]).map(([f, l]) => [l, OPT[f] ? OPT[f][it[f]] || it[f] : it[f]]));
    if (it.warranty_status) details.push(['Warranty status', WAR[it.warranty_status]]);
    if (it.warranty_start_on) details.push(['Warranty start', fmt(it.warranty_start_on)]);
    if (it.warranty_end_on) details.push(['Warranty end', fmt(it.warranty_end_on)]);
    return `<div class="inv-row${sub ? ' inv-row--sub' : ''}${open ? ' is-open' : ''}" role="row" data-m="${m.id}" data-i="${it.id}">
      <div class="inv-c inv-c--prod" role="cell">
        <span class="inv-ic"><svg width="22" height="22"><use href="#${ICON[it.product_category_name] || 'i-box'}"/></svg></span>
        <span><b>${esc(it.product_category_name)}${sub ? '' : ' <em>Main</em>'}</b><small>${esc(specLine(it) || it.brand_name)}</small></span>
      </div>
      <div class="inv-c" role="cell" data-l="Brand"><b>${esc(it.brand_name)}</b></div>
      <div class="inv-c" role="cell" data-l="Serial"><code class="inv-serial">${esc(it.serial_number)}</code></div>
      <div class="inv-c inv-c--st" role="cell" data-l="Warranty">${pill(w.k, w.t, w.sub)}</div>
      <div class="inv-c inv-c--st" role="cell" data-l="Antivirus">${av ? pill('av-' + av, AV[av]) : '<span class="inv-na">—</span>'}</div>
      <div class="inv-c inv-c--act" role="cell">
        <button type="button" class="inv-ib" data-act="details" aria-expanded="${open}" aria-label="Details of ${esc(it.product_category_name)} ${esc(it.serial_number)}" title="Details"><svg width="18" height="18"><use href="#i-chev-d"/></svg></button>
        <button type="button" class="inv-ib" data-act="edit" aria-label="Edit ${esc(it.product_category_name)} ${esc(it.serial_number)}" title="Edit"><svg width="17" height="17"><use href="#a-edit"/></svg></button>
        <button type="button" class="inv-book" data-act="book" title="Book a service call"><svg width="16" height="16"><use href="#i-wrench"/></svg><span>Book service</span></button>
      </div>
      <dl class="inv-det" ${open ? '' : 'hidden'}>${details.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('') }</dl>
    </div>`;
  }

  function card(m) {
    const subs = m.sub_inventories || [];
    const q = flt.q.trim().toLowerCase();
    const all = [[m, false], ...subs.map((s) => [s, true])];
    const match = all.filter(([it]) => itemOk(it, m) && (!q || hay(it, m).includes(q)));
    const filtering = flt.q || flt.cat || flt.war;
    if (!match.length) return '';
    const expanded = open_.has(m.id) || filtering;
    const shown = filtering ? match : expanded ? all : [[m, false]];
    const hiddenN = all.length - shown.length;
    const contact = [m.device_user_designation, m.device_user_mobile && '+91 ' + m.device_user_mobile, m.device_user_email].filter(Boolean);
    const where = [isBiz() && branchName(m.branch_id), m.department || (isBiz() && branchCity(m.branch_id))].filter(Boolean);
    return `<article class="inv-card" data-m="${m.id}">
      <header class="inv-card-hd">
        <span class="inv-uav">${esc(initials(m.device_user_full_name))}</span>
        <div class="inv-who"><b>${esc(m.device_user_full_name || 'Unassigned')}${m.device_user_employee_id ? ` <small>${esc(m.device_user_employee_id)}</small>` : ''}</b>
          <span>${contact.map(esc).join('<i>·</i>') || 'No contact details'}</span></div>
        <div class="inv-where">${where.length ? `<svg width="15" height="15"><use href="#${isBiz() && m.branch_id ? 'a-building' : 'i-pin'}"/></svg>${where.map(esc).join(' · ')}` : ''}</div>
        <span class="inv-count"><b>${all.length}</b> system/item${all.length > 1 ? 's' : ''} assigned</span>
      </header>
      <div class="inv-table" role="table" aria-label="Devices assigned to ${esc(m.device_user_full_name)}">
        <div class="inv-row inv-row--head" role="row"><span role="columnheader">Product</span><span role="columnheader">Brand</span><span role="columnheader">Serial</span><span role="columnheader">Warranty</span><span role="columnheader">Antivirus</span><span role="columnheader"><span class="sr-only">Actions</span></span></div>
        ${shown.map(([it, s]) => row(it, m, s)).join('')}
      </div>
      <footer class="inv-card-ft">
        ${!filtering && subs.length ? `<button type="button" class="inv-more" data-act="toggle" aria-expanded="${expanded}"><svg width="16" height="16"><use href="#i-chev-d"/></svg>${expanded ? 'Hide other items' : `View ${hiddenN} other item${hiddenN > 1 ? 's' : ''}`}</button>` : '<span></span>'}
        <button type="button" class="inv-add-sub" data-act="add-sub"><svg width="15" height="15"><use href="#a-plus"/></svg>Add other item</button>
      </footer>
    </article>`;
  }

  function stats() {
    const all = items.flatMap((m) => [m, ...(m.sub_inventories || [])]);
    const ws = all.map(war);
    const n = { total: all.length, active: ws.filter((w) => w.k === 'active' || w.k === 'soon').length, soon: ws.filter((w) => w.k === 'soon').length,
      av: all.filter((i) => AV_CATS.includes(i.product_category_name) && ['expired', 'not_installed'].includes(i.antivirus_status)).length };
    const tile = (k, ic, v, t, s, f) => `<button type="button" class="inv-stat inv-stat--${k}${f && flt.war === f ? ' on' : ''}" ${f ? `data-f="${f}"` : 'data-f=""'}><span><svg width="20" height="20"><use href="#${ic}"/></svg></span><b>${v}</b><small>${t}</small><em>${s}</em></button>`;
    $('#invStats').innerHTML = tile('all', 'i-box', n.total, 'Devices', `${items.length} system${items.length === 1 ? '' : 's'}`, '')
      + tile('ok', 'a-shield-v', n.active, 'Under warranty', n.total ? Math.round(n.active / n.total * 100) + '% covered' : '—', 'active')
      + tile('soon', 'a-alert', n.soon, 'Expiring soon', 'within 30 days', 'soon')
      + tile('av', 'a-bug', n.av, 'Antivirus alerts', 'expired or not installed', '');
  }
  $('#invStats').addEventListener('click', (e) => {
    const t = e.target.closest('.inv-stat'); if (!t) return;
    if (t.classList.contains('inv-stat--av')) { flt.q = ''; $('#invQ').value = ''; flt.war = ''; $('#invWar').value = ''; flt.cat = ''; $('#invCat').value = ''; avOnly = !avOnly; render(); return; }
    avOnly = false; const f = t.dataset.f; flt.war = flt.war === f ? '' : f; $('#invWar').value = flt.war; render();
  });
  let avOnly = false;

  function render() {
    stats();
    $('#invStats .inv-stat--av').classList.toggle('on', avOnly);
    let list = items.filter((m) => (!isBiz() || !flt.branch || m.branch_id === flt.branch) && (!isBiz() || !flt.user || m.device_user_full_name === flt.user));
    let html = list.map((m) => {
      if (!avOnly) return card(m);
      const keep = { ...m, sub_inventories: (m.sub_inventories || []).filter((s) => AV_CATS.includes(s.product_category_name) && ['expired', 'not_installed'].includes(s.antivirus_status)) };
      const mainBad = AV_CATS.includes(m.product_category_name) && ['expired', 'not_installed'].includes(m.antivirus_status);
      return mainBad || keep.sub_inventories.length ? card(keep) : '';
    }).join('');
    $('#invList').innerHTML = html;
    const none = !items.length;
    $('#invEmpty').hidden = !none; $('#invNone').hidden = none || !!html; $('#invBar').hidden = none; $('#invStats').hidden = none;
    const chips = [['q', flt.q && `“${flt.q}”`], ['cat', flt.cat], ['war', flt.war && $('#invWar').selectedOptions[0].textContent], ['branch', isBiz() && flt.branch && branchName(flt.branch)], ['user', isBiz() && flt.user]].filter(([, v]) => v);
    $('#invChips').hidden = !chips.length;
    $('#invChips').innerHTML = chips.map(([k, v]) => `<button type="button" data-k="${k}">${esc(v)}<svg width="12" height="12"><use href="#a-close"/></svg></button>`).join('') + (chips.length > 1 ? '<button type="button" class="inv-chip-all" data-k="all">Clear all</button>' : '');
  }

  /* ---------- list actions ---------- */
  const find = (mid, iid) => { const m = items.find((x) => x.id === +mid); if (!m) return {}; return { m, it: +iid === m.id ? m : (m.sub_inventories || []).find((s) => s.id === +iid) }; };
  $('#invList').addEventListener('click', (e) => {
    const b = e.target.closest('[data-act]'); if (!b) return;
    const card_ = b.closest('.inv-card'), r = b.closest('.inv-row'); const { m, it } = find(card_.dataset.m, r ? r.dataset.i : card_.dataset.m);
    const act = b.dataset.act;
    if (act === 'toggle') { open_.has(m.id) ? open_.delete(m.id) : open_.add(m.id); save('fp-inventory-open', [...open_]); render(); }
    else if (act === 'details') {
      const k = `${m.id}:${it.id}`; detailsOpen.has(k) ? detailsOpen.delete(k) : detailsOpen.add(k);
      r.classList.toggle('is-open', detailsOpen.has(k)); b.setAttribute('aria-expanded', detailsOpen.has(k)); $('.inv-det', r).hidden = !detailsOpen.has(k);
    }
    else if (act === 'edit') openForm({ mode: 'edit', item: it, main: it === m ? null : m });
    else if (act === 'add-sub') openForm({ mode: 'sub', main: m });
    else if (act === 'book') {
      const dev = REPAIR[it.product_category_name], q = new URLSearchParams();
      if (dev) q.set('device', dev + ' Repair');
      if (it.brand_name) q.set('brand', it.brand_name);
      if (it.serial_number) q.set('serial', it.serial_number);
      location.href = `repair.html?${q}#book-now`;
    }
  });

  /* ---------- dialogs ---------- */
  let lastFocus = null;
  const show = (dlg, on) => {
    dlg.hidden = !on; document.body.style.overflow = on ? 'hidden' : '';
    if (on) { lastFocus = document.activeElement; requestAnimationFrame(() => { const f = $('.inv-dlg-body input:not([readonly]):not([type="file"]), .inv-dlg-body [role="radio"], .inv-dlg-body select', dlg); f && f.focus({ preventScroll: true }); }); }
    else if (lastFocus) lastFocus.focus({ preventScroll: true });
  };
  $$('.inv-dlg').forEach((d) => $$('[data-inv-close]', d).forEach((b) => b.addEventListener('click', () => show(d, false))));
  addEventListener('keydown', (e) => {
    const d = $$('.inv-dlg').find((x) => !x.hidden); if (!d) return;
    if (e.key === 'Escape') { e.stopPropagation(); show(d, false); }
    if (e.key === 'Tab') { // keep focus inside the open dialog
      const f = $$('button:not([disabled]), input:not([tabindex="-1"]), select, [href]', d).filter((x) => x.offsetParent !== null);
      if (!f.length) return; const [a, z] = [f[0], f[f.length - 1]];
      if (e.shiftKey && document.activeElement === a) { e.preventDefault(); z.focus(); } else if (!e.shiftKey && document.activeElement === z) { e.preventDefault(); a.focus(); }
    }
  });

  /* add / edit form */
  const dlg = $('#invDlg'), form = $('#invForm'), F = (n) => form.elements[n];
  let ctx = null, cat = '';
  $('#invCats').innerHTML = CATS.map(([c, ic]) => `<button type="button" role="radio" aria-checked="false" data-v="${esc(c)}"><svg width="22" height="22"><use href="#${ic}"/></svg><span>${esc(c)}</span></button>`).join('');
  const seg = (wrap, v) => $$('[role="radio"]', wrap).forEach((b) => b.setAttribute('aria-checked', b.dataset.v === String(v)));
  const segVal = (wrap) => ($('[aria-checked="true"]', wrap) || { dataset: {} }).dataset.v || '';
  const bad = (el, on) => { const f = el.closest('.acc-f'); f && f.classList.toggle('bad', on); return on; };

  function setCat(c, values = {}) {
    cat = c; seg($('#invCats'), c); bad($('#invCats'), false);
    const list = BRANDS[c] ? BRANDS[c].split(',') : [];
    const cur = values.brand_name || '';
    F('brand_name').disabled = false;
    F('brand_name').innerHTML = `<option value="">Select brand</option>${list.map((b) => `<option>${esc(b)}</option>`).join('')}<option value="__other">Other brand</option>`;
    const known = !cur || list.includes(cur);
    F('brand_name').value = known ? cur : '__other'; F('brand_other').value = known ? '' : cur;
    $('#invBrandOther').hidden = F('brand_name').value !== '__other';
    $('#invSpecs').innerHTML = SPECS.filter(([, , , cs]) => cs.includes(c)).map(([f, l, p]) => Array.isArray(p)
      ? `<label class="acc-f"><span>${esc(l)} <small>optional</small></span><i><svg width="18" height="18"><use href="#i-cpu"/></svg></i><select name="${f}"><option value="">Select type</option>${p.map(([v, t]) => `<option value="${esc(v)}">${esc(t)}</option>`).join('')}</select></label>`
      : `<label class="acc-f"><span>${esc(l)} <small>optional</small></span><i><svg width="18" height="18"><use href="#${f === 'ip_address' ? 'i-network' : 'i-cpu'}"/></svg></i><input name="${f}" maxlength="40" placeholder="${esc(p)}"${f === 'ip_address' ? ' inputmode="decimal"' : ''}><em>${f === 'ip_address' ? 'Enter a valid IPv4 address, e.g. 192.168.1.24' : ''}</em></label>`).join('');
    SPECS.forEach(([f]) => { if (F(f)) F(f).value = values[f] || ''; });
    $('#invAvF').hidden = !AV_CATS.includes(c);
  }
  $('#invCats').addEventListener('click', (e) => { const b = e.target.closest('[role="radio"]'); if (!b) return; const keep = {}; SPECS.forEach(([f]) => { if (F(f)) keep[f] = F(f).value; }); setCat(b.dataset.v, keep); });
  $('#invCats').addEventListener('keydown', (e) => {
    if (!/^Arrow/.test(e.key)) return; e.preventDefault();
    const bs = $$('[role="radio"]', $('#invCats')), i = bs.indexOf(document.activeElement); if (i < 0) return;
    const n = bs[(i + (e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : -1) + bs.length) % bs.length]; n.focus(); n.click();
  });
  F('brand_name').addEventListener('change', () => { $('#invBrandOther').hidden = F('brand_name').value !== '__other'; bad(F('brand_name'), false); if (!$('#invBrandOther').hidden) F('brand_other').focus(); });
  const syncWar = () => { const v = segVal($('#invWarSeg')); $('#invDates').hidden = !(v === 'active' || v === 'expired'); };
  [['#invWarSeg', syncWar], ['#invAvSeg', () => {}]].forEach(([s, fn]) => $(s).addEventListener('click', (e) => { const b = e.target.closest('[role="radio"]'); if (b) { seg($(s), b.dataset.v); fn(); } }));
  F('device_user_mobile').addEventListener('input', (e) => { e.target.value = e.target.value.replace(/\D/g, ''); });
  F('sub_customer_id').addEventListener('change', (e) => {
    const u = users.find((x) => x.id === e.target.value); if (!u) return;
    F('device_user_full_name').value = u.full_name || ''; F('device_user_mobile').value = u.mobile || ''; F('device_user_email').value = u.email || ''; F('device_user_designation').value = u.designation || '';
    $$('.acc-f.bad', $('#invUserF')).forEach((l) => l.classList.remove('bad'));
  });
  form.addEventListener('input', (e) => { const l = e.target.closest('.acc-f.bad'); if (l) l.classList.remove('bad'); });
  form.addEventListener('change', (e) => { const l = e.target.closest('.acc-f.bad'); if (l) l.classList.remove('bad'); });

  function openForm(c) {
    ctx = c; form.reset(); $$('.acc-f.bad', form).forEach((l) => l.classList.remove('bad'));
    const it = c.item || {}, main = c.main;
    const isSub = c.mode === 'sub' || (c.mode === 'edit' && main);
    $('#invUserF').hidden = isSub; $('#invParent').hidden = !isSub;
    if (isSub) $('#invParent').innerHTML = `<span class="inv-uav">${esc(initials(main.device_user_full_name))}</span><span><b>${esc(main.device_user_full_name || 'Unassigned')}</b><small>Part of ${esc(main.product_category_name)} · ${esc(main.brand_name)} · <code>${esc(main.sku)}</code></small></span>`;
    $('#invDlgT').textContent = c.mode === 'edit' ? (isSub ? 'Edit item' : 'Edit device') : isSub ? 'Add other item' : 'Add device';
    $('#invDlgS').textContent = isSub ? 'An item that goes with this system, like a monitor, keyboard or UPS.' : 'Who uses it, what it is, and its warranty.';
    $('#invSave').textContent = c.mode === 'edit' ? 'Save changes' : isSub ? 'Add item' : 'Add device';
    ['branch_id', 'sub_customer_id', 'device_user_full_name', 'device_user_mobile', 'device_user_email', 'device_user_designation', 'device_user_employee_id', 'department'].forEach((n) => { F(n).value = it[n] || ''; });
    if (c.mode === 'add' && !isBiz()) F('device_user_full_name').value = profile.name || '';
    F('serial_number').value = it.serial_number || '';
    F('sku').value = it.sku || (isSub ? `${main.sku}-${(main.sub_inventories || []).length + 1}` : `FXP_CUS_${CUSTOMER}_INV_${items.length + 1}`);
    if (it.product_category_name) setCat(it.product_category_name, it);
    else { cat = ''; seg($('#invCats'), ''); F('brand_name').innerHTML = '<option value="">Choose a category first</option>'; F('brand_name').disabled = true; $('#invSpecs').innerHTML = ''; $('#invBrandOther').hidden = true; $('#invAvF').hidden = true; }
    seg($('#invWarSeg'), it.warranty_status || 'active'); syncWar();
    F('warranty_start_on').value = it.warranty_start_on || ''; F('warranty_end_on').value = it.warranty_end_on || '';
    seg($('#invAvSeg'), it.antivirus_status || 'active');
    $('.inv-dlg-body', dlg).scrollTop = 0;
    show(dlg, true);
  }
  $('#invAddBtn').addEventListener('click', () => openForm({ mode: 'add' }));
  $$('[data-inv-add]').forEach((b) => b.addEventListener('click', () => openForm({ mode: 'add' })));

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const isSub = !$('#invParent').hidden;
    const v = (n) => (F(n) ? F(n).value.trim().replace(/\s+/g, ' ') : '');
    const out = { inventory_type: isSub ? 'sub' : 'main', main_inventory_id: isSub ? ctx.main.id : 0, product_category_name: cat, sku: F('sku').value,
      brand_name: F('brand_name').value === '__other' ? v('brand_other') : F('brand_name').value, serial_number: v('serial_number').toUpperCase(),
      warranty_status: segVal($('#invWarSeg')), antivirus_status: AV_CATS.includes(cat) ? segVal($('#invAvSeg')) : '' };
    if (!isSub) ['branch_id', 'sub_customer_id', 'device_user_full_name', 'device_user_mobile', 'device_user_email', 'device_user_designation', 'device_user_employee_id', 'department'].forEach((n) => { out[n] = v(n); });
    SPECS.forEach(([f, , , cs]) => { out[f] = cs.includes(cat) && F(f) ? v(f) : ''; });
    const dated = out.warranty_status === 'active' || out.warranty_status === 'expired';
    out.warranty_start_on = dated ? F('warranty_start_on').value : ''; out.warranty_end_on = dated ? F('warranty_end_on').value : '';
    const errs = [];
    if (!isSub && bad(F('device_user_full_name'), !/^[A-Za-z][A-Za-z0-9 .'&-]{1,59}$/.test(out.device_user_full_name))) errs.push(F('device_user_full_name'));
    if (!isSub && bad(F('device_user_mobile'), !!out.device_user_mobile && !/^[6-9]\d{9}$/.test(out.device_user_mobile))) errs.push(F('device_user_mobile'));
    if (!isSub && bad(F('device_user_email'), !!out.device_user_email && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(out.device_user_email))) errs.push(F('device_user_email'));
    if (bad($('#invCats'), !cat)) errs.push($('[role="radio"]', $('#invCats')));
    if (cat && F('brand_name').value !== '__other' && bad(F('brand_name'), !out.brand_name)) errs.push(F('brand_name'));
    if (F('brand_name').value === '__other' && bad(F('brand_other'), out.brand_name.length < 2)) errs.push(F('brand_other'));
    if (bad(F('serial_number'), out.serial_number.length < 3)) errs.push(F('serial_number'));
    if (F('ip_address') && bad(F('ip_address'), !!out.ip_address && !/^((25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(25[0-5]|2[0-4]\d|1?\d?\d)$/.test(out.ip_address))) errs.push(F('ip_address'));
    const endBad = (out.warranty_status === 'active' && !out.warranty_end_on) || (out.warranty_start_on && out.warranty_end_on && out.warranty_end_on <= out.warranty_start_on);
    $('em', F('warranty_end_on').closest('.acc-f')).textContent = out.warranty_end_on ? 'End date must be after the start date.' : 'Please pick the date the warranty ends.';
    if (dated && bad(F('warranty_end_on'), !!endBad)) errs.push(F('warranty_end_on'));
    const dup = items.flatMap((m) => [m, ...(m.sub_inventories || [])]).find((x) => x.serial_number === out.serial_number && x.product_category_name === cat && (!ctx.item || x.id !== ctx.item.id));
    if (!errs.length && dup) { const l = F('serial_number').closest('.acc-f'); $('em', l).textContent = 'This serial number is already in your inventory.'; bad(F('serial_number'), true); errs.push(F('serial_number')); }
    else $('em', F('serial_number').closest('.acc-f')).textContent = 'Please enter the serial number.';
    if (errs.length) { errs[0].focus(); errs[0].scrollIntoView({ block: 'center', behavior: 'smooth' }); return; }
    const btn = $('#invSave'), label = btn.textContent; btn.disabled = true; btn.textContent = 'Saving…';
    try {
      if (ctx.mode === 'edit') items = await api.update({ ...out, id: ctx.item.id });
      else { items = await api.add(out); if (isSub) { open_.add(ctx.main.id); save('fp-inventory-open', [...open_]); } }
      show(dlg, false); fillPickers(); render();
      toast(ctx.mode === 'edit' ? 'Inventory successfully updated' : 'Inventory successfully added');
    } catch (err) { toast('Oops! Something went wrong, try again later.'); }
    finally { btn.disabled = false; btn.textContent = label; }
  });

  /* upload */
  const up = $('#invUp'); let file = null;
  const setFile = (f) => {
    file = f && /\.(xlsx|csv)$/i.test(f.name) && f.size <= 5 * 1024 * 1024 ? f : null;
    $('#invUpMsg').hidden = !f || !!file; $('#invUpMsg').textContent = f && !file ? 'Choose an .xlsx or .csv file up to 5 MB.' : '';
    $('#invUpMsg').className = 'inv-up-msg is-err';
    $('#invDrop').classList.toggle('has-file', !!file);
    $('#invDropT').innerHTML = file ? esc(file.name) : 'Drop your file here or <u>browse</u>';
    $('#invDropS').textContent = file ? `${Math.max(1, Math.round(file.size / 1024))} KB · tap to change` : '.xlsx or .csv';
    $('#invUpGo').disabled = !file;
  };
  const openUp = () => { setFile(null); $('#invFile').value = ''; $('#invUpBranch').value = flt.branch || ''; $('#invUpUser').value = ''; show(up, true); };
  $('#invUploadBtn').addEventListener('click', openUp); $$('[data-inv-upload]').forEach((b) => b.addEventListener('click', openUp));
  $('#invFile').addEventListener('change', (e) => setFile(e.target.files[0]));
  const drop = $('#invDrop');
  ['dragenter', 'dragover'].forEach((t) => drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.add('is-over'); }));
  ['dragleave', 'drop'].forEach((t) => drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.remove('is-over'); }));
  drop.addEventListener('drop', (e) => setFile(e.dataTransfer.files[0]));
  $('#invUpGo').addEventListener('click', async () => {
    if (!file) return;
    if (isBiz() && !$('#invUpBranch').value) { $('#invUpMsg').hidden = false; $('#invUpMsg').textContent = 'Please select the branch these devices belong to.'; $('#invUpBranch').focus(); return; }
    const btn = $('#invUpGo'); btn.disabled = true; btn.textContent = 'Uploading…';
    try {
      const r = await api.upload(file, { branchID: $('#invUpBranch').value, subCustomerID: $('#invUpUser').value });
      items = r.items || (api.list ? await api.list() : items);
      show(up, false); fillPickers(); render(); toast(`Inventory successfully uploaded${r.added ? ` · ${r.added} device${r.added > 1 ? 's' : ''}` : ''}`);
    } catch (err) { $('#invUpMsg').hidden = false; $('#invUpMsg').textContent = err.message || "There's some issue. Please try after sometime or contact the FixPapa support"; }
    finally { btn.textContent = 'Upload'; btn.disabled = !file; }
  });

  /* ---------- start ---------- */
  Promise.all([api.list(), api.branches ? api.branches() : [], api.subUsers ? api.subUsers() : []]).then(([l, b, u]) => {
    items = l || []; branches = b || []; users = u || []; fillPickers(); render();
  });
})();
