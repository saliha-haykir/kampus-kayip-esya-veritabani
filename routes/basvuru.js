// Basvuru modulu (Saliha)  ->  /api/basvurular
const express = require('express');
const { sql, getPool } = require('../db');
const router = express.Router();

const DURUMLAR = ['Beklemede', 'Onaylandi', 'Reddedildi', 'TeslimEdildi'];
const tamSayi = (v) => (Number.isInteger(Number(v)) && Number(v) > 0 ? Number(v) : null);

function hata(res, err) {
  const no = err.number || (err.originalError && err.originalError.info && err.originalError.info.number);
  if (no === 2627 || no === 2601) return res.status(409).json({ hata: 'Bu kullanici bu esya icin zaten basvuru yapmis.' });
  if (no === 547) return res.status(400).json({ hata: 'Gecersiz ID ya da kisit ihlali (kullanici, esya, ilan veya personel bulunamadi).' });
  console.error(err);
  return res.status(500).json({ hata: 'Sunucu hatasi.' });
}

const SECIM = `
  SELECT b.BasvuruID, b.KullaniciID, k.Ad + N' ' + k.Soyad AS BasvuranKisi,
         b.BulunanEsyaID, e.Baslik AS Esya, b.KayipIlaniID, b.Aciklama, b.Durum,
         b.OlusturmaTarihi, b.IncelemeyenPersonelID,
         p.Ad + N' ' + p.Soyad AS IncelemeyenPersonel, b.IncelemeTarihi,
         t.TeslimID, t.TeslimTarihi, t.Notlar
  FROM Basvuru b
  JOIN Kullanici   k ON k.KullaniciID   = b.KullaniciID
  JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
  LEFT JOIN Personel p ON p.PersonelID  = b.IncelemeyenPersonelID
  LEFT JOIN Teslim   t ON t.BasvuruID   = b.BasvuruID`;

async function varMi(pool, id) {
  const r = await pool.request().input('id', sql.Int, id).query('SELECT 1 AS x FROM Basvuru WHERE BasvuruID = @id');
  return r.recordset.length > 0;
}

// Form listeleri (kullanici, esya, personel, acik kayip ilanlari)  -- /:id'den ONCE tanimli olmali
router.get('/secenekler', async (req, res) => {
  try {
    const pool = await getPool();
    const [k, e, p, i] = await Promise.all([
      pool.request().query("SELECT KullaniciID, Ad + N' ' + Soyad AS AdSoyad FROM Kullanici ORDER BY Ad"),
      pool.request().query("SELECT BulunanEsyaID, Baslik FROM BulunanEsya WHERE Durum <> N'TeslimEdildi' ORDER BY Baslik"),
      pool.request().query("SELECT PersonelID, Ad + N' ' + Soyad AS AdSoyad FROM Personel WHERE AktifMi = 1 ORDER BY Ad"),
      pool.request().query("SELECT KayipIlaniID, Baslik FROM KayipIlani WHERE Durum = N'Acik' ORDER BY Baslik"),
    ]);
    res.json({
      kullanicilar: k.recordset,
      esyalar: e.recordset,
      personeller: p.recordset,
      ilanlar: i.recordset,
    });
  } catch (err) { hata(res, err); }
});

// Liste (istege bagli ?durum=Beklemede)
router.get('/', async (req, res) => {
  const durum = req.query.durum || null;
  if (durum && !DURUMLAR.includes(durum)) return res.status(400).json({ hata: 'Gecersiz durum.' });
  try {
    const pool = await getPool();
    const r = await pool.request().input('durum', sql.NVarChar(20), durum)
      .query(SECIM + ' WHERE (@durum IS NULL OR b.Durum = @durum) ORDER BY b.OlusturmaTarihi DESC');
    res.json(r.recordset);
  } catch (err) { hata(res, err); }
});

// Tek basvuru
router.get('/:id', async (req, res) => {
  const id = tamSayi(req.params.id);
  if (!id) return res.status(400).json({ hata: 'Gecersiz id.' });
  try {
    const pool = await getPool();
    const r = await pool.request().input('id', sql.Int, id).query(SECIM + ' WHERE b.BasvuruID = @id');
    if (!r.recordset.length) return res.status(404).json({ hata: 'Basvuru bulunamadi.' });
    res.json(r.recordset[0]);
  } catch (err) { hata(res, err); }
});

// Yeni basvuru
router.post('/', async (req, res) => {
  const kullaniciId = tamSayi(req.body.kullaniciId);
  const esyaId = tamSayi(req.body.bulunanEsyaId);
  const ilanVar = req.body.kayipIlaniId !== undefined && req.body.kayipIlaniId !== null && req.body.kayipIlaniId !== '';
  const ilanId = ilanVar ? tamSayi(req.body.kayipIlaniId) : null;
  const aciklama = String(req.body.aciklama || '').trim().slice(0, 500) || null;
  if (!kullaniciId || !esyaId || (ilanVar && !ilanId))
    return res.status(400).json({ hata: 'kullaniciId ve bulunanEsyaId zorunlu (pozitif tam sayi).' });
  try {
    const pool = await getPool();
    const esya = await pool.request().input('id', sql.Int, esyaId)
      .query('SELECT Durum FROM BulunanEsya WHERE BulunanEsyaID = @id');
    if (!esya.recordset.length) return res.status(404).json({ hata: 'Esya bulunamadi.' });
    if (esya.recordset[0].Durum === 'TeslimEdildi')
      return res.status(409).json({ hata: 'Bu esya zaten teslim edilmis.' });
    const r = await pool.request()
      .input('k', sql.Int, kullaniciId).input('e', sql.Int, esyaId)
      .input('i', sql.Int, ilanId).input('a', sql.NVarChar(500), aciklama)
      .query(`INSERT INTO Basvuru (KullaniciID, BulunanEsyaID, KayipIlaniID, Aciklama)
              OUTPUT INSERTED.BasvuruID VALUES (@k, @e, @i, @a)`);
    res.status(201).json({ basvuruId: r.recordset[0].BasvuruID });
  } catch (err) { hata(res, err); }
});

// Onayla / Reddet  (teslim icin /api/teslim kullanilir)
router.put('/:id/durum', async (req, res) => {
  const id = tamSayi(req.params.id);
  const durum = req.body.durum;
  const personelId = tamSayi(req.body.personelId);
  if (!id || !['Onaylandi', 'Reddedildi'].includes(durum) || !personelId)
    return res.status(400).json({ hata: 'durum (Onaylandi veya Reddedildi) ve personelId gerekli.' });
  try {
    const pool = await getPool();
    const personel = await pool.request().input('p', sql.Int, personelId)
      .query('SELECT AktifMi FROM Personel WHERE PersonelID = @p');
    if (!personel.recordset.length || !personel.recordset[0].AktifMi)
      return res.status(400).json({ hata: 'Gecersiz veya pasif personel.' });

    const r = await pool.request().input('id', sql.Int, id).input('d', sql.NVarChar(20), durum).input('p', sql.Int, personelId)
      .query(`UPDATE Basvuru SET Durum = @d, IncelemeyenPersonelID = @p, IncelemeTarihi = SYSDATETIME()
              WHERE BasvuruID = @id AND Durum = N'Beklemede'`);
    if (r.rowsAffected[0] === 0) {
      return (await varMi(pool, id))
        ? res.status(409).json({ hata: 'Sadece Beklemede olan basvuru incelenebilir.' })
        : res.status(404).json({ hata: 'Basvuru bulunamadi.' });
    }
    res.json({ mesaj: 'Durum guncellendi.' });
  } catch (err) { hata(res, err); }
});

// Sil (sadece Beklemede)
router.delete('/:id', async (req, res) => {
  const id = tamSayi(req.params.id);
  if (!id) return res.status(400).json({ hata: 'Gecersiz id.' });
  try {
    const pool = await getPool();
    const r = await pool.request().input('id', sql.Int, id)
      .query("DELETE FROM Basvuru WHERE BasvuruID = @id AND Durum = N'Beklemede'");
    if (r.rowsAffected[0] === 0) {
      return (await varMi(pool, id))
        ? res.status(409).json({ hata: 'Sadece Beklemede olan basvuru silinebilir.' })
        : res.status(404).json({ hata: 'Basvuru bulunamadi.' });
    }
    res.json({ mesaj: 'Silindi.' });
  } catch (err) { hata(res, err); }
});

module.exports = router;

