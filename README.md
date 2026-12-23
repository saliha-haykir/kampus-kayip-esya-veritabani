# Kayıp Eşya Bürosu Web Arayüzü

Bu klasör projenin Node.js (Express) API ve HTML/CSS/JS arayüz dosyalarını içerir.

## Kurulum ve Çalıştırma

Önce kök dizindeki SQL dosyaları ana `README.md` dosyasındaki sırayla SQL Server üzerinde çalıştırılmış olmalıdır.

1. Bu klasörde paketleri yükleyin:
   ```bash
   npm install
   ```
2. `.env.example` dosyasını aynı klasörde `.env` adıyla kopyalayıp kendi SQL Server bilgilerinizi (özellikle `DB_PASSWORD`) yazın. `.env` dosyası `.gitignore` içinde olduğu için GitHub'a gönderilmez.
   - Windows + SQL Server Express: `DB_SERVER=localhost\SQLEXPRESS`, `DB_PORT=` (boş)
   - Mac + Docker: `DB_SERVER=localhost`, `DB_PORT=1433`
3. Uygulamayı başlatın:
   ```bash
   npm start
   ```
4. Tarayıcıdan `http://localhost:3000` adresini açın.

## Klasör Yapısı

- `server.js`: Express sunucusu ve `/api` yönlendirmeleri (`dotenv` burada yüklenir)
- `db.js`: `.env` dosyasından okunan bilgilerle ortak SQL Server bağlantısı
- `routes/`: Modül API dosyaları (`esra.js`, `ilayda.js`; Saliha'nın dosyası eklenecek)
- `public/`: Web sayfaları, `ortak.js` ve `style.css`
- `docs/`: Normalizasyon notları

## Modüller

- **Esra:** Kayıp İlanları, Bulunan Eşyalar, Depo / Raf, Eşleşme Önerisi (`sp_EslesmeOner`)
- **İlayda:** Kullanıcılar, Personel, Kategori / Konum, İşlem Logları
- **Saliha:** Başvurular ve Teslim *(eklenince `server.js` ve `public/ortak.js` içindeki yorum satırları açılacak)*
