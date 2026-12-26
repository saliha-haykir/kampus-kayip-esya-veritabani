-- sp_TeslimEt  (Saliha)
-- Bir basvuruyu teslim eder: tek transaction, hata olursa hepsi geri alinir.
--
-- Varsayilan durum degerleri (ekiple teyit edin):
--   Basvuru     : Beklemede, Onaylandi, Reddedildi, TeslimEdildi
--   BulunanEsya : Depoda, TeslimEdildi
--   KayipIlani  : Acik, Kapandi

USE KayipEsyaBurosu;
GO

-- =====================================================
CREATE OR ALTER PROCEDURE sp_TeslimEt
    @BasvuruID   INT,
    @PersonelID  INT,
    @Notlar      NVARCHAR(300) = NULL,
    @HataTesti   BIT = 0      -- SADECE ROLLBACK testi icin: 1 ise islemin ortasinda hata uretir
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Durum NVARCHAR(20), @EsyaID INT, @IlanID INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1) Basvuruyu kilitleyerek oku (iki personel ayni anda teslim edemesin)
        SELECT @Durum = Durum, @EsyaID = BulunanEsyaID, @IlanID = KayipIlaniID
        FROM Basvuru WITH (UPDLOCK, ROWLOCK)
        WHERE BasvuruID = @BasvuruID;

        -- 2) Kontroller
        IF @EsyaID IS NULL
            THROW 50001, N'Basvuru bulunamadi.', 1;

        IF @Durum = N'TeslimEdildi'
            THROW 50002, N'Bu basvuru zaten teslim edilmis.', 1;

        IF @Durum = N'Reddedildi'
            THROW 50003, N'Reddedilmis basvuru teslim edilemez.', 1;

        IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @PersonelID AND AktifMi = 1)
            THROW 50004, N'Personel bulunamadi veya aktif degil.', 1;

        IF EXISTS (SELECT 1 FROM BulunanEsya WHERE BulunanEsyaID = @EsyaID AND Durum = N'TeslimEdildi')
            THROW 50005, N'Bu esya baska bir basvuruya zaten teslim edilmis.', 1;

        -- 3) Basvuruyu onayla (inceleyen personel ve tarih)
       UPDATE Basvuru
       SET BasvuruDurumu = 'Onaylandi',
      InceleyenPersonelID = CASE 
        WHEN BasvuruDurumu = 'Onaylandi' THEN InceleyenPersonelID 
        ELSE @PersonelID 
       END,
      IncelemeTarihi = CASE 
        WHEN BasvuruDurumu = 'Onaylandi' THEN IncelemeTarihi 
        ELSE GETDATE() 
       END
       WHERE BasvuruID = @BasvuruID;


        -- 4) Esyanin durumunu guncelle
        UPDATE BulunanEsya SET Durum = N'TeslimEdildi' WHERE BulunanEsyaID = @EsyaID;

        -- 5) Teslim kaydini ekle
        INSERT INTO Teslim (BasvuruID, TeslimEdenPersonelID, Notlar)
        VALUES (@BasvuruID, @PersonelID, @Notlar);

        -- ROLLBACK testi icin kasitli hata (normal kullanimda 0)
        IF @HataTesti = 1
            THROW 50099, N'Kasitli test hatasi: islem geri alinacak.', 1;

        -- 6) Basvuruyu teslim edildi yap
        UPDATE Basvuru SET Durum = N'TeslimEdildi' WHERE BasvuruID = @BasvuruID;

        -- 7) Ilan varsa kapat
        IF @IlanID IS NOT NULL
            UPDATE KayipIlani SET Durum = N'Kapandi' WHERE KayipIlaniID = @IlanID;

        -- 8) Ayni esyaya bekleyen diger basvurulari reddet
        UPDATE Basvuru
        SET Durum = N'Reddedildi',
            IncelemeyenPersonelID = @PersonelID,
            IncelemeTarihi = SYSDATETIME()
        WHERE BulunanEsyaID = @EsyaID
          AND BasvuruID <> @BasvuruID
          AND Durum = N'Beklemede';

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;   -- hatayi API'ye ayni mesajla ilet
    END CATCH
END;
GO
