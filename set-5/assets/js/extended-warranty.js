/* FixPapa · Set 5 · Extended Hardware Warranty (extended-warranty.html). Plans come from extended-warranty-data.js
   (window.FPWarrantyPlans), or from window.FPWarrantyApi.plans() when defined.
   A laptop must pass a paid FixPapa diagnosis (data.diagnosis, ₹499) before a plan can be bought:
   "Buy Now" (signed out → login popup that returns with ?buy=id&device=id) → step 1 diagnosis: pick a passed diagnosis,
   enter a diagnosis ticket, or book one (model, serial, date + slot, address → pay ₹499 → ticket) → step 2 summary
   (brand/model + serial from the diagnosis, cover dates, CGST, SGST, total) → pay → warranty active.
   "Book diagnosis" on the page opens the booking step directly. Diagnoses are kept in localStorage 'fp-xw-diag',
   bought plans in 'fp-warranty' (banner with covers left). Demo: a booked diagnosis passes on its visit date, and any
   ticket like DG123456 counts as passed. A backend plugs in via window.FPWarrantyApi =
   { plans(), bookDiagnosis(details, total), checkDiagnosis(ticket) → { ticket, status: 'scheduled'|'passed'|'failed', model, serial, date },
     createOrder(plan, device, total, { model, serial, diagnosis }), pay(order) }. */
(function () {
  'use strict';
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  if (!$('#xwPlans')) return;
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const inr = (n) => '₹' + Math.round(n || 0).toLocaleString('en-IN');
  const wait = (ms) => new Promise(r => setTimeout(r, ms));
  const store = {
    get(k, f) { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? f : v; } catch (e) { return f; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { } },
  };
  const user = () => { try { return window.FPAuth?.user?.() || null; } catch (e) { return null; } };
  const addMonths = (d, m) => { const x = new Date(d); x.setMonth(x.getMonth() + m); return x; };
  const fmtDate = (d) => new Date(d).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' });
  const isoDay = (d) => { const x = new Date(d); return new Date(x.getTime() - x.getTimezoneOffset() * 6e4).toISOString().slice(0, 10); };
  const today = () => isoDay(new Date());
  const SLOTS = ['10 AM – 1 PM', '1 PM – 4 PM', '4 PM – 7 PM'];

  const mock = {
    async plans() { await wait(150); return window.FPWarrantyPlans || { gst: 18, devices: [], plans: [] }; },
    async bookDiagnosis(details, total) {
      await wait(1400);
      const d = { ...details, ticket: 'DG' + String(Date.now()).slice(-6), amount: total, status: 'scheduled', booked: new Date().toISOString() };
      store.set('fp-xw-diag', [...store.get('fp-xw-diag', []), d]); return d;
    },
    async checkDiagnosis(ticket) {
      await wait(500);
      const t = ticket.trim().toUpperCase(), own = store.get('fp-xw-diag', []).find(d => d.ticket === t);
      if (own) return { ...own, status: own.status === 'failed' ? 'failed' : own.date <= today() ? 'passed' : 'scheduled' };
      if (/^DG\d{6}$/.test(t)) return { ticket: t, status: 'passed', model: '', serial: '', date: today() }; // demo: tickets issued at a visit
      throw new Error('We couldn’t find that ticket. Check the number on your diagnosis report.');
    },
    async createOrder(plan, device, total) { await wait(500); return { orderNumber: 'EW' + String(Date.now()).slice(-7), amount: total }; },
    async pay() { await wait(1500); return { paymentId: 'pay_' + Math.random().toString(36).slice(2, 14), status: 'success', created_at: new Date().toISOString() }; },
  };
  const API = Object.assign({}, mock, window.FPWarrantyApi || {});

  let data = { gst: 18, devices: [], plans: [], eligibility: [], diagnosis: null }, device = '';
  const params = new URLSearchParams(location.search);
  const plans = () => data.plans.filter(p => p.active !== false);
  const devLabel = (id) => data.devices.find(d => d.id === id)?.label || id;
  const devOne = (id) => devLabel(id).replace(/s$/, '');
  // bill: gst 'included' = price includes data.gst %; number = fixed ₹ GST on top; else data.gst % on top
  const bill = (p, price) => {
    let base, tax;
    if (p.gst === 'included') { base = Math.round(price / (1 + data.gst / 100)); tax = price - base; }
    else if (typeof p.gst === 'number') { base = price; tax = p.gst; }
    else { base = price; tax = Math.round(price * data.gst / 100); }
    const half = Math.round(tax / 2);
    return { base, tax, cgst: half, sgst: tax - half, total: base + tax, incl: p.gst === 'included', fixed: typeof p.gst === 'number' };
  };
  const taxLine = (p, price) => { const b = bill(p, price); return b.incl ? 'Incl. GST' : b.fixed ? `+ ${inr(b.tax)} GST · ${inr(b.total)} total` : `+ ${data.gst}% GST`; };
  const billRows = (b, label) => `
        <div><dt>${b.incl ? label + ' (before GST)' : label}</dt><dd>${inr(b.base)}</dd></div>
        <div><dt>CGST${b.fixed ? '' : ` (${data.gst / 2}%)`}</dt><dd>${inr(b.cgst)}</dd></div>
        <div><dt>SGST${b.fixed ? '' : ` (${data.gst / 2}%)`}</dt><dd>${inr(b.sgst)}</dd></div>
        <div class="tot"><dt>Total payable</dt><dd>${inr(b.total)}</dd></div>`;
  const diagStatus = (d) => d.status === 'failed' ? 'failed' : d.date <= today() ? 'passed' : 'scheduled';

  /* ---------- banners: active warranties + diagnoses waiting for a plan ---------- */
  const renderMine = () => {
    const box = $('#xwMine'), u = user();
    const mine = u ? store.get('fp-warranty', []).filter(x => new Date(x.end) > new Date()) : [];
    const used = new Set(store.get('fp-warranty', []).map(w => w.diagnosis).filter(Boolean));
    const diags = u ? store.get('fp-xw-diag', []).filter(d => !used.has(d.ticket) && diagStatus(d) !== 'failed') : [];
    const rows = [];
    if (mine.length) {
      const m = mine[mine.length - 1], left = Math.max(0, (m.covers || 0) - (m.coversUsed || 0));
      rows.push(`<div class="xw-mine-row"><span class="ic"><svg width="20" height="20"><use href="#i-shield"/></svg></span>
        <div><b>Your laptop is covered</b><span>${esc(m.name)}${m.model ? ' · ' + esc(m.model) : ''} · <strong>${left} of ${m.covers || 0}</strong> hardware cover${m.covers === 1 ? '' : 's'} left · valid till <em>${fmtDate(m.end)}</em>${mine.length > 1 ? ` · +${mine.length - 1} more` : ''}</span></div>
        <a href="contact.html" class="btn btn--sm btn--ghost">Raise a claim</a></div>`);
    }
    if (diags.length) {
      const d = diags[diags.length - 1], ok = diagStatus(d) === 'passed';
      rows.push(`<div class="xw-mine-row xw-mine-row--diag"><span class="ic"><svg width="20" height="20"><use href="#i-wrench"/></svg></span>
        <div><b>${ok ? 'Diagnosis passed. You can buy a plan now' : 'Diagnosis booked'}</b><span>${esc(d.model || 'Laptop')} · ticket <code>${esc(d.ticket)}</code> · ${ok ? 'checked' : 'engineer visit'} ${fmtDate(d.date + 'T00:00')}${!ok && d.slot ? ', ' + esc(d.slot) : ''}</span></div>
        ${ok ? `<a href="#plans" class="btn btn--sm">Choose a plan</a>` : ''}</div>`);
    }
    box.innerHTML = rows.join(''); box.hidden = !rows.length;
  };

  /* ---------- device, diagnosis strip, plans, eligibility ---------- */
  const renderDevices = () => {
    if (data.devices.length === 1) { const d = data.devices[0]; $('#xwDevices').innerHTML = `<span class="xw-dev on xw-dev--only"><svg width="18" height="18" aria-hidden="true"><use href="#${esc(d.icon)}"/></svg>For ${esc(d.label)} only</span>`; $('#xwDevices').removeAttribute('role'); return; }
    $('#xwDevices').innerHTML = data.devices.map(d => `<button type="button" role="radio" aria-checked="${d.id === device}" class="xw-dev${d.id === device ? ' on' : ''}" data-dev="${esc(d.id)}"><svg width="18" height="18" aria-hidden="true"><use href="#${esc(d.icon)}"/></svg>${esc(d.label)}</button>`).join('');
  };
  const renderDiagStrip = () => {
    const box = $('#xwDiag'), dg = data.diagnosis; if (!box) return;
    box.hidden = !dg; if (!dg) return;
    box.innerHTML = `<span class="xw-diag-n">1</span>
      <div class="xw-diag-t"><b>${esc(dg.name)} · ${inr(dg.price)}</b><span>${esc(dg.text)} ${bill(dg, dg.price).incl ? 'Incl. GST.' : ''}</span></div>
      <span class="xw-diag-arrow" aria-hidden="true"><svg width="18" height="18"><use href="#i-arrow"/></svg></span>
      <span class="xw-diag-n">2</span>
      <div class="xw-diag-t"><b>Choose your plan</b><span>Buy 6 or 12 months of cover with your diagnosis ticket.</span></div>
      <button type="button" class="btn btn--sm" data-diag-book>Book diagnosis</button>`;
  };

  const card = (p) => {
    const price = p.prices?.[device], mrp = p.mrp?.[device];
    const off = price != null && mrp > price ? Math.round((1 - price / mrp) * 100) : 0;
    const perMonth = price != null && p.months > 1 ? `<small class="xw-pm">That’s ${inr(bill(p, price).total / p.months)} a month</small>` : '';
    return `<article class="xw-plan${p.style ? ' xw-plan--' + esc(p.style) : ''}${price == null ? ' xw-plan--na' : ''}">
      ${p.badge ? `<span class="xw-badge">${esc(p.badge)}</span>` : ''}
      <header><span class="xw-len"><svg width="16" height="16" aria-hidden="true"><use href="#i-calendar"/></svg>${p.months} month${p.months > 1 ? 's' : ''} cover</span><h3>${esc(p.name)}</h3><p>${esc(p.tagline)}</p></header>
      <div class="xw-price">${price == null ? `<b class="xw-na">Not offered for ${esc(devLabel(device).toLowerCase())}</b>`
        : `<b>${inr(price)}</b>${off ? `<s>${inr(mrp)}</s><em>${off}% off</em>` : ''}`}</div>
      <small class="xw-tax">${price == null ? '' : taxLine(p, price)} · ${esc(devOne(device))}</small>${perMonth}
      <ul class="xw-hl">${(p.highlights || []).map(h => `<li><svg width="18" height="18" aria-hidden="true"><use href="#${esc(h.icon)}"/></svg><span>${h.text}</span></li>`).join('')}</ul>
      <div class="xw-cov"><b>Covered</b><ul>${(p.covered || []).map(f => `<li class="y"><svg width="16" height="16" aria-hidden="true"><use href="#i-check"/></svg>${esc(f)}</li>`).join('')}</ul></div>
      ${(p.notCovered || []).length ? `<div class="xw-cov xw-cov--n"><b>Not covered</b><ul>${p.notCovered.map(f => `<li class="n"><svg width="14" height="14" aria-hidden="true"><use href="#i-close"/></svg>${esc(f)}</li>`).join('')}</ul></div>` : ''}
      <button type="button" class="btn xw-buy${p.style === 'featured' || p.style === 'dark' ? '' : ' btn--ghost'}" data-buy="${esc(p.id)}"${price == null ? ' disabled' : ''}>Buy Now <svg class="arrow" width="18" height="18"><use href="#i-arrow"/></svg></button>
      ${data.diagnosis ? `<small class="xw-after">After the ${inr(data.diagnosis.price)} diagnosis</small>` : ''}
    </article>`;
  };

  const renderPlans = () => {
    const list = plans();
    $('#xwPlans').style.setProperty('--n', Math.min(list.length, 4) || 1);
    $('#xwPlans').innerHTML = list.length ? list.map(card).join('') : '<p class="xw-err">New warranty plans are on the way. Call <a href="tel:+918696544448">+91 86965 44448</a> to know more.</p>';
    const low = list.map(p => p.prices?.[device]).filter(v => v != null).sort((a, b) => a - b)[0];
    $$('[data-xw-from]').forEach(el => el.textContent = low != null ? inr(low) : '—');
    const note = $('#xwDevNote'); if (note) { note.innerHTML = data.note || ''; note.hidden = !data.note; }
  };

  const renderElig = () => {
    const box = $('#xwElig'); if (!box) return;
    box.innerHTML = (data.eligibility || []).map(t => `<li><svg width="18" height="18" aria-hidden="true"><use href="#i-check"/></svg>${esc(t)}</li>`).join('');
  };

  $('#xwDevices').addEventListener('click', (e) => {
    const b = e.target.closest('[data-dev]'); if (!b) return;
    device = b.dataset.dev; renderDevices(); renderPlans();
    $(`[data-dev="${device}"]`)?.focus();
  });

  /* ---------- dialog ---------- */
  const dlg = $('#xwBuy');
  let opener = null, picked = null, diag = null;
  const view = (name) => {
    $$('[data-view]', dlg).forEach(v => v.hidden = v.dataset.view !== name); dlg.querySelector('.xw-dialog').scrollTop = 0;
    const h = $(`[data-view="${name}"] h2`, dlg); h ? dlg.setAttribute('aria-label', h.textContent) : dlg.removeAttribute('aria-label');
  };
  const showDlg = () => {
    if (!dlg.hidden) return;
    opener = document.activeElement; dlg.hidden = false; document.body.classList.add('xw-lock');
    requestAnimationFrame(() => dlg.classList.add('in'));
  };
  const closeBuy = () => {
    if (!dlg.querySelector('[data-view="pay"]').hidden) return;
    dlg.classList.remove('in'); dlg.hidden = true; document.body.classList.remove('xw-lock'); opener?.focus?.();
  };
  const needLogin = (q) => {
    if (user()) return false;
    const next = new URL(location.href); Object.entries(q).forEach(([k, v]) => next.searchParams.set(k, v)); next.hash = 'plans';
    window.FPAuth?.open ? window.FPAuth.open(next.toString()) : (location.href = 'account.html');
    return true;
  };
  const steps = (n) => `<ol class="xw-stepper"><li class="${n > 1 ? 'done' : 'on'}"><i>${n > 1 ? '✓' : '1'}</i>Diagnosis</li><li class="${n === 2 ? 'on' : ''}"><i>2</i>Plan &amp; payment</li></ol>`;

  /* step 1 · diagnosis */
  const openDiag = (planId) => {
    const p = plans().find(x => x.id === planId), price = p?.prices?.[device];
    if (!p || price == null) return;
    if (needLogin({ buy: planId, device })) return;
    picked = { plan: p, device, price }; diag = null;
    const dg = data.diagnosis, used = new Set(store.get('fp-warranty', []).map(w => w.diagnosis).filter(Boolean));
    const saved = store.get('fp-xw-diag', []).filter(d => !used.has(d.ticket)).slice().reverse();
    $('#xwDiagBody').innerHTML = `${steps(1)}
      <h2 class="xw-ttl">Diagnosis first</h2>
      <p class="xw-lead">Every laptop needs a ${inr(dg.price)} FixPapa diagnosis before the ${esc(p.name)} plan can start. Broken, burnt or liquid-damaged laptops can’t be covered.</p>
      ${saved.length ? `<div class="xw-dlist" role="radiogroup" aria-label="Your diagnoses">${saved.map(d => { const st = diagStatus(d); return `
        <button type="button" role="radio" aria-checked="false" class="xw-dopt" data-ticket="${esc(d.ticket)}"${st === 'passed' ? '' : ' disabled'}>
          <span class="xw-dopt-ic"><svg width="20" height="20"><use href="#i-laptop"/></svg></span>
          <span class="xw-dopt-t"><b>${esc(d.model || 'Laptop')}</b><small>${esc(d.serial || '')} · <code>${esc(d.ticket)}</code></small></span>
          <span class="xw-st xw-st--${st}">${st === 'passed' ? 'Passed' : st === 'failed' ? 'Not eligible' : 'Visit ' + fmtDate(d.date + 'T00:00')}</span>
        </button>`; }).join('')}</div>` : ''}
      <div class="xw-tk">
        <label class="xw-f"><span>Have a diagnosis ticket?</span><input id="xwTicket" type="text" maxlength="12" placeholder="e.g. DG482915" autocomplete="off" spellcheck="false"><em id="xwTicketErr">Enter your ticket number.</em></label>
        <button type="button" class="btn btn--ghost btn--sm" id="xwTicketGo">Verify</button>
      </div>
      <div class="xw-or"><span>or</span></div>
      <button type="button" class="xw-dbook" data-diag-book><span class="xw-dopt-ic"><svg width="20" height="20"><use href="#i-wrench"/></svg></span><span class="xw-dopt-t"><b>Book a diagnosis · ${inr(dg.price)}</b><small>An engineer checks your laptop at your doorstep. ${bill(dg, dg.price).incl ? 'Incl. GST.' : ''}</small></span><svg width="18" height="18"><use href="#i-arrow"/></svg></button>`;
    $('#xwDiagNext').disabled = true;
    view('diag'); showDlg();
    ($('.xw-dopt:not([disabled])', dlg) || $('#xwTicket')).focus();
  };
  const pickDiag = (d) => {
    diag = d;
    $$('.xw-dopt', dlg).forEach(b => b.setAttribute('aria-checked', b.dataset.ticket === d?.ticket));
    $('#xwDiagNext').disabled = !d;
  };
  dlg.addEventListener('click', (e) => {
    const o = e.target.closest('.xw-dopt'); if (!o || o.disabled) return;
    const d = store.get('fp-xw-diag', []).find(x => x.ticket === o.dataset.ticket); if (d) pickDiag({ ...d, status: 'passed' });
  });
  dlg.addEventListener('click', async (e) => {
    if (!e.target.closest('#xwTicketGo')) return;
    const inp = $('#xwTicket'), f = inp.closest('.xw-f'), t = inp.value.trim().toUpperCase(), btn = $('#xwTicketGo');
    if (!t) { $('#xwTicketErr').textContent = 'Enter your ticket number.'; f.classList.add('bad'); inp.focus(); return; }
    btn.disabled = true; btn.textContent = 'Checking…';
    try {
      const d = await API.checkDiagnosis(t);
      if (d.status !== 'passed') throw new Error(d.status === 'failed' ? 'This laptop didn’t pass the diagnosis, so it can’t be covered.' : `The engineer visit is on ${fmtDate(d.date + 'T00:00')}. You can buy a plan once it passes.`);
      f.classList.remove('bad'); f.classList.add('good'); $('#xwTicketErr').textContent = ''; pickDiag(d);
      $('#xwTicketErr').textContent = `Ticket ${d.ticket} passed. Continue to choose your plan.`;
    } catch (err) { f.classList.remove('good'); $('#xwTicketErr').textContent = err.message; f.classList.add('bad'); pickDiag(null); }
    finally { btn.disabled = false; btn.textContent = 'Verify'; }
  });
  $('#xwDiagNext').addEventListener('click', () => diag && openSum());

  /* step 1b · book a diagnosis */
  const openBook = () => {
    if (needLogin({ diag: '1' })) return;
    const dg = data.diagnosis, b = bill(dg, dg.price), u = user();
    $('#xwDbookBody').innerHTML = `${picked ? steps(1) : ''}
      <h2 class="xw-ttl">Book a laptop diagnosis</h2>
      <p class="xw-lead">${esc(dg.text)}</p>
      <div class="xw-fields">
        <label class="xw-f"><span>Brand and model</span><input id="xwDModel" type="text" maxlength="60" placeholder="e.g. HP ProBook 440 G8" autocomplete="off"><em>Enter the brand and model.</em></label>
        <label class="xw-f"><span>Serial number</span><input id="xwDSerial" type="text" maxlength="30" placeholder="On the sticker under the laptop" autocomplete="off" spellcheck="false"><em>Enter the serial number.</em></label>
        <label class="xw-f"><span>Visit date</span><input id="xwDDate" type="date" min="${today()}" max="${isoDay(Date.now() + 14 * 864e5)}" value="${isoDay(Date.now() + 864e5)}"><em>Pick a date in the next 14 days.</em></label>
        <label class="xw-f"><span>Time slot</span><select id="xwDSlot">${SLOTS.map(s => `<option>${s}</option>`).join('')}</select></label>
        <label class="xw-f xw-f--full"><span>Visit address</span><input id="xwDAddr" type="text" maxlength="160" placeholder="House / office, street, area, city" autocomplete="street-address"><em>Enter the full address.</em></label>
        <label class="xw-f"><span>PIN code</span><input id="xwDPin" type="text" inputmode="numeric" maxlength="6" placeholder="6-digit PIN" autocomplete="postal-code"><em>Enter a valid 6-digit PIN.</em></label>
      </div>
      <dl class="xw-rows">${billRows(b, 'Diagnosis')}</dl>
      <p class="xw-small">Billed to ${esc(u.name || 'you')}${u.mobile ? ' · +91 ' + esc(u.mobile) : ''}. Your diagnosis ticket is saved to your account.</p>`;
    $('#xwDPay').innerHTML = `<svg width="18" height="18"><use href="#i-shield"/></svg>Pay ${inr(b.total)} securely`;
    view('dbook'); showDlg(); $('#xwDModel').focus();
  };
  document.addEventListener('click', (e) => { if (e.target.closest('[data-diag-book]')) openBook(); });
  dlg.addEventListener('input', (e) => { e.target.closest('.xw-f')?.classList.remove('bad'); if (e.target.id === 'xwDPin') e.target.value = e.target.value.replace(/\D/g, ''); });

  $('#xwDPay').addEventListener('click', () => {
    const v = { model: $('#xwDModel').value.trim(), serial: $('#xwDSerial').value.trim().toUpperCase(), date: $('#xwDDate').value, slot: $('#xwDSlot').value, address: $('#xwDAddr').value.trim(), pin: $('#xwDPin').value };
    const max = isoDay(Date.now() + 14 * 864e5);
    const bad = [[v.model.length < 2, '#xwDModel'], [!/^[A-Z0-9-]{4,30}$/.test(v.serial), '#xwDSerial'], [!v.date || v.date < today() || v.date > max, '#xwDDate'], [v.address.length < 10, '#xwDAddr'], [!/^[1-9]\d{5}$/.test(v.pin), '#xwDPin']].filter(x => x[0]);
    bad.forEach(([, s]) => $(s).closest('.xw-f').classList.add('bad'));
    if (bad.length) { $(bad[0][1]).focus(); return; }
    const dg = data.diagnosis, total = bill(dg, dg.price).total;
    view('pay');
    API.bookDiagnosis(v, total).then(d => {
      const now = d.date <= today();
      $('#xwDone').innerHTML = `
        <span class="xw-done-ic"><svg width="30" height="30"><use href="#i-check"/></svg></span>
        <h2>Diagnosis booked</h2>
        <p>Our engineer checks your laptop on the visit date. When it passes, buy your plan from this page with the ticket below.</p>
        <dl class="xw-rows">
          <div><dt>Diagnosis ticket</dt><dd class="mono">${esc(d.ticket)}</dd></div>
          <div><dt>Laptop</dt><dd>${esc(v.model)}<small>${esc(v.serial)}</small></dd></div>
          <div><dt>Engineer visit</dt><dd>${fmtDate(v.date + 'T00:00')}<small>${esc(v.slot)}</small></dd></div>
          <div class="tot"><dt>Amount paid</dt><dd>${inr(d.amount)}</dd></div>
        </dl>
        <div class="xw-dialog-act">${picked && now ? `<button type="button" class="btn btn--ghost" data-close>Done</button><button type="button" class="btn" data-diag-continue="${esc(d.ticket)}">Choose ${esc(picked.plan.name)} plan</button>` : '<button type="button" class="btn" data-close>Done</button>'}</div>`;
      view('done'); renderMine(); $('#xwDone .btn').focus();
    }).catch(err => {
      $('#xwFail').innerHTML = `<span class="xw-done-ic xw-done-ic--bad"><svg width="30" height="30"><use href="#i-close"/></svg></span><h2>Payment failed</h2><p>${esc(err?.message || 'Your payment didn’t go through.')} No money was taken. If it was, it’s refunded within 5–7 days.</p><div class="xw-dialog-act"><button type="button" class="btn btn--ghost" data-close>Close</button><button type="button" class="btn" data-retry="dbook">Try again</button></div>`;
      view('fail');
    });
  });
  dlg.addEventListener('click', (e) => {
    const c = e.target.closest('[data-diag-continue]'); if (!c) return;
    const d = store.get('fp-xw-diag', []).find(x => x.ticket === c.dataset.diagContinue); if (d) { diag = { ...d, status: 'passed' }; openSum(); }
  });

  /* step 2 · plan summary + pay */
  const openSum = () => {
    const { plan: p, price } = picked, u = user(), start = new Date(), end = addMonths(start, p.months), b = bill(p, price);
    $('#xwSum').innerHTML = `${steps(2)}
      <h2 class="xw-ttl">Buy ${esc(p.name)} warranty</h2>
      <div class="xw-sum-plan"><span class="ic"><svg width="22" height="22"><use href="#i-shield"/></svg></span><div><b>${esc(p.name)} · ${esc(devOne(picked.device))}</b><small>${p.covers || 0} hardware cover${p.covers === 1 ? '' : 's'} · ${p.months} months</small></div></div>
      <div class="xw-diag-ok"><svg width="18" height="18"><use href="#i-check"/></svg><span>Diagnosis <b>${esc(diag.ticket)}</b> passed${diag.date ? ' on ' + fmtDate(diag.date + 'T00:00') : ''}</span></div>
      <div class="xw-fields">
        <label class="xw-f"><span>Brand and model</span><input id="xwModel" type="text" maxlength="60" placeholder="e.g. HP ProBook 440 G8" autocomplete="off" value="${esc(diag.model || '')}"${diag.model ? ' readonly' : ''}><em>Enter the brand and model.</em></label>
        <label class="xw-f"><span>Serial number</span><input id="xwSerial" type="text" maxlength="30" placeholder="On the sticker under the laptop" autocomplete="off" spellcheck="false" value="${esc(diag.serial || '')}"${diag.serial ? ' readonly' : ''}><em>Enter the serial number.</em></label>
      </div>
      <dl class="xw-rows">
        <div><dt>Cover</dt><dd>${fmtDate(start)} – ${fmtDate(end)}<small>${p.months} months</small></dd></div>
        ${billRows(b, 'Plan price')}
      </dl>
      <div class="xw-bill">${u.gst ? `<svg width="18" height="18"><use href="#i-check"/></svg><span>GST invoice to <b>${esc(u.firm || u.name || '')}</b> · ${esc(u.gst)}.</span>`
        : `<svg width="18" height="18"><use href="#i-tag"/></svg><span>Buying for a business? <button type="button" data-gst-flow>Add your GSTIN</button> to get a GST invoice.</span>`}</div>
      <p class="xw-small">Billed to ${esc(u.name || 'you')}${u.mobile ? ' · +91 ' + esc(u.mobile) : ''}. Breakage, burn and liquid damage are not covered.</p>`;
    $('#xwPayGo').innerHTML = `<svg width="18" height="18"><use href="#i-shield"/></svg>Pay ${inr(b.total)} securely`;
    view('sum'); showDlg();
    (diag.model ? $('#xwPayGo') : $('#xwModel')).focus();
  };

  $('#xwPayGo').addEventListener('click', () => {
    const model = $('#xwModel').value.trim(), serial = $('#xwSerial').value.trim().toUpperCase();
    const bad = [[model.length < 2, '#xwModel'], [!/^[A-Z0-9-]{4,30}$/.test(serial), '#xwSerial']].filter(x => x[0]);
    bad.forEach(([, s]) => $(s).closest('.xw-f').classList.add('bad'));
    if (bad.length) { $(bad[0][1]).focus(); return; }
    const { plan: p, device: dev, price } = picked, total = bill(p, price).total;
    let order = null;
    view('pay');
    API.createOrder(p, dev, total, { model, serial, diagnosis: diag.ticket }).then(o => { order = o; return API.pay(o); }).then(res => {
      if (res.status !== 'success' && res.status !== 'pending') throw new Error('Payment failed');
      const start = new Date(), end = addMonths(start, p.months);
      store.set('fp-warranty', [...store.get('fp-warranty', []), { id: p.id, name: p.name, device: dev, model, serial, covers: p.covers || 0, coversUsed: 0, diagnosis: diag.ticket, start: start.toISOString(), end: end.toISOString(), order: order.orderNumber }]);
      $('#xwDone').innerHTML = `
        <span class="xw-done-ic"><svg width="30" height="30"><use href="#i-check"/></svg></span>
        <h2>Your laptop is covered</h2>
        <p>Your warranty certificate and invoice are on their way to your registered number.</p>
        <dl class="xw-rows">
          <div><dt>Order number</dt><dd>${esc(order.orderNumber)}</dd></div>
          <div><dt>Laptop</dt><dd>${esc(model)}<small>${esc(serial)}</small></dd></div>
          <div><dt>Hardware covers</dt><dd>${p.covers || 0}</dd></div>
          <div><dt>Transaction ID</dt><dd class="mono">${esc(res.paymentId)}</dd></div>
          <div><dt>Amount paid</dt><dd>${inr(order.amount)}</dd></div>
          <div class="tot"><dt>Covered till</dt><dd>${fmtDate(end)}</dd></div>
        </dl>
        <div class="xw-dialog-act"><button type="button" class="btn" data-close>Done</button></div>`;
      view('done'); renderMine();
      $('#xwDone [data-close]').focus();
    }).catch(err => {
      $('#xwFail').innerHTML = `<span class="xw-done-ic xw-done-ic--bad"><svg width="30" height="30"><use href="#i-close"/></svg></span><h2>Payment failed</h2><p>${esc(err?.message || 'Your payment didn’t go through.')} No money was taken. If it was, it’s refunded within 5–7 days.</p><div class="xw-dialog-act"><button type="button" class="btn btn--ghost" data-close>Close</button><button type="button" class="btn" data-retry="sum">Try again</button></div>`;
      view('fail');
    });
  });

  dlg.addEventListener('click', (e) => {
    if (e.target === dlg || e.target.closest('[data-close]')) closeBuy();
    else if (e.target.closest('[data-retry]')) view(e.target.closest('[data-retry]').dataset.retry);
    else if (e.target.closest('[data-back]')) view(e.target.closest('[data-back]').dataset.back);
    else if (e.target.closest('[data-gst-flow]') && window.FPGstBoard?.open) { closeBuy(); window.FPGstBoard.open(); }
  });
  dlg.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target.id === 'xwTicket') { e.preventDefault(); $('#xwTicketGo').click(); } });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && !dlg.hidden) closeBuy(); });
  document.addEventListener('click', (e) => { const b = e.target.closest('[data-buy]'); if (b && !b.disabled) openDiag(b.dataset.buy); });
  // "Back" from booking returns to step 1 when buying a plan, otherwise closes
  dlg.addEventListener('click', (e) => { if (e.target.closest('[data-dbook-back]')) picked ? openDiag(picked.plan.id) : closeBuy(); });

  // FAQ: one open at a time
  $$('.xw-faq details').forEach(d => d.addEventListener('toggle', () => { if (d.open) $$('.xw-faq details').forEach(x => x !== d && (x.open = false)); }));

  let wasIn = !!user();
  setInterval(() => { const now = !!user(); if (now !== wasIn) { wasIn = now; renderMine(); } }, 1000);

  /* ---------- boot ---------- */
  $('#xwPlans').innerHTML = Array.from({ length: 2 }, () => '<div class="xw-plan xw-plan--sk" aria-hidden="true"></div>').join('');
  API.plans().then(d => {
    data = Object.assign({ gst: 18, devices: [], plans: [], eligibility: [], diagnosis: null }, d);
    const want = params.get('device');
    device = data.devices.some(x => x.id === want) ? want : (data.devices[0]?.id || '');
    renderDevices(); renderDiagStrip(); renderPlans(); renderElig(); renderMine();
    const buy = params.get('buy'), wantDiag = params.get('diag');
    if ((buy || wantDiag) && user()) {
      const u = new URL(location.href); u.searchParams.delete('buy'); u.searchParams.delete('diag'); history.replaceState(null, '', u);
      buy ? openDiag(buy) : openBook();
    }
  }).catch(() => { $('#xwPlans').innerHTML = '<p class="xw-err">Couldn’t load the plans. Please refresh, or call <a href="tel:+918696544448">+91 86965 44448</a>.</p>'; });
})();
