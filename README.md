# Kampüs Kayıp Eşya Veritabanı
## Çalıştırma Sırası
1. `CREATE DATABASE KayipEsyaBurosu; USE KayipEsyaBurosu;`
2. `01_tables_ilayda.sql`
3. `01_tables_esra.sql`
4. `01_tables_saliha.sql`
5. `02_triggers_ilayda.sql`, `02_sp_EslesmeOner.sql`, `02_sp_TeslimEt.sql`
6. `03_test_trigger_ilayda.sql`, `03_test_eslesme.sql`, `03_test_teslim.sql` (testler, sırayla)
7. `04_queries_views_ilayda.sql`, `04_queries_views_esra.sql`, `04_sorgular.sql`

## Uygulama (`esra_web` klasörü)
```bash
npm install
# .env.example dosyasını .env olarak kopyalayıp SQL Server bilgilerini yazın
npm start        # http://localhost:3000
```
