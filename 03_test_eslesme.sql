-- =====================================================
-- sp_EslesmeOner / sp_BulunanEsyaEkle test senaryolari (Esra)
-- Her senaryoyu AYRI AYRI calistir (bloku sec, F5) ve sonuc ekranlarini rapor icin kaydet.
-- 01_tables_* dosyalari taze calismis olmali (sp_TeslimEt testlerinden ONCE calistirin,
-- cunku teslim testi ilan 1 ve esya 1'in durumunu degistirir).
-- Not: TEST 7 INSERT+DELETE yaptigi icin sonraki kayitta BulunanEsyaID bosluk birakir (normaldir).
-- =====================================================
USE KayipEsyaBurosu;
GO

-- TEST 1: Normal oneri. Beklenen: esya 1 (mavi telefon) ve esya 8 (siyah akilli telefon)
EXEC sp_EslesmeOner @KayipIlaniID = 1;
GO

-- TEST 2: Dar tarih araligi (2 gun). Beklenen: yalnizca esya 1
EXEC sp_EslesmeOner @KayipIlaniID = 1, @GunAraligi = 2;
GO

-- TEST 3: Kitap ilani. Beklenen: esya 5 (gri defter) ve esya 6 (Veri Tabani kitabi)
EXEC sp_EslesmeOner @KayipIlaniID = 3;
GO

-- TEST 4: Rafsiz esya da onerilir. Beklenen: esya 3 (kulaklik kutusu, depo/raf bos)
EXEC sp_EslesmeOner @KayipIlaniID = 5;
GO

-- TEST 5: Kapanmis ilan (ilan 2, Kapandi). Beklenen: "Ilan kapanmis" hatasi (50022)
BEGIN TRY
    EXEC sp_EslesmeOner @KayipIlaniID = 2;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 6: Olmayan ilan. Beklenen: "Ilan bulunamadi" hatasi (50021)
BEGIN TRY
    EXEC sp_EslesmeOner @KayipIlaniID = 999;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 7: sp_BulunanEsyaEkle basarili ekleme, sonra temizlik
EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 1, @KategoriID = 4, @BulunduguKonumID = 3,
     @RafID = 1, @Baslik = N'Test esyasi (sp)', @BulunmaTarihi = '2026-12-16';
DELETE FROM BulunanEsya WHERE Baslik = N'Test esyasi (sp)';
GO

-- TEST 8: Gecersiz raf. Beklenen: "Secilen raf veya bagli oldugu depo..." hatasi (50031)
BEGIN TRY
    EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 1, @KategoriID = 4, @BulunduguKonumID = 3,
         @RafID = 999, @Baslik = N'Hatali raf', @BulunmaTarihi = '2026-12-16';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 9: Gun araligi 0 (sadece ayni gun). Beklenen: yalnizca esya 1
EXEC sp_EslesmeOner @KayipIlaniID = 1, @GunAraligi = 0;
GO

-- TEST 10: Negatif gun araligi. Beklenen: hata (50023)
BEGIN TRY
    EXEC sp_EslesmeOner @KayipIlaniID = 1, @GunAraligi = -1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 11: NULL gun araligi. Beklenen: hata (50023)
BEGIN TRY
    EXEC sp_EslesmeOner @KayipIlaniID = 1, @GunAraligi = NULL;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 12: Cok buyuk gun araligi (DATEADD tasmasi korumasi). Beklenen: hata (50024)
BEGIN TRY
    EXEC sp_EslesmeOner @KayipIlaniID = 1, @GunAraligi = 999999;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 13: Gelecek tarihli esya ekleme. Beklenen: hata (50032)
DECLARE @Yarin DATE = DATEADD(DAY, 1, CAST(GETDATE() AS DATE));
BEGIN TRY
    EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 1, @KategoriID = 4, @BulunduguKonumID = 3,
         @RafID = 1, @Baslik = N'Gelecek tarihli esya', @BulunmaTarihi = @Yarin;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
GO

-- TEST 14: Pasif rafa esya ekleme. Beklenen: hata (50031), sonra raf geri aktif edilir
UPDATE Raf SET AktifMi = 0 WHERE RafID = 6;
BEGIN TRY
    EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 1, @KategoriID = 4, @BulunduguKonumID = 3,
         @RafID = 6, @Baslik = N'Pasif raf denemesi', @BulunmaTarihi = '2026-12-16';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
UPDATE Raf SET AktifMi = 1 WHERE RafID = 6;
GO

-- TEST 15: Pasif deponun rafina esya ekleme. Beklenen: hata (50031), sonra depo geri aktif edilir
UPDATE Depo SET AktifMi = 0 WHERE DepoID = 2;
BEGIN TRY
    EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 1, @KategoriID = 4, @BulunduguKonumID = 3,
         @RafID = 4, @Baslik = N'Pasif depo denemesi', @BulunmaTarihi = '2026-12-16';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
UPDATE Depo SET AktifMi = 1 WHERE DepoID = 2;
GO

-- TEST 16: Pasif personelle esya ekleme. Beklenen: hata (50033), sonra personel geri aktif edilir
UPDATE Personel SET AktifMi = 0 WHERE PersonelID = 2;
BEGIN TRY
    EXEC sp_BulunanEsyaEkle @TeslimAlanPersonelID = 2, @KategoriID = 4, @BulunduguKonumID = 3,
         @RafID = 1, @Baslik = N'Pasif personel denemesi', @BulunmaTarihi = '2026-12-16';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS HataNo, ERROR_MESSAGE() AS Hata;
END CATCH
UPDATE Personel SET AktifMi = 1 WHERE PersonelID = 2;
GO
