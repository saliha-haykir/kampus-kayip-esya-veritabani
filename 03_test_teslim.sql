-- =====================================================
-- sp_TeslimEt test senaryolari (Saliha)
-- Her senaryoyu AYRI AYRI calistir (bloku sec, F5) ve
-- sonuc ekranlarini rapor icin kaydet.
-- Baslamadan once 01 ve 00/01b ve 01c dosyalarinin taze calismis olmasi iyi olur.
-- =====================================================

-- Yardimci: durum tablosu (her senaryodan once ve sonra calistir)
-- SELECT b.BasvuruID, b.Durum AS BasvuruDurum, e.Durum AS EsyaDurum,
--        i.Durum AS IlanDurum,
--        (SELECT COUNT(*) FROM Teslim t WHERE t.BasvuruID = b.BasvuruID) AS TeslimSayisi
-- FROM Basvuru b
-- JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
-- LEFT JOIN KayipIlani i ON i.KayipIlaniID = b.KayipIlaniID
-- ORDER BY b.BasvuruID;

-- -----------------------------------------------------
-- TEST 1: Normal teslim (COMMIT)
-- Beklenen: basvuru 1 TeslimEdildi, esya 1 TeslimEdildi, ilan 1 Kapandi, 1 Teslim kaydi
-- -----------------------------------------------------

USE KayipEsyaBurosu;
GO

SELECT b.BasvuruID, b.Durum AS BasvuruDurum, e.Durum AS EsyaDurum, i.Durum AS IlanDurum,
       (SELECT COUNT(*) FROM Teslim t WHERE t.BasvuruID = b.BasvuruID) AS TeslimSayisi
FROM Basvuru b JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
LEFT JOIN KayipIlani i ON i.KayipIlaniID = b.KayipIlaniID ORDER BY b.BasvuruID;

EXEC sp_TeslimEt @BasvuruID = 1, @PersonelID = 1, @Notlar = N'Kimlik kontrol edildi.';

SELECT b.BasvuruID, b.Durum AS BasvuruDurum, e.Durum AS EsyaDurum, i.Durum AS IlanDurum,
       (SELECT COUNT(*) FROM Teslim t WHERE t.BasvuruID = b.BasvuruID) AS TeslimSayisi
FROM Basvuru b JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
LEFT JOIN KayipIlani i ON i.KayipIlaniID = b.KayipIlaniID ORDER BY b.BasvuruID;
-- Ilayda'nin trigger'i varsa: SELECT TOP 5 * FROM IslemLog ORDER BY IslemLogID  DESC;
GO

-- -----------------------------------------------------
-- TEST 2: Olmayan basvuru
-- Beklenen: "Basvuru bulunamadi." hatasi, hicbir sey degismez
-- -----------------------------------------------------
BEGIN TRY
    EXEC sp_TeslimEt @BasvuruID = 999, @PersonelID = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- -----------------------------------------------------
-- TEST 3: Zaten teslim edilmis basvuruyu tekrar teslim et
-- (Test 1'den sonra calistir)
-- Beklenen: "Bu basvuru zaten teslim edilmis." hatasi
-- -----------------------------------------------------
BEGIN TRY
    EXEC sp_TeslimEt @BasvuruID = 1, @PersonelID = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- -----------------------------------------------------
-- TEST 4: Reddedilmis basvuru (ornek veride 3 numarali)
-- Beklenen: "Reddedilmis basvuru teslim edilemez." hatasi
-- -----------------------------------------------------
BEGIN TRY
    EXEC sp_TeslimEt @BasvuruID = 3, @PersonelID = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- -----------------------------------------------------
-- TEST 5: Pasif personel
-- Beklenen: "Personel bulunamadi veya aktif degil." hatasi
-- -----------------------------------------------------
UPDATE Personel SET AktifMi = 0 WHERE PersonelID = 2;
BEGIN TRY
    EXEC sp_TeslimEt @BasvuruID = 5, @PersonelID = 2;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
UPDATE Personel SET AktifMi = 1 WHERE PersonelID = 2;   -- geri al
GO

-- -----------------------------------------------------
-- TEST 6: ROLLBACK  (raporun en onemli ekran goruntusu)
-- Islemin ortasinda hata uretilir. Beklenen: hata mesaji gelir,
-- ONCEKI UPDATE ve INSERT'ler dahil hicbir tablo degismez.
-- -----------------------------------------------------
SELECT b.BasvuruID, b.Durum AS BasvuruDurum, e.Durum AS EsyaDurum,
       (SELECT COUNT(*) FROM Teslim t WHERE t.BasvuruID = b.BasvuruID) AS TeslimSayisi
FROM Basvuru b JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID WHERE b.BasvuruID = 5;

BEGIN TRY
    EXEC sp_TeslimEt @BasvuruID = 5, @PersonelID = 1, @HataTesti = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH

SELECT b.BasvuruID, b.Durum AS BasvuruDurum, e.Durum AS EsyaDurum,
       (SELECT COUNT(*) FROM Teslim t WHERE t.BasvuruID = b.BasvuruID) AS TeslimSayisi
FROM Basvuru b JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID WHERE b.BasvuruID = 5;
-- Once ve sonra AYNI olmali: Beklemede / Depoda / 0
GO

-- -----------------------------------------------------
-- TEST 7: Teslim edilmis esyayi silmeyi dene
-- Bu test Ilayda'nin INSTEAD OF DELETE trigger'i olunca anlamli.
-- Beklenen: silme engellenir, esya yerinde kalir.
-- (Trigger yokken FK hatasi alirsin; bu da silinememesi demektir
--  ama raporda trigger mesajini gostermek icin Ilayda'yi bekle.)
-- -----------------------------------------------------
BEGIN TRY
    DELETE FROM BulunanEsya WHERE BulunanEsyaID = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
SELECT BulunanEsyaID, Durum FROM BulunanEsya WHERE BulunanEsyaID = 1;
GO
