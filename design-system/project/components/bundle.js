/* @ds-bundle: {"format":4,"namespace":"TikaBook","components":[{"name":"DoseSticker"},{"name":"DoseLine"},{"name":"DueCard"},{"name":"TripCard"},{"name":"StatusTag"},{"name":"PetBadge"},{"name":"Button"},{"name":"OptionRow"},{"name":"TextField"},{"name":"StepHeader"},{"name":"Toast"},{"name":"ReminderPreview"},{"name":"EmptyState"},{"name":"RecordDose"},{"name":"BookingLoop"},{"name":"RecordVisit"},{"name":"DueScreen"},{"name":"PetScreen"},{"name":"LargeText"}]} */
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
    gear: '<path d="M4 7.500h9M17 7.500h3M4 16.500h3M11 16.500h9"/><circle cx="15" cy="7.500" r="2"/><circle cx="9" cy="16.500" r="2"/>'
  };
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function icon(n, s) { s = s || 22; return '<svg class="tb-i" width="' + s + '" height="' + s + '" viewBox="0 0 24 24" aria-hidden="true">' + P[n] + '</svg>'; }
  var TAG = { given: 'check', soon: 'clock', today: 'clock', overdue: 'alert', booked: 'calendar', none: 'question', later: 'calendar' };
  function StatusTag(p) { return '<span class="tb-tag ' + p.state + '">' + icon(TAG[p.state], 16) + esc(p.text) + '</span>'; }
  function PetBadge(p) { return '<span class="tb-pet ' + (p.color || 'slate') + ' ' + (p.size || '') + (p.archived ? ' archived' : '') + '" role="img" aria-label="' + esc(p.name) + '">' + esc(p.name.charAt(0)) + '</span>'; }
  function Button(p) { return '<button type="button" class="tb-btn ' + (p.kind || 'main') + '"' + (p.disabled ? ' disabled' : '') + (p.act ? ' data-act="' + p.act + '"' : '') + '>' + (p.icon ? icon(p.icon) : '') + esc(p.label) + '</button>'; }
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
      return '<button type="button" class="tb-opt" role="' + (p.many ? 'checkbox' : 'radio') + '" aria-checked="' + !!o.on + '" data-i="' + i + '">' + (o.pet ? PetBadge(o.pet) : '') + '<span><span class="tb-h">' + esc(o.title) + '</span>' + (o.detail ? '<span class="tb-d">' + esc(o.detail) + '</span>' : '') + '</span><span class="tb-tick">' + icon('check', 16) + '</span></button>';
    }).join('') + '</div>';
  }
  function Field(p) { return '<div class="tb-field' + (p.error ? ' bad' : '') + '"><label for="' + p.id + '">' + esc(p.label) + '</label><input id="' + p.id + '" value="' + esc(p.value) + '" placeholder="' + esc(p.placeholder) + '"' + (p.error ? ' aria-invalid="true" aria-describedby="' + p.id + '-e"' : '') + '>' + (p.error ? '<p class="tb-err" id="' + p.id + '-e">' + icon('alert', 20) + '<span>' + esc(p.error) + '</span></p>' : p.hint ? '<p class="tb-d">' + esc(p.hint) + '</p>' : '') + '</div>'; }
  function StepHeader(p) { return '<header class="tb-step"><div class="tb-bar" role="progressbar" aria-valuemin="0" aria-valuemax="' + p.of + '" aria-valuenow="' + p.step + '" aria-label="Step ' + p.step + ' of ' + p.of + '"><i style="width:' + (100 * p.step / p.of) + '%"></i></div><nav><button type="button" data-act="back" aria-label="Back">' + icon('back') + '</button><span class="tb-d">Step ' + p.step + ' of ' + p.of + '</span><button type="button" data-act="close" aria-label="Save draft and close">' + icon('close') + '</button></nav></header>'; }
  function Toast(p) { return '<div class="tb-toast' + (p.enter ? ' in' : '') + '" role="status"><span>' + esc(p.text) + '</span>' + (p.action ? '<button type="button" data-act="undo">' + esc(p.action) + '</button>' : '') + '</div>'; }
  function ReminderPreview(p) { return '<div class="tb-notif"><span class="tb-app">' + icon('book', 24) + '</span><div><p><b>' + esc(p.title) + '</b></p><p>' + esc(p.text) + '</p></div><time>' + esc(p.time) + '</time></div>'; }
  function EmptyState(p) { return '<div class="tb-empty"><div class="tb-ghost">' + icon(p.icon || 'camera', 32) + '</div><h3 class="tb-t">' + esc(p.title) + '</h3><p class="tb-d">' + esc(p.text) + '</p>' + (p.action ? Button(p.action) : '') + '</div>'; }
  function Tabs(on) { return '<div class="tb-tabs" aria-hidden="true">' + [['Due', 'list'], ['Pets', 'book'], ['Vets', 'vet'], ['Settings', 'gear']].map(function (t) { return '<span class="' + (t[0] === on ? 'on' : '') + '">' + icon(t[1], 24) + t[0] + '</span>'; }).join('') + '</div>'; }
  function Phone(inner) { return '<section class="tb-phone"><div class="tb-status" aria-hidden="true"><span>9:41</span><svg width="27" height="20" viewBox="0 0 27 20" fill="none" stroke="currentColor"><rect x="1" y="4" width="22" height="12" rx="4" stroke-width="1.5"/><rect x="3.500" y="6.500" width="17" height="7" rx="2" fill="currentColor" stroke="none"/><path d="M25.500 8.500v3" stroke-width="2" stroke-linecap="round"/></svg></div>' + inner + '</section>'; }

  /* Tiny runner for the interaction previews: one state, one pure step function, one draw function. */
  function run(el, first, step, draw) {
    var state = first;
    function paint() { el.innerHTML = draw(state); }
    el.addEventListener('click', function (e) {
      var b = e.target.closest('[data-act],[data-i]'); if (!b || b.disabled) return;
      var at = b.getAttribute('data-act') || 'pick', next = step(state, at, b.getAttribute('data-i'));
      if (next !== state) { state = next; paint(); var f = el.querySelector('[data-focus]'); if (f) f.focus({ preventScroll: true }); }
    });
    paint();
  }
  window.TikaBook = { icon: icon, StatusTag: StatusTag, PetBadge: PetBadge, Button: Button, DueCard: DueCard, TripCard: TripCard, DoseSticker: DoseSticker, DoseLine: DoseLine, OptionRow: Options, TextField: Field, StepHeader: StepHeader, Toast: Toast, ReminderPreview: ReminderPreview, EmptyState: EmptyState, Tabs: Tabs, Phone: Phone, run: run };
})();
