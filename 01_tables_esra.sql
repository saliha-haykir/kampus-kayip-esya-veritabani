-- =====================================================
-- Kayip Esya Burosu - Tablolar (Esra)
-- Depo, Raf, KayipIlani, BulunanEsya
-- SQL Server (T-SQL)
--
-- Calistirma sirasi: 01_tables_ilayda -> 01_tables_esra -> 01_tables_saliha
-- Gerektirir: Personel, Kullanici, Kategori, Konum (Ilayda)
--
-- Durum degerleri (Saliha'nin sp_TeslimEt dosyasiyla ayni):
--   KayipIlani  : Acik, Kapandi
--   BulunanEsya : Depoda, TeslimEdildi
-- =====================================================
USE KayipEsyaBurosu;
GO

-- Tekrar calistirmak icin: once bana bagimli tablolar (Saliha'nin tablolari
-- 01_tables_saliha.sql ile bu script'ten sonra zaten yeniden olusturulur)
IF OBJECT_ID('Teslim')      IS NOT NULL DROP TABLE Teslim;
IF OBJECT_ID('Basvuru')     IS NOT NULL DROP TABLE Basvuru;
IF OBJECT_ID('BulunanEsya') IS NOT NULL DROP TABLE BulunanEsya;
IF OBJECT_ID('KayipIlani')  IS NOT NULL DROP TABLE KayipIlani;
IF OBJECT_ID('Raf')         IS NOT NULL DROP TABLE Raf;
IF OBJECT_ID('Depo')        IS NOT NULL DROP TABLE Depo;
GO

-- -----------------------------------------------------
-- 1) Depo
-- -----------------------------------------------------
CREATE TABLE Depo (
    DepoID            INT IDENTITY(1,1) CONSTRAINT PK_Depo PRIMARY KEY,
    DepoAdi           NVARCHAR(100) NOT NULL CONSTRAINT UQ_Depo_DepoAdi UNIQUE,
    KonumAciklama     NVARCHAR(200) NULL,
    AktifMi           BIT NOT NULL CONSTRAINT DF_Depo_AktifMi DEFAULT 1,
    SorumluPersonelID INT NOT NULL CONSTRAINT FK_Depo_Personel REFERENCES Personel(PersonelID),
    CONSTRAINT CK_Depo_DepoAdi CHECK (LEN(LTRIM(RTRIM(DepoAdi))) > 0)
);
GO

-- -----------------------------------------------------
-- 2) Raf (ayni depoda ayni dolap/raf tekrar edemez)
-- -----------------------------------------------------
CREATE TABLE Raf (
    RafID   INT IDENTITY(1,1) CONSTRAINT PK_Raf PRIMARY KEY,
    DepoID  INT NOT NULL CONSTRAINT FK_Raf_Depo REFERENCES Depo(DepoID),
    DolapNo NVARCHAR(10) NOT NULL,
    RafNo   NVARCHAR(10) NOT NULL,
    AktifMi BIT NOT NULL CONSTRAINT DF_Raf_AktifMi DEFAULT 1,
    CONSTRAINT UQ_Raf_Depo_Dolap_Raf UNIQUE (DepoID, DolapNo, RafNo),
    CONSTRAINT CK_Raf_DolapNo CHECK (LEN(LTRIM(RTRIM(DolapNo))) > 0),
    CONSTRAINT CK_Raf_RafNo   CHECK (LEN(LTRIM(RTRIM(RafNo))) > 0)
);
GO

-- -----------------------------------------------------
-- 3) KayipIlani
-- -----------------------------------------------------
CREATE TABLE KayipIlani (
    KayipIlaniID    INT IDENTITY(1,1) CONSTRAINT PK_KayipIlani PRIMARY KEY,
    KullaniciID     INT NOT NULL CONSTRAINT FK_KayipIlani_Kullanici REFERENCES Kullanici(KullaniciID),
    KategoriID      INT NOT NULL CONSTRAINT FK_KayipIlani_Kategori  REFERENCES Kategori(KategoriID),
    KayipKonumID    INT NOT NULL CONSTRAINT FK_KayipIlani_Konum     REFERENCES Konum(KonumID),
    Baslik          NVARCHAR(150) NOT NULL,
    Aciklama        NVARCHAR(500) NULL,
    GizliDetay      NVARCHAR(300) NULL,   -- sahiplik dogrulamasi icin
    KayipTarihi     DATE          NOT NULL,
    Durum           NVARCHAR(20)  NOT NULL CONSTRAINT DF_KayipIlani_Durum DEFAULT N'Acik',
    OlusturmaTarihi DATETIME2     NOT NULL CONSTRAINT DF_KayipIlani_Olusturma DEFAULT SYSDATETIME(),
    CONSTRAINT CK_KayipIlani_Durum  CHECK (Durum IN (N'Acik', N'Kapandi')),
    CONSTRAINT CK_KayipIlani_Baslik CHECK (LEN(LTRIM(RTRIM(Baslik))) > 0)
);
GO

-- -----------------------------------------------------
-- 4) BulunanEsya (rafa konmamissa RafID NULL)
-- -----------------------------------------------------
CREATE TABLE BulunanEsya (
    BulunanEsyaID        INT IDENTITY(1,1) CONSTRAINT PK_BulunanEsya PRIMARY KEY,
    KategoriID           INT NOT NULL CONSTRAINT FK_BulunanEsya_Kategori  REFERENCES Kategori(KategoriID),
    BulunduguKonumID     INT NOT NULL CONSTRAINT FK_BulunanEsya_Konum     REFERENCES Konum(KonumID),
    RafID                INT NULL     CONSTRAINT FK_BulunanEsya_Raf       REFERENCES Raf(RafID),
    TeslimAlanPersonelID INT NOT NULL CONSTRAINT FK_BulunanEsya_Personel  REFERENCES Personel(PersonelID),
    BulanKullaniciID     INT NULL     CONSTRAINT FK_BulunanEsya_Kullanici REFERENCES Kullanici(KullaniciID),
    Baslik               NVARCHAR(150) NOT NULL,
    Aciklama             NVARCHAR(500) NULL,
    GizliDetay           NVARCHAR(300) NULL,
    BulunmaTarihi        DATE          NOT NULL,
    Durum                NVARCHAR(20)  NOT NULL CONSTRAINT DF_BulunanEsya_Durum DEFAULT N'Depoda',
    KayitTarihi          DATETIME2     NOT NULL CONSTRAINT DF_BulunanEsya_Kayit DEFAULT SYSDATETIME(),
    CONSTRAINT CK_BulunanEsya_Durum  CHECK (Durum IN (N'Depoda', N'TeslimEdildi')),
    CONSTRAINT CK_BulunanEsya_Baslik CHECK (LEN(LTRIM(RTRIM(Baslik))) > 0)
);
GO

-- -----------------------------------------------------
-- 5) Index
-- -----------------------------------------------------
-- sp_EslesmeOner sorgusu (durum + kategori + konum + tarih) icin
CREATE INDEX IX_BulunanEsya_Eslesme ON BulunanEsya(Durum, KategoriID, BulunduguKonumID, BulunmaTarihi);
GO

-- -----------------------------------------------------
-- 6) Ornek veri
--    Gerektirir: Personel 1-2, Kullanici 1-3,
--                Kategori 1-5 (1 Elektronik, 2 Cuzdan/Kart, 3 Kitap/Kirtasiye, 4 Giyim, 5 Anahtar),
--                Konum 1-5 (1 BM Binasi, 2 Kutuphane, 3 Kantin, 4 Spor Salonu, 5 Amfi 3)
--    Saliha'nin Basvuru ornek verisiyle uyumludur:
--      Basvuru 1 -> Esya 1 / Ilan 1   (mavi telefon)
--      Basvuru 2 -> Esya 2            (siyah cuzdan)
--      Basvuru 3 -> Esya 3            (kulaklik kutusu)
--      Basvuru 4 -> Esya 4 / Ilan 2   (kedi figurlu anahtarlik; teslim edilmis, ilan kapanmis)
--      Basvuru 5 -> Esya 5            (gri defter)
-- -----------------------------------------------------
INSERT INTO Depo (DepoAdi, KonumAciklama, SorumluPersonelID) VALUES
    (N'Merkez Depo',      N'Bilgisayar Müh. Binası zemin kat, oda 003', 1),
    (N'Kütüphane Deposu', N'Kütüphane bodrum kat',                       2);

INSERT INTO Raf (DepoID, DolapNo, RafNo) VALUES
    (1, N'D1', N'R1'), (1, N'D1', N'R2'), (1, N'D2', N'R1'),
    (2, N'D1', N'R1'), (2, N'D1', N'R2'), (2, N'D2', N'R1');

INSERT INTO KayipIlani (KullaniciID, KategoriID, KayipKonumID, Baslik, Aciklama, GizliDetay, KayipTarihi, Durum) VALUES
    (1, 1, 2, N'Mavi kılıflı telefon',          N'Kütüphane 2. katta unutuldu',              N'Ekran kilidi desenli',                 '2026-12-10', N'Acik'),
    (1, 5, 1, N'Kedi figürlü anahtarlık',       N'Bilgisayar Müh. Binası''nda kayboldu',     N'Anahtarlığın üzerinde kedi figürü var', '2026-12-12', N'Kapandi'),
    (2, 3, 2, N'Veri Tabanı Sistemleri kitabı', N'Kütüphane girişinde bırakıldı',            N'İlk sayfada isim yazılı',              '2026-12-13', N'Acik'),
    (3, 4, 5, N'Gri kapüşonlu sweatshirt',      N'Amfi 3''te unutuldu',                      N'Cebinde bozuk para var',               '2026-12-08', N'Acik'),
    (2, 1, 4, N'Beyaz kablosuz kulaklık',       N'Spor salonu soyunma odasında kayboldu',    N'Kulaklık kutusunun içinde isim yazılı', '2026-12-14', N'Acik');

INSERT INTO BulunanEsya (KategoriID, BulunduguKonumID, RafID, TeslimAlanPersonelID, BulanKullaniciID,
                         Baslik, Aciklama, GizliDetay, BulunmaTarihi, Durum) VALUES
    (1, 2, 4,    1, 3,    N'Mavi kılıflı telefon',        N'Kütüphane 2. kat masasında bulundu', N'Ekran kilidi desenli',            '2026-12-10', N'Depoda'),
    (2, 3, 1,    1, NULL, N'Siyah cüzdan',                N'Kantinde bulundu',                   N'İçinde öğrenci kartı var',        '2026-12-12', N'Depoda'),
    (1, 4, NULL, 2, NULL, N'Kulaklık kutusu',             N'Spor salonu, henüz rafa konmadı',    N'Kutunun içinde isim yazılı',      '2026-12-15', N'Depoda'),
    (5, 1, 2,    1, NULL, N'Kedi figürlü anahtarlık',     N'Bilgisayar Müh. koridorunda',        N'Üzerinde kedi figürü var',        '2026-12-13', N'TeslimEdildi'),
    (3, 2, 5,    2, NULL, N'Gri defter',                  N'Kütüphane okuma salonunda',          N'İlk sayfada isim yazılı',         '2026-12-14', N'Depoda'),
    (3, 2, 6,    2, 1,    N'Veri Tabanı Sistemleri kitabı', N'Kütüphane girişinde bulundu',      N'İlk sayfada isim yazılı',         '2026-12-14', N'Depoda'),
    (4, 5, 3,    2, NULL, N'Gri sweatshirt',              N'Amfi 3 son sırada',                  N'Cepte bozuk para',                '2026-12-09', N'Depoda'),
    (1, 2, 4,    1, NULL, N'Siyah akıllı telefon',        N'Kütüphane girişinde bulundu',        N'Ekran koruyucu kırık',            '2026-12-15', N'Depoda');
GO

-- Kontrol
SELECT * FROM Depo;
SELECT * FROM Raf;
SELECT * FROM KayipIlani;
SELECT * FROM BulunanEsya;
