// ESRA - Modül API'si: Kayıp İlanları, Bulunan Eşyalar, Depo/Raf, Eşleşme Önerisi
const express = require('express');
const { sql, getPool } = require('../db');

const router = express.Router();

// HTTP durum kodlu hata nesnesi (404 / 400 ayrımı için)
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

// Hata olursa uygun durum kodu ve { hata: mesaj } döndürür
// 50044 (kayıt bulunamadı) ve 50021 (ilan bulunamadı) -> 404
function yol(fn) {
  return async (req, res) => {
    try {
      res.json(await fn(req));
    } catch (err) {
      const durum = err.status || (err.number === 50044 || err.number === 50021 ? 404 : 400);
      res.status(durum).json({ hata: err.message });
    }
  };
}

const bos = (d) => (d === '' || d === undefined ? null : d); // boş değeri NULL yap

// Formdan gelen 1/0 -> BIT. Gönderilmemişse (undefined/null/'') varsayılan değeri korur.
const bit = (d, varsayilan = true) => {
  if (d === undefined || d === null || d === '') return varsayilan;
  return d === true || d === 1 || d === '1' || d === 'true';
};

// YYYY-AA-GG tarih kontrolü (sunucu dil ayarından etkilenmemesi için)
function tarihKontrol(deger, alanAdi) {
  const metin = String(deger ?? '');
  if (!/^\d{4}-\d{2}-\d{2}$/.test(metin)) {
    throw new HttpHata(400, `${alanAdi} YYYY-AA-GG formatında olmalıdır.`);
  }
  return metin;
}

// URL'deki ID'nin pozitif tam sayı olmasını doğrular
function pozitifId(deger) {
  const sayi = Number(deger);
  if (!Number.isInteger(sayi) || sayi <= 0) {
    throw new HttpHata(400, 'Geçersiz kayıt numarası.');
  }
  return sayi;
}

/* ---------- Açılır liste verileri ---------- */
router.get('/lookup/kategoriler', yol(() => sorgu('SELECT KategoriID, KategoriAdi FROM Kategori ORDER BY KategoriAdi')));
router.get('/lookup/konumlar', yol(() => sorgu("SELECT KonumID, BinaAdi + ' - ' + YerAdi AS KonumAdi FROM Konum ORDER BY BinaAdi, YerAdi")));
router.get('/lookup/kullanicilar', yol(() => sorgu("SELECT KullaniciID, Ad + ' ' + Soyad AS AdSoyad FROM Kullanici ORDER BY Ad")));

// Varsayılan olarak sadece aktif personeli getirir. Düzenleme formlarında ?tumu=1 ile pasifler de işaretli gelir.
router.get('/lookup/personel', yol((req) => {
  const filtre = req.query.tumu === '1' ? '' : 'WHERE AktifMi = 1';
  return sorgu(
    `SELECT PersonelID,
            Ad + ' ' + Soyad + CASE WHEN AktifMi = 0 THEN ' (Pasif)' ELSE '' END AS AdSoyad,
            AktifMi
     FROM Personel ${filtre}
     ORDER BY AktifMi DESC, Ad`
  );
}));

/* ---------- Kayıp İlanları ---------- */
router.get('/ilanlar', yol(() => sorgu('SELECT * FROM vw_KayipIlaniDetay ORDER BY KayipIlaniID DESC')));

router.post('/ilanlar', yol((req) => {
  const b = req.body;
  const tarih = tarihKontrol(b.KayipTarihi, 'Kayıp tarihi');
  return sorgu(
    `DECLARE @Tarih DATE = TRY_CONVERT(DATE, @KayipTarihi, 23);
     IF @Tarih IS NULL OR @Tarih > CAST(GETDATE() AS DATE)
         THROW 50035, N'Kayıp tarihi geçersiz veya gelecekte olamaz.', 1;

     INSERT INTO KayipIlani (KullaniciID, KategoriID, KayipKonumID, Baslik, Aciklama, GizliDetay, KayipTarihi)
     VALUES (@KullaniciID, @KategoriID, @KayipKonumID, @Baslik, @Aciklama, @GizliDetay, @Tarih);
     SELECT CAST(SCOPE_IDENTITY() AS INT) AS KayipIlaniID;`,
    {
      KullaniciID: [sql.Int, b.KullaniciID],
      KategoriID: [sql.Int, b.KategoriID],
      KayipKonumID: [sql.Int, b.KayipKonumID],
      Baslik: [sql.NVarChar(150), bos(b.Baslik)],
      Aciklama: [sql.NVarChar(500), bos(b.Aciklama)],
      GizliDetay: [sql.NVarChar(300), bos(b.GizliDetay)],
      KayipTarihi: [sql.VarChar(10), tarih]
    }
  );
}));

router.put('/ilanlar/:id', yol((req) => {
  const b = req.body;
  const id = pozitifId(req.params.id);
  const tarih = tarihKontrol(b.KayipTarihi, 'Kayıp tarihi');
  return sorgu(
    `DECLARE @MevcutDurum NVARCHAR(20);
     SELECT @MevcutDurum = Durum FROM KayipIlani WHERE KayipIlaniID = @KayipIlaniID;
     IF @MevcutDurum IS NULL
         THROW 50044, N'Kayıp ilanı bulunamadı.', 1;
     IF @MevcutDurum = N'Kapandi'
         THROW 50036, N'Kapanmış ilan düzenlenemez.', 1;

     DECLARE @Tarih DATE = TRY_CONVERT(DATE, @KayipTarihi, 23);
     IF @Tarih IS NULL OR @Tarih > CAST(GETDATE() AS DATE)
         THROW 50035, N'Kayıp tarihi geçersiz veya gelecekte olamaz.', 1;

     UPDATE KayipIlani
     SET KategoriID = @KategoriID, KayipKonumID = @KayipKonumID, Baslik = @Baslik,
         Aciklama = @Aciklama, GizliDetay = @GizliDetay, KayipTarihi = @Tarih
     WHERE KayipIlaniID = @KayipIlaniID;`,
    {
      KayipIlaniID: [sql.Int, id],
      KategoriID: [sql.Int, b.KategoriID],
      KayipKonumID: [sql.Int, b.KayipKonumID],
      Baslik: [sql.NVarChar(150), bos(b.Baslik)],
      Aciklama: [sql.NVarChar(500), bos(b.Aciklama)],
      GizliDetay: [sql.NVarChar(300), bos(b.GizliDetay)],
      KayipTarihi: [sql.VarChar(10), tarih]
    }
  );
}));

router.delete('/ilanlar/:id', yol((req) => {
  const id = pozitifId(req.params.id);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM KayipIlani WHERE KayipIlaniID = @ID)
         THROW 50044, N'Kayıp ilanı bulunamadı.', 1;
     DELETE FROM KayipIlani WHERE KayipIlaniID = @ID;`,
    { ID: [sql.Int, id] }
  );
}));

/* ---------- Bulunan Eşyalar ---------- */
router.get('/esyalar', yol(() => sorgu('SELECT * FROM vw_BulunanEsyaDetay ORDER BY BulunanEsyaID DESC')));

router.post('/esyalar', yol((req) => {
  const b = req.body;
  const tarih = tarihKontrol(b.BulunmaTarihi, 'Bulunma tarihi');
  return sorgu(
    `EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID, @KategoriID, @BulunduguKonumID, @RafID,
                             @BulanKullaniciID, @Baslik, @Aciklama, @GizliDetay, @BulunmaTarihi`,
    {
      TeslimAlanPersonelID: [sql.Int, b.TeslimAlanPersonelID],
      KategoriID: [sql.Int, b.KategoriID],
      BulunduguKonumID: [sql.Int, b.BulunduguKonumID],
      RafID: [sql.Int, bos(b.RafID)],
      BulanKullaniciID: [sql.Int, bos(b.BulanKullaniciID)],
      Baslik: [sql.NVarChar(150), bos(b.Baslik)],
      Aciklama: [sql.NVarChar(500), bos(b.Aciklama)],
      GizliDetay: [sql.NVarChar(300), bos(b.GizliDetay)],
      BulunmaTarihi: [sql.VarChar(10), tarih]
    }
  );
}));

router.put('/esyalar/:id', yol((req) => {
  const b = req.body;
  const id = pozitifId(req.params.id);
  const tarih = tarihKontrol(b.BulunmaTarihi, 'Bulunma tarihi');
  return sorgu(
    `DECLARE @MevcutDurum NVARCHAR(20), @MevcutRafID INT;
     SELECT @MevcutDurum = Durum, @MevcutRafID = RafID
     FROM BulunanEsya WHERE BulunanEsyaID = @BulunanEsyaID;

     IF @MevcutDurum IS NULL
         THROW 50044, N'Bulunan eşya kaydı bulunamadı.', 1;
     IF @MevcutDurum = N'TeslimEdildi'
         THROW 50034, N'Teslim edilmiş eşya düzenlenemez.', 1;

     DECLARE @Tarih DATE = TRY_CONVERT(DATE, @BulunmaTarihi, 23);
     IF @Tarih IS NULL OR @Tarih > CAST(GETDATE() AS DATE)
         THROW 50032, N'Bulunma tarihi geçersiz veya gelecekte olamaz.', 1;

     IF @RafID IS NOT NULL AND @RafID <> ISNULL(@MevcutRafID, -1) AND NOT EXISTS (
         SELECT 1
         FROM Raf r
         JOIN Depo d ON d.DepoID = r.DepoID
         WHERE r.RafID = @RafID AND r.AktifMi = 1 AND d.AktifMi = 1
     )
         THROW 50031, N'Seçilen raf veya bağlı olduğu depo bulunamadı/aktif değil.', 1;

     UPDATE BulunanEsya
     SET KategoriID = @KategoriID, BulunduguKonumID = @BulunduguKonumID, RafID = @RafID,
         BulanKullaniciID = @BulanKullaniciID, Baslik = @Baslik, Aciklama = @Aciklama,
         GizliDetay = @GizliDetay, BulunmaTarihi = @Tarih
     WHERE BulunanEsyaID = @BulunanEsyaID;`,
    {
      BulunanEsyaID: [sql.Int, id],
      KategoriID: [sql.Int, b.KategoriID],
      BulunduguKonumID: [sql.Int, b.BulunduguKonumID],
      RafID: [sql.Int, bos(b.RafID)],
      BulanKullaniciID: [sql.Int, bos(b.BulanKullaniciID)],
      Baslik: [sql.NVarChar(150), bos(b.Baslik)],
      Aciklama: [sql.NVarChar(500), bos(b.Aciklama)],
      GizliDetay: [sql.NVarChar(300), bos(b.GizliDetay)],
      BulunmaTarihi: [sql.VarChar(10), tarih]
    }
  );
}));

router.delete('/esyalar/:id', yol((req) => {
  const id = pozitifId(req.params.id);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM BulunanEsya WHERE BulunanEsyaID = @ID)
         THROW 50044, N'Bulunan eşya kaydı bulunamadı.', 1;
     DELETE FROM BulunanEsya WHERE BulunanEsyaID = @ID;`,
    { ID: [sql.Int, id] }
  );
}));

/* ---------- Depolar ---------- */
router.get('/depolar', yol(() => sorgu('SELECT * FROM vw_DepoDoluluk ORDER BY DepoID')));

router.post('/depolar', yol((req) => {
  const b = req.body;
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @SorumluPersonelID AND AktifMi = 1)
         THROW 50033, N'Sorumlu personel bulunamadı veya aktif değil.', 1;

     INSERT INTO Depo (DepoAdi, KonumAciklama, AktifMi, SorumluPersonelID)
     VALUES (@DepoAdi, @KonumAciklama, @AktifMi, @SorumluPersonelID);
     SELECT CAST(SCOPE_IDENTITY() AS INT) AS DepoID;`,
    {
      DepoAdi: [sql.NVarChar(100), bos(b.DepoAdi)],
      KonumAciklama: [sql.NVarChar(200), bos(b.KonumAciklama)],
      AktifMi: [sql.Bit, bit(b.AktifMi, true)],
      SorumluPersonelID: [sql.Int, b.SorumluPersonelID]
    }
  );
}));

router.put('/depolar/:id', yol((req) => {
  const b = req.body;
  const id = pozitifId(req.params.id);
  return sorgu(
    `DECLARE @MevcutPersonelID INT;
     SELECT @MevcutPersonelID = SorumluPersonelID FROM Depo WHERE DepoID = @DepoID;
     IF @MevcutPersonelID IS NULL
         THROW 50044, N'Depo kaydı bulunamadı.', 1;
     IF @SorumluPersonelID <> @MevcutPersonelID
        AND NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @SorumluPersonelID AND AktifMi = 1)
         THROW 50033, N'Seçilen sorumlu personel bulunamadı veya aktif değil.', 1;

     UPDATE Depo
     SET DepoAdi = @DepoAdi, KonumAciklama = @KonumAciklama,
         AktifMi = COALESCE(@AktifMi, AktifMi), SorumluPersonelID = @SorumluPersonelID
     WHERE DepoID = @DepoID;`,
    {
      DepoID: [sql.Int, id],
      DepoAdi: [sql.NVarChar(100), bos(b.DepoAdi)],
      KonumAciklama: [sql.NVarChar(200), bos(b.KonumAciklama)],
      AktifMi: [sql.Bit, bit(b.AktifMi, null)],
      SorumluPersonelID: [sql.Int, b.SorumluPersonelID]
    }
  );
}));

router.delete('/depolar/:id', yol((req) => {
  const id = pozitifId(req.params.id);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM Depo WHERE DepoID = @ID)
         THROW 50044, N'Depo kaydı bulunamadı.', 1;
     DELETE FROM Depo WHERE DepoID = @ID;`,
    { ID: [sql.Int, id] }
  );
}));

/* ---------- Raflar ---------- */
router.get('/raflar', yol(() =>
  sorgu(`SELECT r.RafID, r.DepoID, d.DepoAdi, d.AktifMi AS DepoAktifMi, r.DolapNo, r.RafNo, r.AktifMi,
                d.DepoAdi + ' / Dolap ' + r.DolapNo + ' - Raf ' + r.RafNo
                  + CASE WHEN r.AktifMi = 0 OR d.AktifMi = 0 THEN ' (Pasif)' ELSE '' END AS RafEtiketi
         FROM Raf r JOIN Depo d ON d.DepoID = r.DepoID
         ORDER BY d.DepoAdi, r.DolapNo, r.RafNo`)
));

router.post('/raflar', yol((req) => {
  const b = req.body;
  return sorgu(
    `INSERT INTO Raf (DepoID, DolapNo, RafNo, AktifMi)
     VALUES (@DepoID, @DolapNo, @RafNo, @AktifMi);
     SELECT CAST(SCOPE_IDENTITY() AS INT) AS RafID;`,
    {
      DepoID: [sql.Int, b.DepoID],
      DolapNo: [sql.NVarChar(10), bos(b.DolapNo)],
      RafNo: [sql.NVarChar(10), bos(b.RafNo)],
      AktifMi: [sql.Bit, bit(b.AktifMi, true)]
    }
  );
}));

router.put('/raflar/:id', yol((req) => {
  const b = req.body;
  const id = pozitifId(req.params.id);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM Raf WHERE RafID = @RafID)
         THROW 50044, N'Raf kaydı bulunamadı.', 1;
     UPDATE Raf
     SET DepoID = @DepoID, DolapNo = @DolapNo, RafNo = @RafNo,
         AktifMi = COALESCE(@AktifMi, AktifMi)
     WHERE RafID = @RafID;`,
    {
      RafID: [sql.Int, id],
      DepoID: [sql.Int, b.DepoID],
      DolapNo: [sql.NVarChar(10), bos(b.DolapNo)],
      RafNo: [sql.NVarChar(10), bos(b.RafNo)],
      AktifMi: [sql.Bit, bit(b.AktifMi, null)]
    }
  );
}));

router.delete('/raflar/:id', yol((req) => {
  const id = pozitifId(req.params.id);
  return sorgu(
    `IF NOT EXISTS (SELECT 1 FROM Raf WHERE RafID = @ID)
         THROW 50044, N'Raf kaydı bulunamadı.', 1;
     DELETE FROM Raf WHERE RafID = @ID;`,
    { ID: [sql.Int, id] }
  );
}));

/* ---------- Eşleşme önerisi (sp_EslesmeOner) ---------- */
router.get('/eslesme/:ilanId', yol((req) => {
  const ilanId = pozitifId(req.params.ilanId);
  const gunHam = req.query.gun;
  const gun = gunHam === undefined || gunHam === '' ? 14 : Number(gunHam);
  if (!Number.isInteger(gun)) {
    throw new HttpHata(400, 'Gün aralığı tam sayı olmalıdır.');
  }
  return sorgu('EXEC sp_EslesmeOner @KayipIlaniID, @GunAraligi', {
    KayipIlaniID: [sql.Int, ilanId],
    GunAraligi: [sql.Int, gun]
  });
}));

module.exports = router;
