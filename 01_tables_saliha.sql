-- =====================================================
-- Kayip Esya Burosu - Tablolar (Saliha)  [v2]
-- Basvuru (Talep), Teslim
-- SQL Server (T-SQL)
USE KayipEsyaBurosu;
GO


-- Tekrar calistirmak icin (once Teslim, sonra Basvuru silinir)
IF OBJECT_ID('Teslim')  IS NOT NULL DROP TABLE Teslim;
IF OBJECT_ID('Basvuru') IS NOT NULL DROP TABLE Basvuru;
GO

-- -----------------------------------------------------
-- 1) Basvuru (Talep)
-- -----------------------------------------------------
CREATE TABLE Basvuru (
    BasvuruID              INT IDENTITY(1,1) PRIMARY KEY,
    KullaniciID            INT           NOT NULL,   -- talep eden
    BulunanEsyaID          INT           NOT NULL,   -- basvurulan esya
    KayipIlaniID           INT           NULL,       -- istege bagli: hangi ilana dayaniyor
    Aciklama               NVARCHAR(500) NULL,
    Durum                  NVARCHAR(20)  NOT NULL DEFAULT N'Beklemede',
    OlusturmaTarihi        DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    IncelemeyenPersonelID  INT           NULL,
    IncelemeTarihi         DATETIME2     NULL,
    CONSTRAINT FK_Basvuru_Kullanici   FOREIGN KEY (KullaniciID)
        REFERENCES Kullanici(KullaniciID),
    CONSTRAINT FK_Basvuru_BulunanEsya FOREIGN KEY (BulunanEsyaID)
        REFERENCES BulunanEsya(BulunanEsyaID),
    CONSTRAINT FK_Basvuru_KayipIlani  FOREIGN KEY (KayipIlaniID)
        REFERENCES KayipIlani(KayipIlaniID),
    CONSTRAINT FK_Basvuru_Personel    FOREIGN KEY (IncelemeyenPersonelID)
        REFERENCES Personel(PersonelID),
    CONSTRAINT CK_Basvuru_Durum CHECK
        (Durum IN (N'Beklemede', N'Onaylandi', N'Reddedildi', N'TeslimEdildi')),
    CONSTRAINT UQ_Basvuru_Kullanici_Esya UNIQUE (KullaniciID, BulunanEsyaID),
    CONSTRAINT CK_Basvuru_Inceleme CHECK
        (Durum = N'Beklemede' OR IncelemeyenPersonelID IS NOT NULL)
);
GO

-- -----------------------------------------------------
-- 2) Teslim (Basvuru ile 1-1)
-- -----------------------------------------------------
CREATE TABLE Teslim (
    TeslimID              INT IDENTITY(1,1) PRIMARY KEY,
    BasvuruID             INT           NOT NULL,
    TeslimEdenPersonelID  INT           NOT NULL,
    TeslimTarihi          DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    Notlar                NVARCHAR(300) NULL,
    CONSTRAINT UQ_Teslim_Basvuru  UNIQUE (BasvuruID),
    CONSTRAINT FK_Teslim_Basvuru  FOREIGN KEY (BasvuruID)
        REFERENCES Basvuru(BasvuruID),
    CONSTRAINT FK_Teslim_Personel FOREIGN KEY (TeslimEdenPersonelID)
        REFERENCES Personel(PersonelID)
);
GO

-- -----------------------------------------------------
-- 3) Index
-- -----------------------------------------------------
CREATE INDEX IX_Basvuru_Durum_Kullanici ON Basvuru(Durum, KullaniciID);
GO

-- -----------------------------------------------------
-- 4) Ornek veri
--    Gerektirir: Kullanici 1-3, Personel 1-2,
--                BulunanEsya 1-5, KayipIlani 1-2
--    (gecici test dosyasi bunlari ekler; Esra'nin gercek verisi
--     gelince ID'leri ona gore degistir)
-- -----------------------------------------------------
INSERT INTO Basvuru
    (KullaniciID, BulunanEsyaID, KayipIlaniID, Aciklama, Durum, IncelemeyenPersonelID, IncelemeTarihi)
VALUES
 (1, 1, 1,    N'Mavi telefon kilifi var, ekran kilidi desenli.', N'Beklemede',    NULL, NULL),
 (2, 2, NULL, N'Siyah cuzdan, icinde ogrenci kartim var.',       N'Onaylandi',    1, SYSDATETIME()),
 (3, 3, NULL, N'Kulaklik kutusunun icinde isim yazili.',         N'Reddedildi',   2, SYSDATETIME()),
 (1, 4, 2,    N'Anahtarligin uzerinde kedi figuru var.',         N'TeslimEdildi', 1, SYSDATETIME()),
 (2, 5, NULL, N'Gri defter, ilk sayfada adim yazili.',           N'Beklemede',    NULL, NULL);

-- 4 numarali basvuru teslim edilmis (normalde sp_TeslimEt yapacak)
INSERT INTO Teslim (BasvuruID, TeslimEdenPersonelID, Notlar)
VALUES (4, 1, N'Kimlik kontrolu yapildi.');
GO

-- Kontrol
SELECT * FROM Basvuru;
SELECT * FROM Teslim;
