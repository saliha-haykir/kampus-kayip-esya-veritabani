// ORTAK BİLEŞENLER (menü, API çağrısı, mesaj, tablo, form yardımcıları)

// Menü: her kişi kendi sayfasını buraya ekler
const MENU = [
  ['/index.html', 'Ana Sayfa'],
  ['/ilanlar.html', 'Kayıp İlanları'],
  ['/esyalar.html', 'Bulunan Eşyalar'],
  ['/depolar.html', 'Depo / Raf'],
  ['/eslesme.html', 'Eşleşme Öner'],
  ['/kullanicilar.html', 'Kullanıcılar'],    // İlayda
  ['/personel.html', 'Personel'],            // İlayda
  ['/tanimlar.html', 'Kategori / Konum'],    // İlayda
  ['/loglar.html', 'İşlem Logları'],         // İlayda
  ['/saliha/basvurular.html', 'Başvurular'],        // Saliha
  ['/saliha/basvuru-yeni.html', 'Yeni Başvuru'],    // Saliha
  ['/saliha/teslim.html', 'Teslim'],                // Saliha
];

// Linkler / ile basliyor, boylece /saliha/ altindaki sayfalardan da dogru adrese gider
function menuYaz() {
  const sayfa = location.pathname === '/' ? '/index.html' : location.pathname;
  document.getElementById('menu').innerHTML = MENU
    .map(([url, ad]) => `<a href="${url}" class="${url === sayfa ? 'aktif' : ''}">${ad}</a>`)
    .join('');
}

// API çağrısı: JSON olmayan yanıtları da güvenle ele alır; hata olursa Error fırlatır
async function api(url, method = 'GET', govde) {
  const yanit = await fetch('/api/' + url, {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: govde ? JSON.stringify(govde) : undefined
  });
  const metin = await yanit.text();
  let veri = null;
  try {
    veri = metin ? JSON.parse(metin) : null;
  } catch {
    veri = null;
  }
  if (!yanit.ok) {
    throw new Error((veri && veri.hata) || metin || `Sunucu hatası (${yanit.status})`);
  }
  return veri;
}

function mesaj(metin, hata = false) {
  const kutu = document.getElementById('mesaj');
  kutu.textContent = metin;
  kutu.className = hata ? 'hata' : 'ok';
}

// Bir işlemi çalıştırır, hata olursa ekranda gösterir
async function dene(islem) {
  try {
    await islem();
  } catch (e) {
    mesaj(e.message, true);
  }
}

// <select> doldurur
async function listeDoldur(selectId, url, degerAlani, metinAlani, bosSecenek) {
  const secim = document.getElementById(selectId);
  const satirlar = await api(url);
  secim.innerHTML = bosSecenek ? `<option value="">${bosSecenek}</option>` : '';
  for (const s of satirlar) {
    const o = document.createElement('option');
    o.value = s[degerAlani];
    o.textContent = s[metinAlani];
    secim.appendChild(o);
  }
}

// Tablo çizer.
// kolonlar: [['Alan','Başlık'],...]
// butonlar: [['Yazı', fonksiyon(satir), gosterilsinMi(satir)?],...]
function tabloYaz(kapsayiciId, satirlar, kolonlar, butonlar = []) {
  const tablo = document.createElement('table');
  const bas = tablo.insertRow();
  [...kolonlar.map((k) => k[1]), ...(butonlar.length ? ['İşlem'] : [])].forEach((m) => {
    const th = document.createElement('th');
    th.textContent = m;
    bas.appendChild(th);
  });
  for (const satir of satirlar) {
    const tr = tablo.insertRow();
    for (const [alan] of kolonlar) {
      let deger = satir[alan] ?? '';
      if (/^\d{4}-\d{2}-\d{2}T/.test(deger)) deger = deger.slice(0, 10); // tarih
      if (typeof deger === 'boolean') deger = deger ? 'Evet' : 'Hayır';
      tr.insertCell().textContent = deger;
    }
    if (butonlar.length) {
      const hucre = tr.insertCell();
      for (const [yazi, fonksiyon, kosul] of butonlar) {
        if (kosul && !kosul(satir)) continue;
        const b = document.createElement('button');
        b.textContent = yazi;
        b.onclick = () => fonksiyon(satir);
        hucre.appendChild(b);
      }
    }
  }
  const kap = document.getElementById(kapsayiciId);
  kap.innerHTML = '';
  kap.appendChild(tablo);
}

// Form yardımcıları: alanlar = input/select id listesi
function formAl(alanlar) {
  const nesne = {};
  alanlar.forEach((a) => (nesne[a] = document.getElementById(a).value));
  return nesne;
}
function formDoldur(satir, alanlar) {
  alanlar.forEach((a) => {
    let d = satir[a] ?? '';
    if (/^\d{4}-\d{2}-\d{2}T/.test(d)) d = d.slice(0, 10);
    if (typeof d === 'boolean') d = d ? '1' : '0';
    document.getElementById(a).value = d;
  });
}
function formTemizle(alanlar) {
  alanlar.forEach((a) => {
    const e = document.getElementById(a);
    e.value = e.tagName === 'SELECT' ? (e.options[0] ? e.options[0].value : '') : '';
  });
}
