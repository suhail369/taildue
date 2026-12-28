/* @ds-bundle: {"format":4,"namespace":"TailDue","components":[{"name":"DoseSticker"},{"name":"DoseLine"},{"name":"DueCard"},{"name":"TripCard"},{"name":"StatusTag"},{"name":"PetBadge"},{"name":"Button"},{"name":"OptionRow"},{"name":"TextField"},{"name":"StepHeader"},{"name":"Toast"},{"name":"ReminderPreview"},{"name":"EmptyState"},{"name":"WeightGraph"},{"name":"VaccinationCard"},{"name":"CardPage"},{"name":"VetPage"},{"name":"PetPage"},{"name":"FirstLaunch"},{"name":"RecordDose"},{"name":"BookingLoop"},{"name":"RecordVisit"},{"name":"DueScreen"},{"name":"FirstDue"},{"name":"PetsList"},{"name":"PetScreen"},{"name":"WeightScreen"},{"name":"CardScreen"},{"name":"VetScreen"},{"name":"PetsScreen"},{"name":"LargeText"}]} */
(function () {
  var P = {
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    alert: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5v5.5M12 16.4v.1"/>',
    calendar: '<rect x="4" y="5.5" width="16" height="14.5" rx="3"/><path d="M4 10.5h16M8.5 3.5v4M15.5 3.5v4"/>',
    question: '<circle cx="12" cy="12" r="8.5"/><path d="M9.6 9.6a2.4 2.4 0 1 1 3.4 2.2c-.7.3-1 .8-1 1.5M12 16.4v.1"/>',
    phone: '<path d="M6.5 4.5h2.8l1.4 4-2 1.6a11 11 0 0 0 5.2 5.2l1.6-2 4 1.4v2.8a2 2 0 0 1-2.2 2A15.5 15.5 0 0 1 4.500 6.700a2 2 0 0 1 2-2.200z"/>',
    next: '<path d="M9.500 6l6 6-6 6"/>', back: '<path d="M14.500 6l-6 6 6 6"/>', close: '<path d="M6.500 6.500l11 11M17.500 6.500l-11 11"/>',
    plus: '<path d="M12 5.500v13M5.500 12h13"/>',
    camera: '<path d="M4 8.500a2 2 0 0 1 2-2h2l1.500-2h5l1.500 2h2a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z"/><circle cx="12" cy="12.700" r="3.300"/>',
    book: '<path d="M6.500 4H18v16H6.500A2.500 2.500 0 0 1 4 17.500v-11A2.500 2.500 0 0 1 6.500 4zM8.500 4v16M12 9h3"/>',
    list: '<path d="M4.500 7l1.500 1.500L8.500 6M4.500 15.500L6 17l2.500-2.500M12 7.500h7.500M12 16h7.500"/>',
    vet: '<path d="M6 4v5a4 4 0 0 0 8 0V4M10 13v2a4.500 4.500 0 0 0 9 0v-1.500"/><circle cx="19" cy="11.500" r="2"/>',
    message: '<path d="M5.500 5h13A1.500 1.500 0 0 1 20 6.500v8a1.500 1.500 0 0 1-1.500 1.500H11l-4.500 4v-4h-1A1.500 1.500 0 0 1 4 14.500v-8A1.500 1.500 0 0 1 5.500 5z"/>',
    pin: '<path d="M12 20.500s-6.500-5.700-6.500-10.500a6.500 6.500 0 0 1 13 0c0 4.800-6.500 10.500-6.500 10.500z"/><circle cx="12" cy="10" r="2.300"/>',
    person: '<circle cx="12" cy="8.500" r="3.800"/><path d="M4.500 19.500c.8-3.500 3.700-5 7.500-5s6.700 1.500 7.500 5"/>',
    bell: '<path d="M6 16.500V11a6 6 0 0 1 12 0v5.500l1.500 1.500h-15zM10 20.500h4"/>',
    share: '<path d="M12 14.500V4M8.500 7L12 3.500 15.500 7M7.500 10.500H6.500a1.500 1.500 0 0 0-1.500 1.500v6.500A1.500 1.500 0 0 0 6.500 20h11a1.500 1.500 0 0 0 1.500-1.500V12a1.500 1.500 0 0 0-1.500-1.500h-1"/>',
    scale: '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M8 12.500a4 4 0 0 1 8 0zM12 12.500l1.200-1.800"/>',
    gear: '<path d="M4 7.500h9M17 7.500h3M4 16.500h3M11 16.500h9"/><circle cx="15" cy="7.500" r="2"/><circle cx="9" cy="16.500" r="2"/>'
  };
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function icon(n, s) { s = s || 22; return '<svg class="tb-i" width="' + s + '" height="' + s + '" viewBox="0 0 24 24" aria-hidden="true">' + P[n] + '</svg>'; }
  var TAG = { given: 'check', soon: 'clock', today: 'clock', overdue: 'alert', booked: 'calendar', none: 'question', later: 'calendar' };
  function StatusTag(p) { return '<span class="tb-tag ' + p.state + '">' + icon(TAG[p.state], 16) + esc(p.text) + '</span>'; }
  function PetBadge(p) { return '<span class="tb-pet ' + (p.color || 'slate') + ' ' + (p.size || '') + (p.archived ? ' archived' : '') + '" role="img" aria-label="' + esc(p.name) + '">' + (p.photo ? '<small>Photo</small>' : esc(p.name.charAt(0))) + '</span>'; }
  function Button(p) { return '<button type="button" class="tb-btn ' + (p.kind || 'main') + '"' + (p.disabled ? ' disabled' : '') + (p.act ? ' data-act="' + p.act + '"' : '') + (p.i == null ? '' : ' data-i="' + p.i + '"') + '>' + (p.icon ? icon(p.icon) : '') + esc(p.label) + '</button>'; }
  function DueCard(p) {
    if (p.first) return '<article class="tb-card first tb-field-' + p.pet.color + '"><div class="tb-first-top">' + PetBadge(p.pet) + '<div><h3 class="tb-t">' + esc(p.item) + '</h3><p class="tb-d">' + esc(p.detail) + '</p>' + StatusTag(p.status) + '</div></div><div class="tb-stack">' + (p.actions || []).map(Button).join('') + '</div></article>';
    return '<article class="tb-card"><button type="button" class="tb-due">' + PetBadge(p.pet) + '<div><div class="tb-h">' + esc(p.item) + '</div><p class="tb-d">' + esc(p.detail) + '</p>' + StatusTag(p.status) + '</div>' + icon('next', 20) + '</button></article>';
  }
  function TripCard(p) {
    return '<article class="tb-card"><div class="tb-first-top"><span class="tb-pets">' + p.pets.map(function (x) { return PetBadge(x); }).join('') + '</span><div><h3 class="tb-h">' + esc(p.title) + '</h3><p class="tb-d">' + esc(p.detail) + '</p></div></div>' +
      p.pets.map(function (x) { return '<div class="tb-trip-row"><span><b class="tb-h">' + esc(x.name) + '</b><span class="tb-d">' + esc(x.item) + '</span></span><span class="tb-fig">' + esc(x.date) + '</span></div>'; }).join('') + '<div style="margin-top:12px">' + Button(p.action) + '</div></article>';
  }
  function DoseSticker(p) {
    return '<div class="tb-sticker' + (p.land ? ' hit' : '') + '"><div class="tb-sticker-band tb-field-' + (p.color || 'slate') + '"><b class="tb-h">' + esc(p.item) + '</b><small>' + esc(p.kind || 'Vaccine') + '</small></div><div class="tb-sticker-body">' +
      (p.photo === false ? '<button type="button" class="tb-photo add">' + icon('camera', 24) + 'Add photo</button>' : '<div class="tb-photo">' + icon('camera', 24) + 'Sticker photo</div>') +
      '<dl class="tb-facts">' + p.facts.map(function (f) { return '<div><dt>' + esc(f[0]) + '</dt><dd>' + esc(f[1]) + '</dd></div>'; }).join('') + '</dl>' +
      (p.stamp ? '<div class="tb-stamp' + (p.land ? ' land' : '') + '"><b>' + esc(p.stampWord || 'Given') + '</b><span>' + esc(p.stamp) + '</span></div>' : '') + '</div></div>';
  }
  function DoseLine(p) {
    return '<ol class="tb-line">' + p.doses.map(function (d) { return '<li class="' + d.kind + '"><span class="tb-node ' + d.kind + '">' + icon({ given: 'check', next: 'calendar', unknown: 'question' }[d.kind], 22) + '</span><div><span class="tb-fig">' + esc(d.date) + '</span><p class="tb-d">' + esc(d.detail) + '</p>' + (d.status ? StatusTag(d.status) : '') + '</div></li>'; }).join('') + '</ol>';
  }
  function Options(p) {
    return '<div class="tb-options" role="' + (p.many ? 'group' : 'radiogroup') + '" aria-label="' + esc(p.label) + '">' + p.items.map(function (o, i) {
      return '<button type="button" class="tb-opt" role="' + (p.many ? 'checkbox' : 'radio') + '" aria-checked="' + !!o.on + '" data-i="' + (p.key ? p.key + '.' : '') + i + '">' + (o.pet ? PetBadge(o.pet) : '') + '<span><span class="tb-h">' + esc(o.title) + '</span>' + (o.detail ? '<span class="tb-d">' + esc(o.detail) + '</span>' : '') + '</span><span class="tb-tick">' + icon('check', 16) + '</span></button>';
    }).join('') + '</div>';
  }
  function Field(p) {
    var bad = p.error ? ' aria-invalid="true" aria-describedby="' + p.id + '-e"' : '';
    return '<div class="tb-field' + (p.error ? ' bad' : '') + '"><label for="' + p.id + '">' + esc(p.label) + '</label>' + (p.lines ? '<textarea id="' + p.id + '" rows="' + p.lines + '" placeholder="' + esc(p.placeholder) + '"' + bad + '>' + esc(p.value) + '</textarea>' : '<input id="' + p.id + '" value="' + esc(p.value) + '" placeholder="' + esc(p.placeholder) + '"' + bad + '>') + (p.error ? '<p class="tb-err" id="' + p.id + '-e">' + icon('alert', 20) + '<span>' + esc(p.error) + '</span></p>' : p.hint ? '<p class="tb-d">' + esc(p.hint) + '</p>' : '') + '</div>';
  }
  function StepHeader(p) { return '<header class="tb-step"><div class="tb-bar" role="progressbar" aria-valuemin="0" aria-valuemax="' + p.of + '" aria-valuenow="' + p.step + '" aria-label="Step ' + p.step + ' of ' + p.of + '"><i style="width:' + (100 * p.step / p.of) + '%"></i></div><nav><button type="button" data-act="back" aria-label="Back">' + icon('back') + '</button><span class="tb-d">Step ' + p.step + ' of ' + p.of + '</span><button type="button" data-act="close" aria-label="Save draft and close">' + icon('close') + '</button></nav></header>'; }
  function Toast(p) { return '<div class="tb-toast' + (p.enter ? ' in' : '') + '" role="status"><span>' + esc(p.text) + '</span>' + (p.action ? '<button type="button" data-act="undo">' + esc(p.action) + '</button>' : '') + '</div>'; }
  function ReminderPreview(p) { return '<div class="tb-notif"><span class="tb-app">' + icon('book', 24) + '</span><div><p><b>' + esc(p.title) + '</b></p><p>' + esc(p.text) + '</p></div><time>' + esc(p.time) + '</time></div>'; }
  function EmptyState(p) { return '<div class="tb-empty"><div class="tb-ghost">' + icon(p.icon || 'camera', 32) + '</div><h3 class="tb-t">' + esc(p.title) + '</h3><p class="tb-d">' + esc(p.text) + '</p>' + (p.action ? Button(p.action) : '') + '</div>'; }
  function Tabs(on) { return '<div class="tb-tabs" aria-hidden="true">' + [['Due', 'list'], ['Pets', 'book'], ['Vets', 'vet'], ['Settings', 'gear']].map(function (t) { return '<span class="' + (t[0] === on ? 'on' : '') + '">' + icon(t[1], 24) + t[0] + '</span>'; }).join('') + '</div>'; }
  function Phone(inner) { return '<section class="tb-phone"><div class="tb-status" aria-hidden="true"><span>9:41</span><svg width="27" height="20" viewBox="0 0 27 20" fill="none" stroke="currentColor"><rect x="1" y="4" width="22" height="12" rx="4" stroke-width="1.5"/><rect x="3.500" y="6.500" width="17" height="7" rx="2" fill="currentColor" stroke="none"/><path d="M25.500 8.500v3" stroke-width="2" stroke-linecap="round"/></svg></div>' + inner + '</section>'; }

  /* Weight. Grams are whole numbers and days are "2026-12-28". */
  var MONTHS = 'January February March April May June July August September October November December'.split(' '), DAY = 864e5;
  function ms(d) { var p = d.split('-'); return Date.UTC(+p[0], p[1] - 1, +p[2]); }
  function longDate(d, today) { var x = new Date(ms(d)); return x.getUTCDate() + ' ' + MONTHS[x.getUTCMonth()] + (today && today.slice(0, 4) === d.slice(0, 4) ? '' : ' ' + x.getUTCFullYear()); }
  function shown(g, unit) { return unit === 'lb' ? Math.round(g / 45.359237) / 10 : Math.round(g / 10) / 100; }
  function weight(g, unit) { return shown(g, unit) + '\u00a0' + (unit || 'kg'); }
  function change(a, b, unit) { var d = Math.round((shown(b, unit) - shown(a, unit)) * 100) / 100; return d ? (d < 0 ? 'Down ' : 'Up ') + Math.abs(d) + '\u00a0' + (unit || 'kg') : 'No change'; }
  function byDay(list) { return list.map(function (e, i) { return { d: e.d, g: e.g, i: i }; }).sort(function (a, b) { return ms(a.d) - ms(b.d) || a.i - b.i; }); }
  var RANGE = { '3m': [3, 'the last 3 months'], '1y': [12, 'the last year'] };
  function rangeStart(range, all, today) { if (!RANGE[range]) return ms(all[0].d); var x = new Date(ms(today)); x.setUTCMonth(x.getUTCMonth() - RANGE[range][0]); return +x; }
  function within(range, all, today) { var from = rangeStart(range, all, today); return all.filter(function (e) { return ms(e.d) >= from; }); }
  /* The shortest range with two weights in it, so the graph never opens empty. */
  function weightRange(list, today) { var all = byDay(list); return ['3m', '1y'].filter(function (r) { return all.length && within(r, all, today).length > 1; })[0] || 'all'; }
  /* More than 30% away from the weight before it. Exactly 30% does not ask. */
  function bigChange(before, g) { return Math.abs(g - before) * 10 > before * 3; }
  function xTicks(from, to) {
    var days = (to - from) / DAY, every = days <= 100 ? 1 : days <= 400 ? 3 : days <= 800 ? 6 : 12 * Math.ceil(days / 1830), x = new Date(from), y = x.getUTCFullYear(), m = 0, out = [], t;
    while ((t = Date.UTC(y, m, 1)) <= to) { if (t >= from) out.push([t, m % 12 || days <= 100 ? MONTHS[m % 12].slice(0, 3) : String(y + m / 12)]); m += every; }
    return out;
  }
  function yTicks(lo, hi) {
    /* At least a fifth of the weight, so 100 g never looks like a cliff. */
    var span = Math.max(hi - lo, hi * 0.2), mid = (hi + lo) / 2, a = Math.max(0, mid - span / 2), b = mid + span / 2, step, i, out = [];
    [0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500].some(function (s) { step = s; return Math.ceil(b / s) - Math.floor(a / s) <= 4; });
    for (i = Math.floor(a / step); i <= Math.ceil(b / step); i++) out.push(Math.round(i * step * 100) / 100);
    return out;
  }
  function WeightGraph(p) {
    var u = p.unit || 'kg', all = byDay(p.entries), n = all.length, last = all[n - 1];
    if (!n) return EmptyState({ icon: 'scale', title: 'No weights yet', text: 'Add the weight from the last vet visit, or from your own scales.', action: p.action });
    function card(big, small, rest, edit) { return '<div class="tb-card tb-weight"><div class="tb-whead" aria-live="polite"><div><div class="tb-h1">' + big + '</div><p class="tb-d">' + small + '</p></div>' + (edit ? '<button type="button" class="tb-chip">Edit</button>' : '') + '</div>' + rest + '</div>'; }
    function plain(t) { return card(weight(last.g, u), longDate(last.d), '<p class="tb-d">' + t + '</p>'); }
    if (n === 1) return plain('The graph starts with the second weight.');
    var range = p.range || weightRange(p.entries, p.today), pts = within(range, all, p.today);
    if (pts.length < 2) return plain((pts.length ? 'No other weight in ' : 'No weights in ') + RANGE[range][1] + '.');

    var W = 303, H = 202, L = 8, R = 262, top = 26, base = 174, from = rangeStart(range, all, p.today), to = Math.max(ms(p.today), ms(last.d));
    var vals = pts.map(function (e) { return shown(e.g, u); }), lo = Math.min.apply(0, vals), hi = Math.max.apply(0, vals), ys = yTicks(lo, hi), y0 = ys[0], y1 = ys[ys.length - 1];
    function X(t) { return Math.round((L + (R - L) * (t - from) / (to - from || 1)) * 10) / 10; }
    function Y(v) { return Math.round((base - (base - top) * (v - y0) / (y1 - y0)) * 10) / 10; }
    var P = pts.map(function (e, k) { return [X(ms(e.d)), Y(vals[k])]; }), svg = '<text class="tb-ax" x="' + W + '" y="10" text-anchor="end">' + u + '</text>', gap = false, d = '', first = pts[0], end = pts[pts.length - 1];
    ys.forEach(function (v) { svg += '<path class="tb-grid" d="M0 ' + Y(v) + 'H' + (R + 8) + '"/><text class="tb-ax" x="' + W + '" y="' + (Y(v) + 4) + '" text-anchor="end">' + v + '</text>'; });
    var xs = xTicks(from, to), few = xs.length < 2;
    if (few) xs = [[ms(first.d), longDate(first.d).split(' ')], [ms(end.d), longDate(end.d).split(' ')]].map(function (t) { return [t[0], t[1][0] + ' ' + t[1][1].slice(0, 3)]; });
    xs.forEach(function (t, k) { svg += '<text class="tb-ax" x="' + (few ? (k ? R + 6 : 0) : Math.max(X(t[0]), 14)) + '" y="' + (H - 6) + '" text-anchor="' + (few ? (k ? 'end' : 'start') : 'middle') + '">' + t[1] + '</text>'; });
    P.forEach(function (q, k) {
      if (!k) { d = 'M' + q; return; }
      var far = ms(pts[k].d) - ms(pts[k - 1].d) > 183 * DAY;
      if (far) { gap = true; svg += '<path class="tb-wgap" d="M' + P[k - 1] + 'L' + q + '"/>'; }
      d += (far ? 'M' : 'L') + q;
    });
    svg += '<path class="tb-wline" d="' + d + '"/>';
    var sel = pts.map(function (e) { return e.i; }).indexOf(p.pick == null ? -1 : p.pick), dense = pts.length > 14;
    if (sel > -1) svg += '<path class="tb-cross" d="M' + P[sel][0] + ' 12V' + base + '"/>';
    P.forEach(function (q, k) { if (!dense || k === sel || k === P.length - 1) svg += '<circle class="tb-dot' + (pts[k].i === p.fresh ? ' fresh' : '') + '" cx="' + q[0] + '" cy="' + q[1] + '" r="' + (k === sel ? 9 : 6) + '"/>'; });
    if (pts.length === 2 && sel < 0) P.forEach(function (q, k) { svg += '<text class="tb-ax strong" x="' + (k ? q[0] + 6 : q[0] - 6) + '" y="' + (q[1] + ((k ? vals[1] > vals[0] : vals[0] >= vals[1]) ? -12 : 23)) + '" text-anchor="' + (k ? 'end' : 'start') + '">' + weight(pts[k].g, u) + '</text>'; });
    var hits = P.map(function (q, k) {
      var a = k ? (P[k - 1][0] + q[0]) / 2 : 0, b = k < P.length - 1 ? (q[0] + P[k + 1][0]) / 2 : W;
      return '<button type="button" class="tb-hit" data-i="w.' + pts[k].i + '" aria-pressed="' + (k === sel) + '"' + (k === sel ? ' data-focus' : '') + ' aria-label="' + weight(pts[k].g, u) + ', ' + longDate(pts[k].d) + '" style="left:' + (100 * a / W).toFixed(2) + '%;width:' + (100 * (b - a) / W).toFixed(2) + '%"></button>';
    }).join('');
    var alt = pts.length + ' weights, from ' + weight(first.g, u) + ' on ' + longDate(first.d) + ' to ' + weight(end.g, u) + ' on ' + longDate(end.d) + '. Lowest ' + weight(Math.min.apply(0, pts.map(function (e) { return e.g; })), u) + ', highest ' + weight(Math.max.apply(0, pts.map(function (e) { return e.g; })), u) + '.';
    var body = '<div class="tb-plot"><svg viewBox="0 0 ' + W + ' ' + H + '" aria-hidden="true">' + svg + '</svg>' + hits + '</div><p class="tb-d tb-alt">' + alt + '</p>' + (gap ? '<p class="tb-d tb-gapkey"><svg width="28" height="8" aria-hidden="true"><path class="tb-wgap" d="M2 4H26"/></svg><span>More than 6 months without a weight</span></p>' : '');
    return sel > -1 ? card(weight(pts[sel].g, u), longDate(pts[sel].d), body, true) : card(weight(end.g, u), change(first.g, end.g, u) + ' since ' + longDate(first.d, p.today), body);
  }
  function WeightList(p) {
    var all = byDay(p.entries), range = p.range || weightRange(p.entries, p.today), pts = within(range, all, p.today).reverse(), older = all.length - pts.length;
    return '<div class="tb-card tb-wlist">' + pts.map(function (e) { return '<button type="button"><span>' + longDate(e.d) + '</span><span class="tb-fig">' + weight(e.g, p.unit) + '</span>' + icon('next', 20) + '</button>'; }).join('') + '</div>' + (older ? Button({ label: 'Show ' + older + ' older', kind: 'quiet', act: 'older' }) : '');
  }

  /* Vaccination card. The same facts and the same words on the screen and in the PDF. */
  function shortDate(d) { var x = new Date(ms(d)); return x.getUTCDate() + ' ' + MONTHS[x.getUTCMonth()].slice(0, 3) + ' ' + x.getUTCFullYear(); }
  function givenLine(e) { return e.given ? (e.licence ? 'Renewed ' : 'Given ') + shortDate(e.given) : 'Not given yet'; }
  /* Dates only. "Overdue by 5 days" would be wrong the day after a PDF is sent. */
  function nextLine(e, today) { if (!e.next) return 'No next date entered'; var past = ms(e.next) < ms(today); return (e.licence ? (past ? 'Expired ' : 'Expires ') : past ? 'Was due ' : 'Next due ') + shortDate(e.next); }
  function face(pet) { return pet.photo ? '<span class="tb-face" role="img" aria-label="Photo of ' + esc(pet.name) + '">' + icon('camera', 20) + 'Photo</span>' : PetBadge(pet); }
  function allergyText(pet) { return (pet.allergies || []).length ? pet.allergies : [{ what: 'No allergies recorded' }]; }
  function VaccinationCard(p) {
    var pet = p.pet, none = !(pet.allergies || []).length;
    return '<article class="tb-vcard"><header class="tb-vtop tb-field-' + pet.color + '"><p class="tb-vlabel"><span>Vaccination card</span><span>Recorded by the owner</span></p><div class="tb-vwho">' + face(pet) + '<div><h1 class="tb-q">' + esc(pet.name) + '</h1><p>' + esc(pet.kind) + '</p>' + (pet.born ? '<p>Born ' + esc(pet.born) + '</p>' : '') + '</div></div></header><div class="tb-vbody">' +
      allergyText(pet).map(function (a) { return '<div class="tb-vallergy' + (none ? ' none' : '') + '">' + (none ? '' : icon('alert', 22)) + '<div><b class="tb-h">' + esc(a.what) + '</b>' + (a.detail ? '<p class="tb-d">' + esc(a.detail) + '</p>' : '') + '</div></div>'; }).join('') +
      '<ul class="tb-vitems">' + pet.items.map(function (e, k) {
        return '<li>' + (e.photo ? '<button type="button" class="tb-vphoto" data-i="photo.' + k + '" aria-label="' + esc(e.item) + ', show the photo larger">' + icon('camera', 20) + '</button>' : '<span class="tb-vphoto none">No photo</span>') +
          '<div><b class="tb-h">' + esc(e.item) + '</b><p class="tb-vdate">' + givenLine(e) + '</p><p class="tb-vdate">' + nextLine(e, p.today) + '</p><p class="tb-d">' + [e.product, e.batch && 'Batch ' + e.batch, e.vet].filter(Boolean).map(function (x, n, all) { return '<span>' + esc(x) + (n < all.length - 1 ? ',' : '') + '</span>'; }).join(' ') + '</p></div></li>';
      }).join('') + '</ul><dl class="tb-vfacts">' + (pet.chip ? '<div><dt>Microchip</dt><dd>' + esc(pet.chip) + '</dd></div>' : '') + (pet.vet ? '<div><dt>Usual vet</dt><dd>' + esc(pet.vet.name) + (pet.vet.clinic ? '<br>' + esc(pet.vet.clinic) : '') + '</dd></div>' : '') + '</dl><p class="tb-vnote">Supports the paper booklet. Not an official certificate.</p></div></article>';
  }
  /* A4, 595 x 842 points. The facts come first. The photos stand below them, or on page 2 if there is no room. */
  function pageItems(p) { return p.pet.items.filter(function (e) { return p.licence || !e.licence; }); }
  function photoGrid(list) { return '<div class="pg-grid">' + list.map(function (e) { return '<p><i>' + icon('camera', 22) + '</i><strong>' + esc(e.item) + '</strong><br>' + givenLine(e) + '</p>'; }).join('') + '</div>'; }
  function pageFoot(p) { return '<footer>Recorded by the owner. This card supports the paper booklet and is not an official certificate.<br>Made with TailDue on ' + longDate(p.today) + '. It does not update after that day.</footer></div>'; }
  function photosFit(p) { var list = pageItems(p), rows = Math.ceil(list.filter(function (e) { return e.photo; }).length / 4); return rows * 201 + list.length * 39 <= 450; }
  function CardPage(p) {
    var pet = p.pet, items = pageItems(p), got = items.filter(function (e) { return e.photo; }), none = !(pet.allergies || []).length;
    return '<div class="tb-page" role="img" aria-label="PDF page: vaccination card for ' + esc(pet.name) + '"><header class="tb-field-' + pet.color + '">' + face(pet) + '<div><b>' + esc(pet.name) + '</b><p>' + esc(pet.kind) + (pet.born ? '<br>Born ' + esc(pet.born) : '') + (pet.chip ? '<br>Microchip ' + esc(pet.chip) : '') + '</p></div><p class="pg-r"><strong>Vaccination card</strong><br>Recorded by the owner<br>' + longDate(p.today) + '</p></header>' +
      '<p class="pg-al">' + (none ? '' : icon('alert', 18)) + '<span>' + allergyText(pet).map(function (a) { return '<strong>' + esc(a.what) + '</strong>' + (a.detail ? '. ' + esc(a.detail) : ''); }).join('<br>') + '</span></p>' +
      '<table><thead><tr><th>Item</th><th>Given</th><th>Next due</th><th>Batch</th><th>Vet</th></tr></thead><tbody>' + items.map(function (e) {
        return '<tr><td><strong>' + esc(e.item) + '</strong>' + (e.product ? '<br>' + esc(e.product) : '') + '</td><td>' + givenLine(e).replace(/^Given /, '') + '</td><td>' + nextLine(e, p.today).replace(/^Next due /, '') + '</td><td>' + esc(e.batch || '') + '</td><td>' + esc(e.vet || '') + '</td></tr>';
      }).join('') + '</tbody></table>' + (pet.vet ? '<p class="pg-vet"><strong>Usual vet</strong> ' + esc([pet.vet.name, pet.vet.clinic, p.phone && pet.vet.phone].filter(Boolean).join(', ')) + '</p>' : '') +
      (p.photos && got.length ? (photosFit(p) ? photoGrid(got) : '<p class="pg-vet">Sticker photos are on page 2.</p>') : '') + pageFoot(p);
  }
  function CardPhotos(p) {
    return '<div class="tb-page" role="img" aria-label="PDF page 2: sticker photos for ' + esc(p.pet.name) + '"><p class="pg-title"><strong>' + esc(p.pet.name) + '</strong><br>Sticker photos, page 2</p>' + photoGrid(pageItems(p).filter(function (e) { return e.photo; })) + pageFoot(p);
  }
  function SwitchRow(p) { return '<button type="button" class="tb-switch" role="switch" aria-checked="' + !!p.on + '" data-i="' + p.i + '"><span><span class="tb-h">' + esc(p.title) + '</span>' + (p.detail ? '<span class="tb-d">' + esc(p.detail) + '</span>' : '') + '</span><i></i></button>'; }

  /* Vets. A vet needs a name or a clinic; everything else can be missing. pets: [{name, color, usual}] */
  function vetName(v) { return v.name || v.clinic; }
  function names(list) { return list.length < 2 ? list.join('') : list.slice(0, -1).join(', ') + ' and ' + list[list.length - 1]; }
  function VetRow(v, k) {
    return '<article class="tb-card tb-prow"><button type="button" class="tb-due" data-act="open" data-i="' + k + '"><span class="tb-vetmark">' + icon('vet', 24) + '</span><div><div class="tb-h">' + esc(vetName(v)) + '</div>' + (v.name && v.clinic ? '<p class="tb-d">' + esc(v.clinic) + '</p>' : '') + '<p class="tb-d">' + (v.pets.length ? esc(names(v.pets.map(function (x) { return x.name; }))) : 'Not linked to a pet') + '</p></div></button>' + ((v.phones || []).length ? '<button type="button" class="tb-chip" aria-label="Call ' + esc(vetName(v)) + '">Call</button>' : '') + '</article>';
  }
  function VetPage(v) {
    var ph = v.phones || [], acts = (ph.length ? [['phone', 'Call'], ['message', 'Message']] : []).concat(v.address ? [['pin', 'Directions']] : []), rows = ph.map(function (x, k) { return [ph.length > 1 ? (k ? 'Other number, ' : 'Main number, ') + x.label : 'Phone', '<button type="button" class="tb-link">' + esc(x.n) + '</button>']; });
    if (v.address) rows.push(['Address', esc(v.address)]);
    if (v.email) rows.push(['Email', '<button type="button" class="tb-link">' + esc(v.email) + '</button>']);
    if (v.note) rows.push(['Note', esc(v.note)]);
    return '<div><h1 class="tb-h1">' + esc(vetName(v)) + '</h1>' + (v.name && v.clinic ? '<p class="tb-p">' + esc(v.clinic) + '</p>' : '') + '</div>' +
      (acts.length ? '<div class="tb-actions">' + acts.map(function (a) { return '<button type="button">' + icon(a[0], 24) + a[1] + '</button>'; }).join('') + '</div>' : '') +
      (ph.length ? '' : '<div class="tb-card tb-stack"><p class="tb-p">No phone number yet, so reminders cannot offer a call.</p>' + Button({ label: 'Add a number', kind: 'second', icon: 'phone' }) + '</div>') +
      (rows.length ? '<dl class="tb-card tb-details">' + rows.map(function (x) { return '<div><dt>' + x[0] + '</dt><dd>' + x[1] + '</dd></div>'; }).join('') + '</dl>' : '') +
      '<h2 class="tb-t tb-sec">Pets</h2>' + (v.pets.length ? '<div class="tb-card tb-vpets">' + v.pets.map(function (x) { return '<div>' + PetBadge({ name: x.name, color: x.color, size: 's' }) + '<b class="tb-h">' + esc(x.name) + '</b>' + (x.usual ? '<span class="tb-tag none">' + icon('check', 16) + 'Usual vet</span>' : '<button type="button" class="tb-chip" data-i="usual.' + x.k + '" aria-label="Make this the usual vet for ' + esc(x.name) + '">Make usual</button>') + '</div>'; }).join('') + '</div>' : '<div class="tb-card tb-stack"><p class="tb-p">No pet is linked to this vet.</p>' + Button({ label: 'Choose pets', kind: 'second' }) + '</div>') +
      (v.copied ? '<div class="tb-sec"><p class="tb-d">Copied from Contacts on ' + longDate(v.copied) + '. Changes you make there do not reach TailDue.</p>' + Button({ label: 'Replace from Contacts', kind: 'quiet' }) + '</div>' : '') +
      Button({ label: 'Remove vet', kind: 'quiet', act: 'remove' });
  }

  /* Dates. Months and years keep the day; 31 January plus a month is the last day of February. */
  function iso(t) { return new Date(t).toISOString().slice(0, 10); }
  function addMonths(d, n) { var p = d.split('-'), last = new Date(Date.UTC(+p[0], +p[1] + n, 0)); return iso(Date.UTC(last.getUTCFullYear(), last.getUTCMonth(), Math.min(+p[2], last.getUTCDate()))); }
  function addGap(d, gap) { return gap === '3 weeks' ? iso(ms(d) + 21 * DAY) : addMonths(d, gap === '1 month' ? 1 : 12); }
  function shiftDay(d, part, by) { return part === 'd' ? iso(ms(d) + by * DAY) : addMonths(d, part === 'm' ? by : 12 * by); }
  function dueState(next, today) {
    if (!next) return { state: 'none', text: 'No next date. Ask your vet' };
    var n = Math.round((ms(next) - ms(today)) / DAY), days = Math.abs(n) + (Math.abs(n) === 1 ? ' day' : ' days');
    return n < 0 ? { state: 'overdue', text: 'Overdue by ' + days, n: n } : !n ? { state: 'today', text: 'Due today', n: n } : n <= 30 ? { state: 'soon', text: 'Due in ' + days, n: n } : { state: 'later', text: longDate(next), n: n };
  }
  /* Stands for the phone's own date wheel. */
  function DateWheel(p) {
    return '<div class="tb-wheel' + (p.noDay ? ' two' : '') + '" role="group" aria-label="' + esc(p.label) + '">' + (p.noDay ? ['m', 'y'] : ['d', 'm', 'y']).map(function (part) {
      return '<div>' + [-1, 0, 1].map(function (by) { var x = shiftDay(p.d, part, by).split('-'), t = part === 'd' ? +x[2] : part === 'm' ? MONTHS[x[1] - 1] : x[0]; return by ? '<button type="button" data-i="' + p.key + '.' + part + '.' + by + '">' + t + '</button>' : '<b>' + t + '</b>'; }).join('') + '</div>';
    }).join('') + '</div>';
  }
  /* The due list just after the first record. records: [{pet, item, next}]. waiting: pets with pages but no dates yet, or with nothing at all: [{pet, pages, k}]. last: the pet recorded last. */
  function FirstDue(p) {
    var list = (p.records || []).slice().sort(function (a, b) { return (a.next || '9999') < (b.next || '9999') ? -1 : 1; }), html = '<h1 class="tb-h1">Due</h1>';
    if (p.reminders === 'off' || p.reminders === 'denied') html += '<div class="tb-card tb-stack"><div class="tb-vallergy off">' + icon('bell', 24) + '<div><b class="tb-h">Reminders are off</b><p class="tb-d">This list still works, but the phone will not tell you when something is due.</p></div></div>' + Button({ label: p.reminders === 'off' ? 'Turn on reminders' : 'Open Settings', kind: 'second', act: p.reminders === 'off' ? 'ask' : '' }) + '</div>';
    list.forEach(function (e, k) {
      var st = dueState(e.next, p.today), urgent = !k && st.n <= 30;
      html += urgent ? DueCard({ first: true, pet: e.pet, item: e.item, detail: e.pet.name + (st.n ? ', due ' + longDate(e.next, p.today) : ''), status: st, actions: [{ label: 'Add your vet', icon: 'vet' }, { label: 'Record as given', kind: 'second' }] }) : DueCard({ pet: e.pet, item: e.item, detail: e.pet.name, status: st });
    });
    (p.waiting || []).forEach(function (w) {
      html += w.pages ? '<div class="tb-card tb-stack"><div class="tb-vallergy off">' + icon('book', 24) + '<div><b class="tb-h">' + esc(w.pet.name) + '\u2019s booklet</b><p class="tb-d">' + w.pages + (w.pages === 1 ? ' page' : ' pages') + ', no dates added yet</p></div></div>' + Button({ label: 'Add the dates', kind: 'second', act: 'dates', i: w.k }) + Button({ label: 'Add another page', kind: 'quiet', act: 'page', i: w.k }) + '</div>' :
        '<div class="tb-card tb-stack"><div class="tb-row">' + PetBadge(w.pet) + '<div><b class="tb-h">' + esc(w.pet.name) + '</b><p class="tb-d">No vaccine recorded yet</p></div></div>' + Button({ label: 'Continue', act: 'resume', i: w.k }) + '</div>';
    });
    return html + (p.last ? '<div class="tb-sec">' + Button({ label: 'Add ' + p.last.pet.name + '\u2019s next sticker', icon: 'plus', kind: 'second', act: 'more', i: p.last.k }) + '</div>' : '') + Button({ label: 'Add another pet', kind: 'quiet', act: 'newpet' });
  }

  /* Pets. birth: YYYY-MM-DD. about: the owner only knows month and year. */
  function age(birth, today, about) {
    if (!birth || birth > today) return '';
    var a = birth.split('-'), b = today.split('-'), days = Math.round((ms(today) - ms(birth)) / DAY), months = (b[0] - a[0]) * 12 + (b[1] - a[1]) - (+b[2] < +a[2] ? 1 : 0);
    var n = months >= 12 ? [Math.floor(months / 12), 'year'] : months >= 2 ? [months, 'month'] : days >= 7 ? [Math.floor(days / 7), 'week'] : [days, 'day'];
    return (about ? 'about ' : '') + n[0] + ' ' + n[1] + (n[0] === 1 ? '' : 's');
  }
  function born(p) { return !p.birth ? '' : p.about ? 'about ' + longDate(p.birth).replace(/^\d+ /, '') : longDate(p.birth); }
  function up(t) { return t.charAt(0).toUpperCase() + t.slice(1); }
  /* "Dog, 4 years". An archived pet does not keep getting older, so its age is left out. */
  function kindLine(p, today) { var t = p.archived ? '' : age(p.birth, today, p.about); return (p.species || p.kind) + (t ? ', ' + t : ''); }
  /* Says what looks odd about a microchip number. Never stops the owner from saving it. */
  function chipNote(v) {
    var c = String(v || '').replace(/[\s-]/g, ''); if (!c) return '';
    if (/\D/.test(c)) return 'Most chip numbers have only digits. Check it, or save it as it is.';
    return c.length === 15 || c.length === 9 || c.length === 10 ? '' : 'This has ' + c.length + (c.length === 1 ? ' digit' : ' digits') + '. Most chips have 15. Check it, or save it as it is.';
  }
  function PetRow(p, k, today) {
    var st = p.next && dueState(p.next.date, today), line = p.archived ? 'Archived ' + shortDate(p.archived) : !p.next ? 'No vaccine recorded yet' : st.state === 'later' ? p.next.item + ', ' + shortDate(p.next.date) : p.next.item;
    return '<article class="tb-card tb-prow"><button type="button" class="tb-due" data-act="open" data-i="' + k + '">' + PetBadge(p) + '<div><div class="tb-h">' + esc(p.name) + '</div><p class="tb-d">' + esc(line) + '</p>' + (!p.archived && st && st.state !== 'later' ? StatusTag(st.state === 'none' ? { state: 'none', text: 'No next date' } : st) : '') + '</div></button>' + (p.next ? '<button type="button" class="tb-chip" aria-label="Vaccination card for ' + esc(p.name) + '">Card</button>' : '') + '</article>';
  }
  /* pets: [{name, color, next: {item, date}, archived}]. Living pets by name, so a pet is always in the same place. */
  function PetsList(p) {
    var all = p.pets.map(function (x, k) { return [x, k]; }).sort(function (a, b) { return a[0].name.localeCompare(b[0].name); }), old = all.filter(function (x) { return x[0].archived; }), here = all.filter(function (x) { return !x[0].archived; });
    function rows(list) { return list.map(function (x) { return PetRow(x[0], x[1], p.today); }).join(''); }
    if (p.archive) return '<div class="tb-nav"><button type="button" class="tb-back" data-act="list">' + icon('back') + 'Pets</button></div><h1 class="tb-h1">Archived pets</h1><p class="tb-d">No reminders for these pets. Their records stay here.</p>' + rows(old);
    return '<h1 class="tb-h1">Pets</h1>' + (here.length ? rows(here) + Button({ label: 'Add a pet', icon: 'plus', kind: 'quiet' }) : EmptyState({ icon: 'book', title: 'No pets here', text: 'Add a pet to start its booklet.', action: { label: 'Add a pet', icon: 'plus' } })) +
      (old.length ? '<div class="tb-card tb-wlist"><button type="button" data-act="archived"><span class="tb-h">Archived pets</span><span class="tb-d">' + old.length + '</span>' + icon('next', 20) + '</button></div>' : '');
  }
  /* A pet's page. allergies: [{what, happened, level}], items: [{sticker, doses}], notes: [{date, text}], newest first. */
  function PetPage(p, today) {
    var off = p.archived, items = p.items || [], bad = (p.allergies || []).map(function (a, k) { return [a, k]; }).sort(function (a, b) { return (b[0].level === 'Serious') - (a[0].level === 'Serious'); }), notes = p.notes || [], html = '';
    function row(act, k, inner) { return off ? '<div class="tb-due">' + inner + '</div>' : '<button type="button" class="tb-due" data-act="' + act + '" data-i="' + k + '">' + inner + icon('next', 20) + '</button>'; }
    html += '<div class="tb-first-top" style="align-items:center;margin:0">' + PetBadge({ name: p.name, color: p.color, size: 'l', photo: p.photo, archived: off }) + '<div style="flex:1;min-width:0"><h1 class="tb-h1">' + esc(p.name) + '</h1><p class="tb-d">' + esc(kindLine(p, today)) + '</p></div>' + (items.length ? '<button type="button" class="tb-chip" aria-label="Vaccination card for ' + esc(p.name) + '">Card</button>' : '') + '</div>';
    if (off) html += '<div class="tb-card"><p class="tb-p">Archived on ' + longDate(off) + '. No reminders. Everything you recorded is still here.</p></div>';
    bad.forEach(function (x) { var a = x[0], k = x[1]; html += '<article class="tb-card tb-watch">' + row('allergy', k, '<span class="tb-red">' + icon('alert', 24) + '</span><div><div class="tb-h">Allergic to ' + esc(a.what) + '</div><p class="tb-d">' + esc([a.happened, a.level].filter(Boolean).map(function (t) { return t.replace(/\.$/, '') + '.'; }).join(' ')) + '</p></div>') + '</article>'; });
    if (p.weight) html += '<article class="tb-card">' + row('weight', 0, '<span style="color:var(--ink)">' + icon('scale', 24) + '</span><div><div class="tb-h">' + esc(p.weight.value) + '</div><p class="tb-d">' + esc(p.weight.change) + '</p></div>') + '</article>';
    if (!items.length && !off) html += '<div class="tb-card tb-stack"><p class="tb-p">No vaccine recorded yet.</p>' + Button({ label: 'Add the newest sticker', icon: 'plus' }) + '</div>';
    items.forEach(function (x) { html += '<h2 class="tb-t tb-sec">' + esc(x.sticker.item) + '</h2>' + DoseSticker(x.sticker) + DoseLine({ doses: off ? x.doses.filter(function (d) { return d.kind === 'given'; }) : x.doses }); });
    if (p.vet) html += '<div class="tb-nav tb-sec"><h2 class="tb-t">Usual vet</h2>' + (off ? '' : '<button type="button" class="tb-chip" data-act="vet">Change</button>') + '</div><article class="tb-card tb-prow"><div class="tb-due"><span class="tb-vetmark">' + icon('vet', 24) + '</span><div><div class="tb-h">' + esc(vetName(p.vet)) + '</div>' + (p.vet.name && p.vet.clinic ? '<p class="tb-d">' + esc(p.vet.clinic) + '</p>' : '') + '</div></div>' + (p.vet.phone && !off ? '<button type="button" class="tb-chip" aria-label="Call ' + esc(vetName(p.vet)) + '">Call</button>' : '') + '</article>';
    if (notes.length) html += '<div class="tb-nav tb-sec"><h2 class="tb-t">Notes</h2>' + (off ? '' : '<button type="button" class="tb-chip" data-act="note">Add</button>') + '</div>' + notes.map(function (n, k) { return '<article class="tb-card">' + row('note', k, '<div style="flex:1;min-width:0"><p class="tb-d">' + longDate(n.date) + '</p><p class="tb-p tb-note3">' + esc(n.text) + '</p></div>') + '</article>'; }).join('');
    var facts = [['Breed', p.breed], ['Sex', p.sex], ['Born', up(born(p))], ['Microchip', p.chip]].filter(function (f) { return f[1]; });
    if (facts.length) html += '<h2 class="tb-t tb-sec">Details</h2><dl class="tb-card tb-details">' + facts.map(function (f) { return '<div><dt>' + f[0] + '</dt><dd>' + esc(f[1]) + '</dd></div>'; }).join('') + '</dl>';
    if (off) return html + '<div class="tb-sec tb-stack">' + Button({ label: 'Bring ' + p.name + ' back', kind: 'second', act: 'bring' }) + Button({ label: 'Delete ' + p.name, kind: 'quiet', act: 'delete' }) + '</div>';
    var add = [['allergy', bad.length ? 'Another allergy' : 'An allergy']].concat(p.weight ? [] : [['weight', 'A weight']], p.vet ? [] : [['vet', 'The usual vet']], notes.length ? [] : [['note', 'A note']], facts.length || p.photo ? [] : [['edit', 'Photo, breed and birthday']]);
    return html + '<h2 class="tb-t tb-sec">Add to ' + esc(p.name) + '\u2019s page</h2><div class="tb-card tb-wlist">' + add.map(function (a) { return '<button type="button" data-act="' + a[0] + '"><span class="tb-h">' + a[1] + '</span>' + icon('plus', 20) + '</button>'; }).join('') + '</div>' + Button({ label: 'Archive ' + p.name, kind: 'quiet', act: 'archive' });
  }

  /* Tiny runner for the interaction previews: one state, one pure step function, one draw function. */
  function run(el, first, step, draw) {
    var state = first;
    /* Redrawing the same screen keeps its scroll position. */
    function paint() {
      var was = {}; [['.tb-scroll', 'h1'], ['.tb-sheet', 'h2']].forEach(function (x) { var e = el.querySelector(x[0]), h = e && e.querySelector(x[1]); if (h) was[x[0]] = [h.textContent, e.scrollTop]; });
      el.innerHTML = draw(state);
      [['.tb-scroll', 'h1'], ['.tb-sheet', 'h2']].forEach(function (x) { var e = el.querySelector(x[0]), h = e && e.querySelector(x[1]), w = was[x[0]]; if (h && w && w[0] === h.textContent) e.scrollTop = w[1]; });
    }
    el.addEventListener('click', function (e) {
      var b = e.target.closest('[data-act],[data-i]'); if (!b || b.disabled) return;
      var at = b.getAttribute('data-act') || 'pick', next = step(state, at, b.getAttribute('data-i'));
      if (next !== state) { state = next; paint(); var f = el.querySelector('[data-focus]'); if (f) f.focus({ preventScroll: true }); }
    });
    paint();
  }
  window.TailDue = { icon: icon, StatusTag: StatusTag, PetBadge: PetBadge, Button: Button, DueCard: DueCard, TripCard: TripCard, DoseSticker: DoseSticker, DoseLine: DoseLine, OptionRow: Options, TextField: Field, StepHeader: StepHeader, WeightGraph: WeightGraph, VaccinationCard: VaccinationCard, CardPage: CardPage, CardPhotos: CardPhotos, SwitchRow: SwitchRow, addGap: addGap, shiftDay: shiftDay, dueState: dueState, DateWheel: DateWheel, age: age, born: born, chipNote: chipNote, kindLine: kindLine, PetsList: PetsList, PetPage: PetPage, FirstDue: FirstDue, VetRow: VetRow, VetPage: VetPage, vetName: vetName, names: names, shortDate: shortDate, WeightList: WeightList, weight: weight, longDate: longDate, weightRange: weightRange, bigChange: bigChange, Toast: Toast, ReminderPreview: ReminderPreview, EmptyState: EmptyState, Tabs: Tabs, Phone: Phone, run: run };
})();
