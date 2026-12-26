-- =====================================================
-- Kayip Esya Burosu - Tablolar (Ilayda)
-- Kullanici, Personel, Kategori, Konum, IslemLog
-- SQL Server (T-SQL)
--
-- Calistirma sirasi: 01_tables_ilayda -> 01_tables_esra -> 01_tables_saliha
-- Diger tablolar bunlara FK verdigi icin ilk bu dosya calistirilir.
--
-- Ornek veri ID'leri Esra ve Saliha'nin ornek verisiyle uyumludur:
--   Personel 1-2 aktif, Kullanici 1-3,
--   Kategori 1 Elektronik, 2 Cuzdan/Kart, 3 Kitap/Kirtasiye, 4 Giyim, 5 Anahtar
--   Konum    1 BM Binasi, 2 Kutuphane, 3 Kantin, 4 Spor Salonu, 5 Amfi 3
-- =====================================================
USE KayipEsyaBurosu;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;   -- filtreli index icin gerekli
GO

-- Tekrar calistirmak icin: once bana bagli tablolar silinir
-- (Esra ve Saliha'nin dosyalari bundan sonra zaten yeniden olusturur)
IF OBJECT_ID('Teslim')      IS NOT NULL DROP TABLE Teslim;
IF OBJECT_ID('Basvuru')     IS NOT NULL DROP TABLE Basvuru;
IF OBJECT_ID('BulunanEsya') IS NOT NULL DROP TABLE BulunanEsya;
IF OBJECT_ID('KayipIlani')  IS NOT NULL DROP TABLE KayipIlani;
IF OBJECT_ID('Raf')         IS NOT NULL DROP TABLE Raf;
IF OBJECT_ID('Depo')        IS NOT NULL DROP TABLE Depo;
IF OBJECT_ID('IslemLog')    IS NOT NULL DROP TABLE IslemLog;
IF OBJECT_ID('Kategori')    IS NOT NULL DROP TABLE Kategori;
IF OBJECT_ID('Konum')       IS NOT NULL DROP TABLE Konum;
IF OBJECT_ID('Personel')    IS NOT NULL DROP TABLE Personel;
IF OBJECT_ID('Kullanici')   IS NOT NULL DROP TABLE Kullanici;
GO

-- -----------------------------------------------------
-- 1) Kullanici (esyayi kaybeden, bulan veya basvuru yapan kisi)
-- -----------------------------------------------------
CREATE TABLE Kullanici (
    KullaniciID INT IDENTITY(1,1) CONSTRAINT PK_Kullanici PRIMARY KEY,
    TcNo        CHAR(11)      NOT NULL CONSTRAINT UQ_Kullanici_TcNo UNIQUE,
    OkulNo      VARCHAR(15)   NULL,      -- ogrenci degilse bos olabilir
    Ad          NVARCHAR(50)  NOT NULL,
    Soyad       NVARCHAR(50)  NOT NULL,
    Eposta      NVARCHAR(100) NOT NULL CONSTRAINT UQ_Kullanici_Eposta UNIQUE,
    Rol         NVARCHAR(20)  NOT NULL CONSTRAINT DF_Kullanici_Rol DEFAULT N'Ogrenci',
    CONSTRAINT CK_Kullanici_TcNo   CHECK (LEN(TcNo) = 11 AND TcNo NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_Kullanici_Ad     CHECK (LEN(LTRIM(RTRIM(Ad))) > 0),     -- sadece bosluk olamaz
    CONSTRAINT CK_Kullanici_Soyad  CHECK (LEN(LTRIM(RTRIM(Soyad))) > 0),
    CONSTRAINT CK_Kullanici_OkulNoBos CHECK (OkulNo IS NULL OR LEN(LTRIM(RTRIM(OkulNo))) > 0),
    CONSTRAINT CK_Kullanici_Eposta CHECK (Eposta LIKE N'%_@_%._%'),
    CONSTRAINT CK_Kullanici_Rol    CHECK (Rol IN (N'Ogrenci', N'Akademisyen', N'Idari')),
    CONSTRAINT CK_Kullanici_OkulNo CHECK (Rol <> N'Ogrenci' OR OkulNo IS NOT NULL)  -- ogrenciyse zorunlu
);
GO
-- OkulNo bos olabildigi icin UNIQUE yerine filtreli index (UNIQUE sadece bir NULL'a izin veriyor)
CREATE UNIQUE INDEX UX_Kullanici_OkulNo ON Kullanici(OkulNo) WHERE OkulNo IS NOT NULL;
GO

-- -----------------------------------------------------
-- 2) Personel (buro calisanlari)
-- -----------------------------------------------------
CREATE TABLE Personel (
    PersonelID     INT IDENTITY(1,1) CONSTRAINT PK_Personel PRIMARY KEY,
    TcNo           CHAR(11)     NOT NULL CONSTRAINT UQ_Personel_TcNo UNIQUE,
    Ad             NVARCHAR(50) NOT NULL,
    Soyad          NVARCHAR(50) NOT NULL,
    MesaiBaslangic TIME(0)      NOT NULL,
    MesaiBitis     TIME(0)      NOT NULL,
    AktifMi        BIT          NOT NULL CONSTRAINT DF_Personel_AktifMi DEFAULT 1,
    CONSTRAINT CK_Personel_TcNo  CHECK (LEN(TcNo) = 11 AND TcNo NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_Personel_Ad    CHECK (LEN(LTRIM(RTRIM(Ad))) > 0),       -- sadece bosluk olamaz
    CONSTRAINT CK_Personel_Soyad CHECK (LEN(LTRIM(RTRIM(Soyad))) > 0),
    CONSTRAINT CK_Personel_Mesai CHECK (MesaiBitis > MesaiBaslangic)
);
GO

-- -----------------------------------------------------
-- 3) Kategori (kendi kendine FK: Elektronik > Telefon gibi)
-- -----------------------------------------------------
CREATE TABLE Kategori (
    KategoriID    INT IDENTITY(1,1) CONSTRAINT PK_Kategori PRIMARY KEY,
    KategoriAdi   NVARCHAR(50) NOT NULL CONSTRAINT UQ_Kategori_Adi UNIQUE,
    UstKategoriID INT NULL CONSTRAINT FK_Kategori_UstKategori REFERENCES Kategori(KategoriID),  -- NULL = ana kategori
    CONSTRAINT CK_Kategori_Adi       CHECK (LEN(LTRIM(RTRIM(KategoriAdi))) > 0),   -- sadece bosluk olamaz
    CONSTRAINT CK_Kategori_KendiUstu CHECK (UstKategoriID IS NULL OR UstKategoriID <> KategoriID)
);
GO

-- -----------------------------------------------------
-- 4) Konum (kampusteki yerler)
-- -----------------------------------------------------
CREATE TABLE Konum (
    KonumID INT IDENTITY(1,1) CONSTRAINT PK_Konum PRIMARY KEY,
    YerAdi  NVARCHAR(100) NOT NULL,
    BinaAdi NVARCHAR(100) NOT NULL,
    CONSTRAINT UQ_Konum_BinaYer UNIQUE (BinaAdi, YerAdi),
    CONSTRAINT CK_Konum_YerAdi  CHECK (LEN(LTRIM(RTRIM(YerAdi))) > 0),     -- sadece bosluk olamaz
    CONSTRAINT CK_Konum_BinaAdi CHECK (LEN(LTRIM(RTRIM(BinaAdi))) > 0)
);
GO

-- -----------------------------------------------------
-- 5) IslemLog (trigger'lar doldurur, bkz. 02_triggers_ilayda.sql)
--    Kayit silinse de log kalsin diye FK yok.
-- -----------------------------------------------------
CREATE TABLE IslemLog (
    IslemLogID  INT IDENTITY(1,1) CONSTRAINT PK_IslemLog PRIMARY KEY,
    TabloAdi    NVARCHAR(50)  NOT NULL,
    KayitID     INT           NOT NULL,
    EskiDurum   NVARCHAR(30)  NULL,
    YeniDurum   NVARCHAR(30)  NULL,      -- NULL = kayit silindi
    IslemTarihi DATETIME2(0)  NOT NULL CONSTRAINT DF_IslemLog_Tarih DEFAULT SYSDATETIME(),
    IslemYapan  NVARCHAR(128) NOT NULL CONSTRAINT DF_IslemLog_Yapan DEFAULT SUSER_SNAME()
);
GO

-- -----------------------------------------------------
-- 6) Ornek veri (TC numaralari uydurma)
-- -----------------------------------------------------
INSERT INTO Kullanici (TcNo, OkulNo, Ad, Soyad, Eposta, Rol) VALUES
    ('10000000146', '220201001', N'Ayşe',   N'Yılmaz', N'ayse.yilmaz@ogr.kampus.edu.tr',  N'Ogrenci'),      -- 1
    ('10000000278', '220201002', N'Mehmet', N'Kaya',   N'mehmet.kaya@ogr.kampus.edu.tr',  N'Ogrenci'),      -- 2
    ('10000000310', '210205017', N'Zeynep', N'Demir',  N'zeynep.demir@ogr.kampus.edu.tr', N'Ogrenci'),      -- 3
    ('10000000452', '230203044', N'Emre',   N'Şahin',  N'emre.sahin@ogr.kampus.edu.tr',   N'Ogrenci'),      -- 4
    ('10000000616', NULL,        N'Hakan',  N'Öztürk', N'hakan.ozturk@kampus.edu.tr',     N'Akademisyen'),  -- 5
    ('10000000870', NULL,        N'Murat',  N'Koç',    N'murat.koc@kampus.edu.tr',        N'Idari');        -- 6

INSERT INTO Personel (TcNo, Ad, Soyad, MesaiBaslangic, MesaiBitis, AktifMi) VALUES
    ('20000000118', N'Fatma', N'Aydın',  '08:00', '16:00', 1),   -- 1
    ('20000000240', N'Ali',   N'Yıldız', '09:00', '17:00', 1),   -- 2
    ('20000000372', N'Gül',   N'Polat',  '12:00', '20:00', 1),   -- 3
    ('20000000404', N'Kemal', N'Erdem',  '08:30', '16:30', 0);   -- 4 (ayrilmis personel)

-- Once ana kategoriler (1-5), sonra alt kategoriler
INSERT INTO Kategori (KategoriAdi, UstKategoriID) VALUES
    (N'Elektronik',        NULL),   -- 1
    (N'Cüzdan / Kart',     NULL),   -- 2
    (N'Kitap / Kırtasiye', NULL),   -- 3
    (N'Giyim',             NULL),   -- 4
    (N'Anahtar',           NULL);   -- 5

INSERT INTO Kategori (KategoriAdi, UstKategoriID) VALUES
    (N'Telefon',       1),   -- 6
    (N'Kulaklık',      1),   -- 7
    (N'Laptop',        1),   -- 8
    (N'Öğrenci Kartı', 2),   -- 9
    (N'Mont / Ceket',  4);   -- 10

INSERT INTO Konum (BinaAdi, YerAdi) VALUES
    (N'Bilgisayar Mühendisliği Binası', N'Zemin kat koridor'),     -- 1
    (N'Merkezi Kütüphane',              N'2. kat çalışma salonu'), -- 2
    (N'Öğrenci Merkezi',                N'Kantin'),                -- 3
    (N'Spor Kompleksi',                 N'Spor salonu'),           -- 4
    (N'Amfi Binası',                    N'Amfi 3'),                -- 5
    (N'Bilgisayar Mühendisliği Binası', N'Lab 204'),               -- 6
    (N'Kampüs Girişi',                  N'Ring durağı');           -- 7
GO

-- Kontrol
SELECT * FROM Kullanici;
SELECT * FROM Personel;
SELECT * FROM Kategori;
SELECT * FROM Konum;
GO

/*
NORMALIZASYON (ayrintisi: esra_web/docs/normalizasyon_notlari_ilayda.md)
1NF: Butun sutunlar atomik, tekrar eden grup yok (Ad ve Soyad ayri).
2NF: PK'ler tek sutun (IDENTITY), bu yuzden kismi bagimlilik yok.
3NF: Gecisli bagimlilik yok.
 - Kategoride ust kategorinin adi tekrar yazilmiyor, sadece UstKategoriID var.
 - Yer bilgisi Konum tablosunda; ilan ve esya tablolari sadece KonumID tutuyor.
 - Personel ile Kullanici ayri, yoksa kullanicilarda mesai sutunlari bos kalirdi.
Aday anahtarlar: TcNo, Eposta, OkulNo (UNIQUE).
*/
