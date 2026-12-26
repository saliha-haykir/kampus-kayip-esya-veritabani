// İLAYDA - Modül API'si: Kullanıcılar, Personel, Kategoriler, Konumlar, İşlem Logu
const express = require('express');
const { sql, getPool } = require('../db');

const router = express.Router();

// HTTP durum kodlu hata nesnesi
class HttpHata extends Error {
  constructor(status, mesaj) {
    super(mesaj);
    this.status = status;
  }
}

// Parametreli sorgu çalıştırır. parametreler: { Ad: [sql.Int, değer], ... }
async function sorgu(komut, parametreler = {}) {
  const istek = (await getPool()).request();
  for (const [ad, [tip, deger]] of Object.entries(parametreler)) {
    istek.input(ad, tip, deger);
  }
  const sonuc = await istek.query(komut);
  return sonuc.recordset || [];
}

// SQL hatalarını kullanıcının anlayacağı mesaja çevirir
function hataCevir(err) {
  if (err.status) return [err.status, err.message];
  if (err.number === 50044) return [404, err.message];                        // kayıt bulunamadı
  if (err.number === 2627 || err.number === 2601) {                           // UNIQUE
    return [409, 'Bu bilgiyle kayıtlı başka bir kayıt var (TC, e-posta, okul no veya ad tekrar edemez).'];
  }
  if (err.number === 547) {                                                   // FK veya CHECK
    if (/DELETE/i.test(err.message)) return [400, 'Bu kayda bağlı başka kayıtlar olduğu için silinemez.'];
    if (/CHECK/i.test(err.message)) return [400, 'Girilen değer kurallara uymuyor (CHECK kısıtı).'];
    return [400, 'Seçilen ilişkili kayıt bulunamadı.'];
  }
  if (err.number >= 50000) return [400, err.message];                        // THROW ile atılan iş kuralı
  return [500, 'Sunucu hatası: ' + err.message];
}

// Hata olursa uygun durum kodu ve { hata: mesaj } döndürür
function yol(fn) {
  return async (req, res) => {
    try {
      res.json(await fn(req));
    } catch (err) {
      const [durum, mesaj] = hataCevir(err);
      res.status(durum).json({ hata: mesaj });
    }
  };
}

// Boş ya da sadece boşluktan oluşan değeri NULL yapar, metnin başındaki/sonundaki boşlukları siler
const bos = (d) => {
  if (d === undefined || d === null) return null;
  if (typeof d === 'string') return d.trim() === '' ? null : d.trim();
  return d;
};

// Formdan gelen AktifMi -> BIT. Gönderilmezse null döner (eski değer korunur).
function bitCevir(d) {
  const deger = bos(d);
  if (deger === null) return null;
  if ([true, 1, '1', 'true'].includes(deger)) return true;
  if ([false, 0, '0', 'false'].includes(deger)) return false;
  throw new HttpHata(400, 'AktifMi değeri 1/0 ya da true/false olmalıdır.');
}

// Zorunlu alanlar boşsa 400
function zorunlu(govde, alanlar) {
  const eksik = alanlar.filter((a) => bos(govde[a]) === null);
  if (eksik.length) throw new HttpHata(400, 'Eksik alan: ' + eksik.join(', '));
}

// URL'deki ID'nin pozitif tam sayı olmasını doğrular
function pozitifId(deger) {
  const sayi = Number(deger);
  if (!Number.isInteger(sayi) || sayi <= 0) throw new HttpHata(400, 'Geçersiz kayıt numarası.');
  return sayi;
}

/* ---------- Sağlık kontrolü ---------- */
router.get('/saglik', yol(async () => {
  const [satir] = await sorgu('SELECT DB_NAME() AS Veritabani');
  return { api: 'ok', db: 'ok', ...satir };
}));

/* ---------- Kullanıcılar ---------- */
router.get('/kullanicilar', yol((req) => {
  const ara = (req.query.q || '').trim();
  return sorgu(
    `SELECT * FROM vw_KullaniciOzet
     WHERE @Ara = N'' OR AdSoyad LIKE N'%' + @Ara + N'%' OR OkulNo LIKE @Ara + N'%' OR Eposta LIKE N'%' + @Ara + N'%'
     ORDER BY Ad, Soyad`,
    { Ara: [sql.NVarChar(100), ara] }
  );
}));

function kullaniciParametre(b) {
  zorunlu(b, ['TcNo', 'Ad', 'Soyad', 'Eposta', 'Rol']);
  return {
    TcNo: [sql.Char(11), bos(b.TcNo)],
    OkulNo: [sql.VarChar(15), bos(b.OkulNo)],
    Ad: [sql.NVarChar(50), bos(b.Ad)],
    Soyad: [sql.NVarChar(50), bos(b.Soyad)],
    Eposta: [sql.NVarChar(100), bos(b.Eposta)],
    Rol: [sql.NVarChar(20), bos(b.Rol)]
  };
}

router.post('/kullanicilar', yol((req) => sorgu(
  `INSERT INTO Kullanici (TcNo, OkulNo, Ad, Soyad, Eposta, Rol)
   VALUES (@TcNo, @OkulNo, @Ad, @Soyad, @Eposta, @Rol);
   SELECT CAST(SCOPE_IDENTITY() AS INT) AS KullaniciID;`,
  kullaniciParametre(req.body)
)));

router.put('/kullanicilar/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Kullanici WHERE KullaniciID = @ID)
       THROW 50044, N'Kullanıcı bulunamadı.', 1;
   UPDATE Kullanici
   SET TcNo = @TcNo, OkulNo = @OkulNo, Ad = @Ad, Soyad = @Soyad, Eposta = @Eposta, Rol = @Rol
   WHERE KullaniciID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)], ...kullaniciParametre(req.body) }
)));

router.delete('/kullanicilar/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Kullanici WHERE KullaniciID = @ID)
       THROW 50044, N'Kullanıcı bulunamadı.', 1;
   DELETE FROM Kullanici WHERE KullaniciID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)] }
)));

/* ---------- Personel ---------- */
router.get('/personel', yol(() => sorgu('SELECT * FROM vw_PersonelIsYuku ORDER BY AktifMi DESC, Ad, Soyad')));

// Şu an mesaide olan aktif personel
router.get('/personel/mesaide', yol(() => sorgu(
  `SELECT * FROM vw_PersonelIsYuku
   WHERE AktifMi = 1 AND CONVERT(CHAR(5), SYSDATETIME(), 108) BETWEEN MesaiBaslangic AND MesaiBitis`
)));

function personelParametre(b) {
  zorunlu(b, ['TcNo', 'Ad', 'Soyad', 'MesaiBaslangic', 'MesaiBitis']);
  return {
    TcNo: [sql.Char(11), bos(b.TcNo)],
    Ad: [sql.NVarChar(50), bos(b.Ad)],
    Soyad: [sql.NVarChar(50), bos(b.Soyad)],
    MesaiBaslangic: [sql.VarChar(8), bos(b.MesaiBaslangic)],   // "08:00" -> TIME'a SQL çevirir
    MesaiBitis: [sql.VarChar(8), bos(b.MesaiBitis)]
  };
}

router.post('/personel', yol((req) => {
  const aktif = bitCevir(req.body.AktifMi);   // formda "Pasif" seçildiyse 0 kaydedilir
  return sorgu(
    `INSERT INTO Personel (TcNo, Ad, Soyad, MesaiBaslangic, MesaiBitis, AktifMi)
     VALUES (@TcNo, @Ad, @Soyad, @MesaiBaslangic, @MesaiBitis, @AktifMi);
     SELECT CAST(SCOPE_IDENTITY() AS INT) AS PersonelID;`,
    { AktifMi: [sql.Bit, aktif === null ? true : aktif], ...personelParametre(req.body) }   // gönderilmezse aktif
  );
}));

router.put('/personel/:id', yol((req) => {
  const b = req.body;
  // AktifMi gönderilmezse eski değeri kalsın ('true' / '1' / 1 / true -> aktif)
  const aktif = bitCevir(b.AktifMi);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @ID)
         THROW 50044, N'Personel bulunamadı.', 1;
     UPDATE Personel
     SET TcNo = @TcNo, Ad = @Ad, Soyad = @Soyad, MesaiBaslangic = @MesaiBaslangic,
         MesaiBitis = @MesaiBitis, AktifMi = COALESCE(@AktifMi, AktifMi)
     WHERE PersonelID = @ID;`,
    { ID: [sql.Int, pozitifId(req.params.id)], AktifMi: [sql.Bit, aktif], ...personelParametre(b) }
  );
}));

// Personel silinmez, pasife alınır (geçmiş kayıtlarda adı kalmalı)
router.delete('/personel/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @ID)
       THROW 50044, N'Personel bulunamadı.', 1;
   UPDATE Personel SET AktifMi = 0 WHERE PersonelID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)] }
)));

/* ---------- Kategoriler ---------- */
router.get('/kategoriler', yol(() => sorgu('SELECT * FROM vw_KategoriHiyerarsi ORDER BY TamYol')));

function kategoriParametre(b) {
  zorunlu(b, ['KategoriAdi']);
  return {
    KategoriAdi: [sql.NVarChar(50), bos(b.KategoriAdi)],
    UstKategoriID: [sql.Int, bos(b.UstKategoriID)]
  };
}

router.post('/kategoriler', yol((req) => sorgu(
  `INSERT INTO Kategori (KategoriAdi, UstKategoriID) VALUES (@KategoriAdi, @UstKategoriID);
   SELECT CAST(SCOPE_IDENTITY() AS INT) AS KategoriID;`,
  kategoriParametre(req.body)
)));

router.put('/kategoriler/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Kategori WHERE KategoriID = @ID)
       THROW 50044, N'Kategori bulunamadı.', 1;
   UPDATE Kategori SET KategoriAdi = @KategoriAdi, UstKategoriID = @UstKategoriID WHERE KategoriID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)], ...kategoriParametre(req.body) }
)));

router.delete('/kategoriler/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Kategori WHERE KategoriID = @ID)
       THROW 50044, N'Kategori bulunamadı.', 1;
   DELETE FROM Kategori WHERE KategoriID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)] }
)));

/* ---------- Konumlar ---------- */
router.get('/konumlar', yol(() => sorgu('SELECT * FROM vw_KonumIstatistik ORDER BY BinaAdi, YerAdi')));

function konumParametre(b) {
  zorunlu(b, ['BinaAdi', 'YerAdi']);
  return {
    BinaAdi: [sql.NVarChar(100), bos(b.BinaAdi)],
    YerAdi: [sql.NVarChar(100), bos(b.YerAdi)]
  };
}

router.post('/konumlar', yol((req) => sorgu(
  `INSERT INTO Konum (BinaAdi, YerAdi) VALUES (@BinaAdi, @YerAdi);
   SELECT CAST(SCOPE_IDENTITY() AS INT) AS KonumID;`,
  konumParametre(req.body)
)));

router.put('/konumlar/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Konum WHERE KonumID = @ID)
       THROW 50044, N'Konum bulunamadı.', 1;
   UPDATE Konum SET BinaAdi = @BinaAdi, YerAdi = @YerAdi WHERE KonumID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)], ...konumParametre(req.body) }
)));

router.delete('/konumlar/:id', yol((req) => sorgu(
  `IF NOT EXISTS (SELECT 1 FROM Konum WHERE KonumID = @ID)
       THROW 50044, N'Konum bulunamadı.', 1;
   DELETE FROM Konum WHERE KonumID = @ID;`,
  { ID: [sql.Int, pozitifId(req.params.id)] }
)));

/* ---------- İşlem logu (sadece okuma, logu trigger'lar yazar) ---------- */
router.get('/loglar', yol((req) => {
  const kayitId = req.query.kayitId ? pozitifId(req.query.kayitId) : null;
  return sorgu(
    `SELECT TOP (200) * FROM vw_IslemLogDetay
     WHERE @KayitID IS NULL OR KayitID = @KayitID
     ORDER BY IslemLogID DESC`,
    { KayitID: [sql.Int, kayitId] }
  );
}));

module.exports = router;
