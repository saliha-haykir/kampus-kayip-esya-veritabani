// Teslim modulu (Saliha)  ->  /api/teslim
const express = require('express');
const { sql, getPool } = require('../db');
const router = express.Router();

const tamSayi = (v) => (Number.isInteger(Number(v)) && Number(v) > 0 ? Number(v) : null);

// Demo modu durumu (saliha/teslim.html'de kutucugu gostermek/gizlemek icin)
router.get('/demo', (req, res) => {
  res.json({ demoModu: process.env.DEMO_MODU === '1' });
});

// Teslim listesi (vw_TeslimRaporu)
router.get('/', async (req, res) => {
  try {
    const pool = await getPool();
    const r = await pool.request().query('SELECT * FROM vw_TeslimRaporu ORDER BY TeslimTarihi DESC');
    res.json(r.recordset);
  } catch (err) {
    console.error(err);
    res.status(500).json({ hata: 'Sunucu hatasi.' });
  }
});

// Teslim et -> sp_TeslimEt (tek transaction; hata olursa ROLLBACK)
router.post('/', async (req, res) => {
  const basvuruId = tamSayi(req.body.basvuruId);
  const personelId = tamSayi(req.body.personelId);
  const notlar = String(req.body.notlar || '').trim().slice(0, 300) || null;
  const demoAcik = process.env.DEMO_MODU === '1';

  // Demo modu kapaliyken rollback test istegi gelirse gercek teslim (COMMIT) yapma
  if (req.body.hataTesti === true && !demoAcik) {
    return res.status(403).json({
      hata: 'Demo modu kapali. Rollback testi su an devre disi (gercek teslim yapilmadi).',
      geriAlindi: false,
    });
  }

  const hataTesti = demoAcik && req.body.hataTesti === true ? 1 : 0;
  if (!basvuruId || !personelId)
    return res.status(400).json({ hata: 'basvuruId ve personelId gerekli.', geriAlindi: false });
  try {
    const pool = await getPool();
    await pool.request()
      .input('BasvuruID', sql.Int, basvuruId)
      .input('PersonelID', sql.Int, personelId)
      .input('Notlar', sql.NVarChar(300), notlar)
      .input('HataTesti', sql.Bit, hataTesti)
      .execute('sp_TeslimEt');
    res.status(201).json({ mesaj: 'Teslim tamamlandi.' });
  } catch (err) {
    const no = err.number || (err.originalError && err.originalError.info && err.originalError.info.number);
    // sp_TeslimEt'in THROW ile urettigi hatalar (50001-50099): kullaniciya oldugu gibi goster
    if (no >= 50000 && no < 51000)
      return res.status(400).json({ hata: err.message, geriAlindi: true });
    console.error(err);
    res.status(500).json({ hata: 'Sunucu hatasi. Islem geri alindi.', geriAlindi: true });
  }
});

module.exports = router;

