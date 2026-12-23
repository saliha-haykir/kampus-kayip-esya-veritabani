// ORTAK VERİTABANI BAĞLANTISI (İlayda)
// Bağlantı bilgileri .env dosyasından okunur, herkes kendi .env dosyasını yazar
// (.env.example dosyasını .env olarak kopyalayın). .env GitHub'a gönderilmez.
const sql = require('mssql');

const config = {
  // Windows + SQL Server Express: DB_SERVER=localhost\SQLEXPRESS (DB_PORT boş kalır)
  // Mac + Docker:                 DB_SERVER=localhost, DB_PORT=1433
  server: process.env.DB_SERVER || 'localhost',
  database: process.env.DB_DATABASE || 'KayipEsyaBurosu',
  user: process.env.DB_USER || 'sa',
  password: process.env.DB_PASSWORD,
  options: { trustServerCertificate: true }
};
// port ve instance adı (\SQLEXPRESS) birlikte verilemez, port sadece yazılmışsa eklenir
if (process.env.DB_PORT) config.port = Number(process.env.DB_PORT);

let pool;
async function getPool() {
  // bağlantı koptuysa yeniden bağlan
  if (!pool || !pool.connected) {
    if (pool) pool.close().catch(() => {});
    pool = await new sql.ConnectionPool(config).connect();
  }
  return pool;
}

module.exports = { sql, getPool };
