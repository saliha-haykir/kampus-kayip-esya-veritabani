// ORTAK API İSKELETİ (İlayda)
// Her kişinin router dosyası /api altına bağlanır.
require('dotenv').config();
const express = require('express');
const path = require('path');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));
app.use('/saliha', express.static(path.join(__dirname, '..', 'saliha')));   // Saliha'nın sayfaları

app.use('/api', require('./routes/ilayda'));   // İlayda: kullanıcı, personel, kategori, konum, log
app.use('/api', require('./routes/esra'));     // Esra: ilan, eşya, depo/raf, eşleşme
app.use('/api/basvurular', require('./routes/basvuru'));   // Saliha: başvurular
app.use('/api/teslim', require('./routes/teslim'));          // Saliha: teslim

// tanımsız API adresi
app.use('/api', (req, res) => res.status(404).json({ hata: 'Böyle bir API adresi yok.' }));

const PORT = Number(process.env.PORT) || 3000;
app.listen(PORT, () => console.log(`http://localhost:${PORT}`));
