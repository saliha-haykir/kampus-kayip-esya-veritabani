// GEÇİCİ: İlayda'nın API iskeleti gelene kadar test için.
// Kendi router'ımı app.use('/api', require('./routes/esra')) satırıyla bağlıyorum.
const express = require('express');
const path = require('path');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

app.use('/api', require('./routes/esra'));

app.listen(3000, () => console.log('http://localhost:3000'));
