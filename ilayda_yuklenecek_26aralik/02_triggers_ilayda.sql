-- =====================================================
-- Trigger'lar (Ilayda)
-- Calistirma: 01_tables_* dosyalarindan sonra
-- (01_tables_esra.sql BulunanEsya'yi yeniden olusturursa trigger'lar silinir,
--  o zaman bu dosya tekrar calistirilmali)
--
-- BulunanEsya.Durum degerleri: Depoda, TeslimEdildi
-- Hata numarasi: 50051 (Saliha 5000x, Esra 5002x-5004x kullaniyor)
-- =====================================================
USE KayipEsyaBurosu;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- -----------------------------------------------------
-- 1) Esyanin durumu degisince IslemLog'a kayit ekler (AFTER UPDATE)
--    inserted = yeni degerler, deleted = eski degerler.
--    Bir UPDATE birden fazla satiri degistirebilecegi icin
--    INSERT ... SELECT ile hepsini birden logluyoruz.
--    sp_TeslimEt icinde calisirsa ve ROLLBACK olursa log da geri alinir.
-- -----------------------------------------------------
CREATE OR ALTER TRIGGER trg_BulunanEsya_DurumLog
ON BulunanEsya
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO IslemLog (TabloAdi, KayitID, EskiDurum, YeniDurum)
    SELECT 'BulunanEsya', i.BulunanEsyaID, d.Durum, i.Durum
    FROM inserted i
    INNER JOIN deleted d ON i.BulunanEsyaID = d.BulunanEsyaID
    WHERE i.Durum <> d.Durum;   -- sadece durumu degisenler
END;
GO

-- -----------------------------------------------------
-- 2) Teslim edilmis esyanin silinmesini engeller (INSTEAD OF DELETE)
--    DELETE yerine bu trigger calisir, silme islemini kendimiz yapariz.
-- -----------------------------------------------------
CREATE OR ALTER TRIGGER trg_BulunanEsya_SilmeEngeli
ON BulunanEsya
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- silinmek istenenler arasinda teslim edilmis esya varsa hata ver, hicbiri silinmez
    IF EXISTS (SELECT 1 FROM deleted WHERE Durum = N'TeslimEdildi')
        THROW 50051, N'Teslim edilmiş eşya silinemez.', 1;

    -- once sil: FK hatasi (ornegin esyanin basvurusu varsa) olursa buradan cikilir, log yazilmaz
    DELETE FROM BulunanEsya
    WHERE BulunanEsyaID IN (SELECT BulunanEsyaID FROM deleted);

    -- silme basariliysa loga yaz (YeniDurum NULL = silindi)
    -- deleted tablosu silinen satirlari tutmaya devam ettigi icin buradan okunabilir
    INSERT INTO IslemLog (TabloAdi, KayitID, EskiDurum, YeniDurum)
    SELECT 'BulunanEsya', BulunanEsyaID, Durum, NULL
    FROM deleted;
END;
GO
