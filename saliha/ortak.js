async function api(url, method, body) {
  const r = await fetch(url, {
    method: method || 'GET',
    headers: { 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  let data = null;
  try { data = await r.json(); } catch (_) {}
  return { ok: r.ok, status: r.status, data };
}
function esc(s) {
  return String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
function tarih(s) { return s ? new Date(s).toLocaleString('tr-TR') : '-'; }
function bildir(el, metin, tur) { el.className = 'mesaj ' + tur; el.textContent = metin; }
function temizle(el) { el.className = ''; el.textContent = ''; }
function menu(aktif) {
  const s = [['basvurular', 'Başvurular'], ['basvuru-yeni', 'Yeni Başvuru'], ['teslim', 'Teslim Et']];
  document.getElementById('menu').innerHTML = s
    .map((x) => '<a class="' + (x[0] === aktif ? 'aktif' : '') + '" href="' + x[0] + '.html">' + x[1] + '</a>').join('');
}
function doldur(select, liste, idAlan, yaziAlan, bos) {
  select.innerHTML = (bos ? '<option value="">' + bos + '</option>' : '') +
    liste.map((x) => '<option value="' + x[idAlan] + '">' + esc(x[yaziAlan]) + '</option>').join('');
}
