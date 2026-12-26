-- =====================================================
-- Sorgular, View'lar, Function, Index karsilastirmasi (Saliha)
-- Moduller: Basvuru ve Teslim
-- Her bolumu AYRI AYRI sec (mavi olsun) ve F5 ile calistir.
-- Gerektirir: 01, 00/01b, 01c dosyalari ve 02_sp_TeslimEt.sql
-- =====================================================

-- =====================================================
-- BOLUM 1: CRUD
-- =====================================================
USE KayipEsyaBurosu;
GO


-- 1.1 INSERT: yeni basvuru
INSERT INTO Basvuru (KullaniciID, BulunanEsyaID, Aciklama)
VALUES (3, 2, N'Cuzdanin icinde mavi bir kart var.');

-- 1.2 SELECT: basvurulari listele (en yeni once)
SELECT BasvuruID, KullaniciID, BulunanEsyaID, Durum, OlusturmaTarihi
FROM Basvuru
ORDER BY OlusturmaTarihi DESC;

-- 1.3 UPDATE: son eklenen basvurunun aciklamasini guncelle
UPDATE Basvuru
SET Aciklama = N'Cuzdanin icinde mavi bir kart ve 50 TL var.'
WHERE BasvuruID = (SELECT MAX(BasvuruID) FROM Basvuru);

-- 1.4 DELETE: sadece Beklemede olan basvuru silinebilir
DELETE FROM Basvuru
WHERE BasvuruID = (SELECT MAX(BasvuruID) FROM Basvuru)
  AND Durum = N'Beklemede';
-- Teslim edilmis veya onaylanmis basvuru bu kosulla silinmez (0 satir etkilenir).
GO

-- =====================================================
-- BOLUM 2: JOIN'li sorgu
-- Basvuru + Kullanici + BulunanEsya + Personel (inceleyen) + Teslim
-- =====================================================
SELECT b.BasvuruID,
       k.Ad + N' ' + k.Soyad          AS BasvuranKisi,
       e.Baslik                       AS Esya,
       b.Durum,
       p.Ad + N' ' + p.Soyad          AS IncelemeyenPersonel,
       t.TeslimTarihi
FROM Basvuru b
JOIN Kullanici    k ON k.KullaniciID    = b.KullaniciID
JOIN BulunanEsya  e ON e.BulunanEsyaID  = b.BulunanEsyaID
LEFT JOIN Personel p ON p.PersonelID    = b.IncelemeyenPersonelID
LEFT JOIN Teslim   t ON t.BasvuruID     = b.BasvuruID
ORDER BY b.BasvuruID;

-- Esra'nin BulunanEsya tablosunda KategoriID gelince su iki satiri ekleyebilirsin:
--   JOIN Kategori kt ON kt.KategoriID = e.KategoriID   (FROM kismina)
--   kt.KategoriAdi AS Kategori                         (SELECT kismina)
GO

-- =====================================================
-- BOLUM 3: Subquery
-- =====================================================

-- 3.1 Ortalamadan fazla basvuru yapan kullanicilar
SELECT k.KullaniciID, k.Ad, k.Soyad, COUNT(*) AS BasvuruSayisi
FROM Kullanici k
JOIN Basvuru b ON b.KullaniciID = k.KullaniciID
GROUP BY k.KullaniciID, k.Ad, k.Soyad
HAVING COUNT(*) > (
    SELECT AVG(CAST(Sayi AS FLOAT))
    FROM (SELECT COUNT(*) AS Sayi FROM Basvuru GROUP BY KullaniciID) AS x
);

-- 3.2 Henuz teslim kaydi olmayan basvurular (NOT EXISTS)
SELECT b.BasvuruID, b.KullaniciID, b.BulunanEsyaID, b.Durum
FROM Basvuru b
WHERE NOT EXISTS (SELECT 1 FROM Teslim t WHERE t.BasvuruID = b.BasvuruID);
GO

-- =====================================================
-- BOLUM 4: Function  (view'dan once olusmali)
-- Basvurudan teslime gecen gun sayisi; teslim edilmediyse NULL
-- =====================================================
CREATE OR ALTER FUNCTION dbo.fn_TeslimSuresi (@BasvuruID INT)
RETURNS INT
AS
BEGIN
    DECLARE @Gun INT;
    SELECT @Gun = DATEDIFF(DAY, b.OlusturmaTarihi, t.TeslimTarihi)
    FROM Basvuru b
    JOIN Teslim t ON t.BasvuruID = b.BasvuruID
    WHERE b.BasvuruID = @BasvuruID;
    RETURN @Gun;
END;
GO

-- =====================================================
-- BOLUM 5: View'lar
-- =====================================================
CREATE OR ALTER VIEW vw_BekleyenBasvurular
AS
SELECT b.BasvuruID,
       k.Ad + N' ' + k.Soyad AS BasvuranKisi,
       k.Eposta,
       e.Baslik              AS Esya,
       b.Aciklama,
       b.OlusturmaTarihi,
       DATEDIFF(DAY, b.OlusturmaTarihi, SYSDATETIME()) AS BeklemeGunu
FROM Basvuru b
JOIN Kullanici   k ON k.KullaniciID   = b.KullaniciID
JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
WHERE b.Durum = N'Beklemede';
GO

CREATE OR ALTER VIEW vw_TeslimRaporu
AS
SELECT t.TeslimID,
       t.TeslimTarihi,
       k.Ad + N' ' + k.Soyad  AS TeslimAlan,
       e.Baslik               AS Esya,
       p.Ad + N' ' + p.Soyad  AS TeslimEdenPersonel,
       dbo.fn_TeslimSuresi(t.BasvuruID) AS TeslimSuresiGun
FROM Teslim t
JOIN Basvuru     b ON b.BasvuruID     = t.BasvuruID
JOIN Kullanici   k ON k.KullaniciID   = b.KullaniciID
JOIN BulunanEsya e ON e.BulunanEsyaID = b.BulunanEsyaID
JOIN Personel    p ON p.PersonelID    = t.TeslimEdenPersonelID;
GO

-- BOLUM 6: View ve function'lari dene
-- =====================================================
SELECT * FROM vw_BekleyenBasvurular;

-- Function'in 0'dan farkli deger gostermesi icin DEMO: 4 numarali basvuruyu 3 gun geriye al
UPDATE Basvuru SET OlusturmaTarihi = DATEADD(DAY, -3, OlusturmaTarihi) WHERE BasvuruID = 4;

SELECT dbo.fn_TeslimSuresi(4) AS TeslimSuresiGun;   -- 3 beklenir
SELECT dbo.fn_TeslimSuresi(5) AS TeslimEdilmemis;   -- NULL beklenir

SELECT * FROM vw_TeslimRaporu;
GO

-- =====================================================
-- BOLUM 7: Index karsilastirmasi
-- Basvuru tablosu kucuk oldugu icin 50.000 satirlik GECICI kopya uzerinde denenir.
-- Sonuclar "Messages" sekmesinde gorunur (logical reads).

-- =====================================================
IF OBJECT_ID('BasvuruTest') IS NOT NULL DROP TABLE BasvuruTest;
GO

CREATE TABLE BasvuruTest (
    BasvuruID   INT IDENTITY(1,1) PRIMARY KEY,
    KullaniciID INT           NOT NULL,
    Durum       NVARCHAR(20)  NOT NULL,
    Aciklama    NVARCHAR(200) NOT NULL DEFAULT N'ornek aciklama metni ornek aciklama metni'
);
GO

-- 50.000 satir (sayac ile; rastgele kullanmiyoruz)
WITH n AS (
    SELECT TOP (50000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO BasvuruTest (KullaniciID, Durum)
SELECT i % 997 + 1,
       CHOOSE(i % 4 + 1, N'Beklemede', N'Onaylandi', N'Reddedildi', N'TeslimEdildi')
FROM n;
GO

-- Kontrol: 50000 donmeli
SELECT COUNT(*) AS SatirSayisi FROM BasvuruTest;
GO

SET STATISTICS IO ON;

-- 1) INDEX'SIZ: tum tabloyu tarar
SELECT BasvuruID, KullaniciID, Durum
FROM BasvuruTest
WHERE Durum = N'Beklemede' AND KullaniciID = 42;
GO

-- 2) INDEX olustur
CREATE INDEX IX_BasvuruTest_Durum_Kullanici ON BasvuruTest(Durum, KullaniciID);
GO

-- 3) INDEX'LI: ayni sorgu
SET STATISTICS IO ON;
SELECT BasvuruID, KullaniciID, Durum
FROM BasvuruTest
WHERE Durum = N'Beklemede' AND KullaniciID = 42;
GO

SET STATISTICS IO OFF;
GO

-- 4) Temizlik (ekran goruntulerini aldiktan SONRA calistir)
-- DROP TABLE BasvuruTest;
