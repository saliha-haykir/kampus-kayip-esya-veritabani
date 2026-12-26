-- =====================================================
-- Trigger test senaryolari (Ilayda)
-- Her senaryoyu AYRI AYRI calistir (bloku sec, F5) ve sonuc ekranlarini rapor icin kaydet.
-- 01_tables_* ve 02_triggers_ilayda.sql taze calismis olmali.
-- Esra'nin ornek verisini kullanir: esya 4 TeslimEdildi, digerleri Depoda.
-- =====================================================
USE KayipEsyaBurosu;
GO

-- -----------------------------------------------------
-- TEST 1: Durum degisince log yaziliyor mu?
-- Beklenen: IslemLog'da esya 2 icin Depoda -> TeslimEdildi satiri
-- -----------------------------------------------------
UPDATE BulunanEsya SET Durum = N'TeslimEdildi' WHERE BulunanEsyaID = 2;
SELECT * FROM IslemLog WHERE TabloAdi = 'BulunanEsya' AND KayitID = 2;
-- geri al (bu da loglanir: TeslimEdildi -> Depoda)
UPDATE BulunanEsya SET Durum = N'Depoda' WHERE BulunanEsyaID = 2;
GO

-- -----------------------------------------------------
-- TEST 2: Durum disinda bir alan degisirse log yazilmamali
-- Beklenen: once ve sonra log sayisi ayni
-- -----------------------------------------------------
SELECT COUNT(*) AS LogSayisi_Once FROM IslemLog;
UPDATE BulunanEsya SET Aciklama = N'Kantin kasasının yanında bulundu' WHERE BulunanEsyaID = 2;
SELECT COUNT(*) AS LogSayisi_Sonra FROM IslemLog;
GO

-- -----------------------------------------------------
-- TEST 3: Ayni anda 2 esya guncellenirse 2 log yazilmali
-- Beklenen: LogSayisi 2 artar
-- -----------------------------------------------------
SELECT COUNT(*) AS LogSayisi_Once FROM IslemLog;
UPDATE BulunanEsya SET Durum = N'TeslimEdildi' WHERE BulunanEsyaID IN (7, 8);
SELECT COUNT(*) AS LogSayisi_Sonra FROM IslemLog;
UPDATE BulunanEsya SET Durum = N'Depoda' WHERE BulunanEsyaID IN (7, 8);   -- geri al
GO

-- -----------------------------------------------------
-- TEST 4: Teslim edilmis esya silinemez (ornek veride esya 4)
-- Beklenen: 50051 "Teslim edilmiş eşya silinemez." hatasi, esya yerinde kalir
-- -----------------------------------------------------
BEGIN TRY
    DELETE FROM BulunanEsya WHERE BulunanEsyaID = 4;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
SELECT BulunanEsyaID, Baslik, Durum FROM BulunanEsya WHERE BulunanEsyaID = 4;
GO

-- -----------------------------------------------------
-- TEST 5: Biri teslim edilmis 2 esya birlikte silinirse HICBIRI silinmemeli
-- Beklenen: hata, iki esya da yerinde
-- -----------------------------------------------------
BEGIN TRY
    DELETE FROM BulunanEsya WHERE BulunanEsyaID IN (4, 7);
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
SELECT BulunanEsyaID, Baslik, Durum FROM BulunanEsya WHERE BulunanEsyaID IN (4, 7);
GO

-- -----------------------------------------------------
-- TEST 6: Teslim edilmemis (ve basvurusu olmayan) esya silinebilir ve loglanir
-- Once test esyasi eklenir, sonra silinir.
-- Beklenen: esya yok, IslemLog'da YeniDurum NULL satiri var
-- -----------------------------------------------------
INSERT INTO BulunanEsya (KategoriID, BulunduguKonumID, TeslimAlanPersonelID, Baslik, BulunmaTarihi)
VALUES (4, 3, 1, N'Trigger test eşyası', '2026-12-16');
DECLARE @ID INT = SCOPE_IDENTITY();

DELETE FROM BulunanEsya WHERE BulunanEsyaID = @ID;

SELECT * FROM BulunanEsya WHERE BulunanEsyaID = @ID;                          -- bos
SELECT * FROM IslemLog WHERE TabloAdi = 'BulunanEsya' AND KayitID = @ID;      -- Depoda -> NULL
GO

-- -----------------------------------------------------
-- TEST 7: Basvurusu olan (Depoda) esya silinmek istenirse FK hatasi alinmali
-- ve IslemLog'a gereksiz "silindi" kaydi dusmemeli
-- Beklenen: hata 547, esya 3 yerinde, log sayisi degismemis
-- -----------------------------------------------------
DECLARE @Once INT = (SELECT COUNT(*) FROM IslemLog);
BEGIN TRY
    DELETE FROM BulunanEsya WHERE BulunanEsyaID = 3;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
SELECT BulunanEsyaID, Baslik, Durum FROM BulunanEsya WHERE BulunanEsyaID = 3;
SELECT @Once AS LogSayisiOnce, (SELECT COUNT(*) FROM IslemLog) AS LogSayisiSonra;
GO

-- Logun son hali
SELECT * FROM IslemLog ORDER BY IslemLogID DESC;
GO
