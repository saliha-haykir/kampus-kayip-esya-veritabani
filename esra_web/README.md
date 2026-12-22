# Esra'nın Bölümü — Çalıştırma Adımları (Düzeltilmiş Sürüm)

## SQL (SQL Server Management Studio'da repodaki sırayla)
| Sıra | Dosya | Not |
|---|---|---|
| 1 | `CREATE DATABASE KayipEsyaBurosu; USE KayipEsyaBurosu;` | Veritabanı adı ekip genelinde aynı olmalı |
| 2 | `01_tables_ilayda.sql` | Gerçek dosya yoksa `01_tables_ilayda_TASLAK.sql` (yalnızca test için; tekrar çalıştırırsan atla) |
| 3 | `01_tables_esra.sql` | Depo, Raf, KayipIlani, BulunanEsya + örnek veri |
| 4 | `01_tables_saliha.sql` | Basvuru, Teslim + örnek veri |
| 5 | `02_sp_TeslimEt.sql` (Saliha), `02_sp_EslesmeOner.sql` (Esra) | Saklı yordamlar |
| 6 | `03_test_eslesme.sql` (Esra), sonra `03_test_teslim.sql` (Saliha) | Esra'nın testleri önce çalıştırılmalı (16 test senaryosu) |
| 7 | `04_queries_views_esra.sql` | 3 View (API bunları kullanır), 6 JOIN'li sorgu, 4 tablo CRUD örnekleri |

## Uygulama
```bash
npm install
# db.js içindeki kullanıcı/şifreyi düzenle (SQL Server Express için localhost\SQLEXPRESS gerekebilir)
npm start        # http://localhost:3000
```
`routes/esra.js` modül router'ıdır. İlayda'nın `server.js` ve `db.js` dosyaları gelince
`app.use('/api', require('./routes/esra'))` satırı onun `server.js`'ine eklenir; `db.js`'in `{ sql, getPool }` export etmesi yeterli.

## Bu sürümde yapılan düzeltmeler
- `eslesme.html`: Kapanmış veya bulunamayan `?ilan=` parametresinde sessiz boş ekran yerine uyarı mesajı; `ilanlar.html`'de `Kapandi` ilanlarda **Eşleşme** ve **Düzenle** butonları gizlendi; `esyalar.html`'de `TeslimEdildi` eşyalarda **Düzenle** butonu gizlendi.
- `routes/esra.js`:
  - `PUT /api/esyalar/:id` artık teslim edilmiş eşya, gelecek tarih ve yeni atanan pasif raf/depo kontrolü yapıyor.
  - `POST/PUT /api/ilanlar` gelecek tarih kontrolü yapıyor; `PUT` kapanmış ilanı engelliyor.
  - `PUT/DELETE` uç noktaları var olmayan ID'lerde `404` döndürüyor (`50044`).
  - `bit()` yardımcısı `AktifMi` gönderilmediğinde `POST` sırasında `DEFAULT 1` değerini koruyor, `PUT` sırasında mevcut değeri ezmiyor.
  - `GET /api/lookup/personel?tumu=1` ve `GET /api/raflar` `(Pasif)` etiketiyle düzenleme formlarında boş seçim sorununu çözüyor.
- `sql/02_sp_EslesmeOner.sql`: `@GunAraligi` için `NULL` ve `> 365` kontrolü (`50023`/`50024`), `sp_BulunanEsyaEkle` içinde `Depo.AktifMi`, `Personel.AktifMi` (`50033`) ve `@BulunmaTarihi IS NULL` kontrolü eklendi.
- `sql/04_queries_views_esra.sql`: Sorgu 4'e `Durum = N'Depoda'`, Sorgu 5'e `SorumluPersonelID` eklendi; Sorgu 6 `Basvuru` tablosu henüz yoksa güvenle atlanıyor; `Raf` CRUD örneği eklendi.
- `sql/01_tables_esra.sql`: `DepoAdi`, `DolapNo` ve `RafNo` için boşluk `CHECK` kısıtları eklendi.
- `sql/03_test_eslesme.sql`: Test 9–16 (0 gün, negatif gün, NULL gün, >365 gün, gelecek tarih, pasif raf, pasif depo, pasif personel) eklendi.
- `public/depolar.html`, `ilanlar.html`, `esyalar.html`, `ortak.js`, `db.js`: Silinen kaydın formdan temizlenmesi, raf düzenlerken depo seçiminin korunması, JSON dışı yanıtlarda düzgün hata mesajı ve kopan DB bağlantısında yeniden bağlanma eklendi.

## Ekip entegrasyon kontrol listesi
- Durum değerleri: `KayipIlani` = `Acik` / `Kapandi`, `BulunanEsya` = `Depoda` / `TeslimEdildi`. (`02_sp_TeslimEt.sql` başlık yorumundaki `Kapali` yazısını `Kapandi` olarak düzeltin.)
- Sorgu 6'daki `Basvuru.Durum = N'Beklemede'` değerinin Saliha'nın `CHECK` kısıtıyla birebir aynı olduğunu doğrulayın.
- `01_tables_esra.sql` yeniden çalıştırılırken Saliha'nın tabloları (`Teslim`, `Basvuru`) önce silinir; ardından `01_tables_saliha.sql` yeniden çalıştırılmalıdır.
- Örnek veri `Kullanici 1–3`, `Personel 1–2`, `Kategori 1–5`, `Konum 1–5` ID sırasını varsayar; İlayda'nın gerçek seed scriptiyle eşleştirin.
- E-R diyagramındaki `İşlem Logu` (`IslemLogu`) ile görev tablosundaki `IslemLog` tablo adını rapor ve SQL arasında tek ad olarak sabitleyin.
- `BulunanEsya.RafID` ve `BulanKullaniciID` `NULL` olabildiği için İlayda ve Saliha'nın sorgularında `LEFT JOIN` kullanılmalı.
- İlayda ve Saliha'nın sayfaları için `public/ortak.js` içindeki `MENU` dizisine yorum satırlarındaki linkler eklenir.
