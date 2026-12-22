-- =====================================================
-- sp_EslesmeOner (Esra)
-- Bir kayip ilani icin kategori + konum + tarih araligina gore
-- depodaki bulunan esyalari onerir.
-- sp_BulunanEsyaEkle (istege bagli): dogrulamali esya ekleme
--
-- Durum degerleri: KayipIlani (Acik, Kapandi), BulunanEsya (Depoda, TeslimEdildi)
-- Tasarim notu: Kategori eslesmesi birebir yapilir (UstKategoriID ozyinelemesi
-- haric tutulmustur); tarih araligi [KayipTarihi, KayipTarihi + GunAraligi] seklindedir.
-- =====================================================
USE KayipEsyaBurosu;
GO

CREATE OR ALTER PROCEDURE sp_EslesmeOner
    @KayipIlaniID INT,
    @GunAraligi   INT = 14     -- kayip tarihinden sonra kac gun icinde bulunanlar aranacak
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @KategoriID INT, @KonumID INT, @KayipTarihi DATE, @Durum NVARCHAR(20);

    SELECT @KategoriID = KategoriID, @KonumID = KayipKonumID,
           @KayipTarihi = KayipTarihi, @Durum = Durum
    FROM KayipIlani
    WHERE KayipIlaniID = @KayipIlaniID;

    IF @KategoriID IS NULL
        THROW 50021, N'Ilan bulunamadi.', 1;
    IF @Durum <> N'Acik'
        THROW 50022, N'Ilan kapanmis, eslesme onerilemez.', 1;
    IF @GunAraligi IS NULL OR @GunAraligi < 0
        THROW 50023, N'Gun araligi bos veya negatif olamaz.', 1;
    IF @GunAraligi > 365
        THROW 50024, N'Gun araligi en fazla 365 gun olabilir.', 1;

    -- GizliDetay bilerek dondurulmez (sahiplik dogrulamasi icindir)
    SELECT b.BulunanEsyaID, b.Baslik, b.Aciklama, k.KategoriAdi,
           ko.BinaAdi + N' - ' + ko.YerAdi AS KonumAdi,
           b.BulunmaTarihi, d.DepoAdi, r.DolapNo, r.RafNo
    FROM BulunanEsya b
    JOIN Kategori k  ON k.KategoriID = b.KategoriID
    JOIN Konum    ko ON ko.KonumID   = b.BulunduguKonumID
    LEFT JOIN Raf  r ON r.RafID      = b.RafID
    LEFT JOIN Depo d ON d.DepoID     = r.DepoID
    WHERE b.Durum            = N'Depoda'
      AND b.KategoriID       = @KategoriID
      AND b.BulunduguKonumID = @KonumID
      AND b.BulunmaTarihi BETWEEN @KayipTarihi AND DATEADD(DAY, @GunAraligi, @KayipTarihi)
    ORDER BY b.BulunmaTarihi;
END;
GO

CREATE OR ALTER PROCEDURE sp_BulunanEsyaEkle
    @TeslimAlanPersonelID INT,
    @KategoriID           INT,
    @BulunduguKonumID     INT,
    @RafID                INT = NULL,
    @BulanKullaniciID     INT = NULL,
    @Baslik               NVARCHAR(150),
    @Aciklama             NVARCHAR(500) = NULL,
    @GizliDetay           NVARCHAR(300) = NULL,
    @BulunmaTarihi        DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @TeslimAlanPersonelID AND AktifMi = 1)
        THROW 50033, N'Teslim alan personel bulunamadi veya aktif degil.', 1;

    IF @RafID IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM Raf r
        JOIN Depo d ON d.DepoID = r.DepoID
        WHERE r.RafID = @RafID AND r.AktifMi = 1 AND d.AktifMi = 1
    )
        THROW 50031, N'Secilen raf veya bagli oldugu depo bulunamadi/aktif degil.', 1;

    IF @BulunmaTarihi IS NULL OR @BulunmaTarihi > CAST(GETDATE() AS DATE)
        THROW 50032, N'Bulunma tarihi bos veya gelecekte olamaz.', 1;

    INSERT INTO BulunanEsya (KategoriID, BulunduguKonumID, RafID, TeslimAlanPersonelID, BulanKullaniciID,
                             Baslik, Aciklama, GizliDetay, BulunmaTarihi)
    VALUES (@KategoriID, @BulunduguKonumID, @RafID, @TeslimAlanPersonelID, @BulanKullaniciID,
            @Baslik, @Aciklama, @GizliDetay, @BulunmaTarihi);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS BulunanEsyaID;
END;
GO
