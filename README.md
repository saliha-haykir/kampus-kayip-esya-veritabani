# Kayıp Eşya Bürosu Web Arayüzü

Bu klasör projenin Node.js (Express) API ve HTML/CSS/JS arayüz dosyalarını içerir.

## Kurulum ve Çalıştırma

Önce SQL Server'da `CREATE DATABASE KayipEsyaBurosu;` ile veri tabanı oluşturulur, sonra kök dizindeki SQL dosyaları şu sırayla çalıştırılır:

1. `01_tables_ilayda.sql` → `01_tables_esra.sql` → `01_tables_saliha.sql`
2. `02_triggers_ilayda.sql` → `02_sp_EslesmeOner.sql` → `02_sp_TeslimEt.sql`
3. `04_queries_views_ilayda.sql` → `04_queries_views_esra.sql` → `04_sorgular.sql`
4. (İsteğe bağlı testler) `03_test_trigger_ilayda.sql`, `03_test_eslesme.sql`, `03_test_teslim.sql`

Aşağıdaki adımlar `esra_web` klasöründe yapılır.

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
- `routes/`: Modül API dosyaları (`esra.js`, `ilayda.js`, Saliha'nın `basvuru.js` ve `teslim.js` dosyaları)
- `public/`: Web sayfaları, `ortak.js` ve `style.css` (Saliha'nın sayfaları `public/saliha/` içinde)
- `docs/`: Normalizasyon notları

## Modüller

- **Esra:** Kayıp İlanları, Bulunan Eşyalar, Depo / Raf, Eşleşme Önerisi (`sp_EslesmeOner`)
- **İlayda:** Kullanıcılar, Personel, Kategori / Konum, İşlem Logları
- **Saliha:** Başvurular, Yeni Başvuru ve Teslim (sayfalar `public/saliha/` klasöründe, `http://localhost:3000/saliha/basvurular.html` adresinden açılır)
