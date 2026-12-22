// GEÇİCİ: İlayda'nın ortak db.js dosyası gelene kadar test için.
// İlayda'nınki varsa onu kullan; yeter ki { sql, getPool } export etsin.
// Not: SQL Server Express kullanıyorsan server: 'localhost\\SQLEXPRESS' şeklinde yazman gerekebilir.
const sql = require('mssql');

const config = {
  server: 'localhost\\SQLEXPRESS',
  database: 'KayipEsyaBurosu',
  user: 'sa',
  password: 'SIFRENI_BURAYA_YAZ',
  options: { trustServerCertificate: true }
};

let pool;
async function getPool() {
  if (!pool || !pool.connected) {
    pool = await sql.connect(config);
  }
  return pool;
}

module.exports = { sql, getPool };
