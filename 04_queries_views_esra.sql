-- =====================================================
-- Modul sorgulari (CRUD, JOIN'li sorgular) ve view'lar (Esra)
-- Depo, Raf, KayipIlani, BulunanEsya
-- Calistirma: tum 01 ve 02 dosyalarindan sonra
-- =====================================================
USE KayipEsyaBurosu;
GO

-- ------------------------- VIEW'LAR -------------------------

CREATE OR ALTER VIEW vw_KayipIlaniDetay AS
SELECT i.KayipIlaniID, i.Baslik, i.Aciklama, i.GizliDetay, i.KayipTarihi, i.OlusturmaTarihi, i.Durum,
       i.KullaniciID, u.Ad + N' ' + u.Soyad AS KullaniciAdSoyad,
       i.KategoriID,  k.KategoriAdi,
       i.KayipKonumID, ko.BinaAdi + N' - ' + ko.YerAdi AS KonumAdi
FROM KayipIlani i
JOIN Kullanici u ON u.KullaniciID = i.KullaniciID
JOIN Kategori  k ON k.KategoriID  = i.KategoriID
JOIN Konum    ko ON ko.KonumID    = i.KayipKonumID;
GO

CREATE OR ALTER VIEW vw_BulunanEsyaDetay AS
SELECT b.BulunanEsyaID, b.Baslik, b.Aciklama, b.GizliDetay, b.BulunmaTarihi, b.KayitTarihi, b.Durum,
       b.KategoriID, k.KategoriAdi,
       b.BulunduguKonumID, ko.BinaAdi + N' - ' + ko.YerAdi AS KonumAdi,
       b.RafID, r.DolapNo, r.RafNo, r.DepoID, d.DepoAdi,
       b.TeslimAlanPersonelID, p.Ad + N' ' + p.Soyad AS PersonelAdSoyad,
       b.BulanKullaniciID, u.Ad + N' ' + u.Soyad AS BulanKullaniciAdSoyad
FROM BulunanEsya b
JOIN Kategori k  ON k.KategoriID = b.KategoriID
JOIN Konum    ko ON ko.KonumID   = b.BulunduguKonumID
JOIN Personel p  ON p.PersonelID = b.TeslimAlanPersonelID
LEFT JOIN Raf  r ON r.RafID      = b.RafID               -- rafsiz esyalar da gelsin
LEFT JOIN Depo d ON d.DepoID     = r.DepoID
LEFT JOIN Kullanici u ON u.KullaniciID = b.BulanKullaniciID;  -- bulan kisi olmayabilir
GO

CREATE OR ALTER VIEW vw_DepoDoluluk AS
SELECT d.DepoID, d.DepoAdi, d.KonumAciklama, d.AktifMi, d.SorumluPersonelID,
       p.Ad + N' ' + p.Soyad AS SorumluAdSoyad,
       COUNT(DISTINCT r.RafID) AS RafSayisi,
       COUNT(b.BulunanEsyaID)  AS EsyaSayisi
FROM Depo d
JOIN Personel p ON p.PersonelID = d.SorumluPersonelID
LEFT JOIN Raf r ON r.DepoID = d.DepoID
LEFT JOIN BulunanEsya b ON b.RafID = r.RafID AND b.Durum = N'Depoda'
GROUP BY d.DepoID, d.DepoAdi, d.KonumAciklama, d.AktifMi, d.SorumluPersonelID, p.Ad, p.Soyad;
GO

-- ------------------------- JOIN'LI SORGULAR -------------------------

-- 1) Acik ilanlarin kategoriye gore sayisi
SELECT KategoriAdi, COUNT(*) AS AcikIlanSayisi
FROM vw_KayipIlaniDetay
WHERE Durum = N'Acik'
GROUP BY KategoriAdi
ORDER BY AcikIlanSayisi DESC;

-- 2) Depoda bekleyen esyalar ve bulunduklari raf
SELECT b.BulunanEsyaID, b.Baslik, d.DepoAdi, r.DolapNo, r.RafNo
FROM BulunanEsya b
JOIN Raf r  ON r.RafID  = b.RafID
JOIN Depo d ON d.DepoID = r.DepoID
WHERE b.Durum = N'Depoda'
ORDER BY d.DepoAdi, r.DolapNo, r.RafNo;

-- 3) Bos raflar
SELECT d.DepoAdi, r.DolapNo, r.RafNo
FROM Raf r
JOIN Depo d ON d.DepoID = r.DepoID
LEFT JOIN BulunanEsya b ON b.RafID = r.RafID AND b.Durum = N'Depoda'
WHERE b.BulunanEsyaID IS NULL;

-- 4) Henuz rafa yerlestirilmemis ve hala depoda olan esyalar
SELECT BulunanEsyaID, Baslik, BulunmaTarihi
FROM BulunanEsya
WHERE RafID IS NULL AND Durum = N'Depoda';

-- 5) Depo sorumlusuna gore depodaki esya sayisi (ayni ad-soyad karismasin diye ID ile gruplanir)
SELECT SorumluPersonelID, SorumluAdSoyad, SUM(EsyaSayisi) AS DepodakiEsya
FROM vw_DepoDoluluk
GROUP BY SorumluPersonelID, SorumluAdSoyad;
GO

-- 6) Saliha'nin Basvuru tablosuyla: esya basina bekleyen basvuru sayisi
-- Not: Basvuru.Durum degerinin Saliha'nin CHECK kisitiyla ('Beklemede') ayni oldugundan emin olun.
IF OBJECT_ID('Basvuru', 'U') IS NOT NULL
    EXEC sp_executesql N'
        SELECT e.BulunanEsyaID, e.Baslik, COUNT(bv.BasvuruID) AS BekleyenBasvuru
        FROM BulunanEsya e
        LEFT JOIN Basvuru bv ON bv.BulunanEsyaID = e.BulunanEsyaID AND bv.Durum = N''Beklemede''
        GROUP BY e.BulunanEsyaID, e.Baslik
        ORDER BY e.BulunanEsyaID;';
ELSE
    PRINT N'Bilgi: Basvuru tablosu henuz olusturulmadigi icin Sorgu 6 atlandi.';
GO

-- ------------------------- CRUD ORNEKLERI (test satiri ekler ve siler) -------------------------
-- Not: Tum dosyayi tekrar calistirmak IDENTITY degerlerinde bosluk birakir (normaldir).

-- Depo
INSERT INTO Depo (DepoAdi, KonumAciklama, SorumluPersonelID) VALUES (N'Test Depo', N'Deneme', 1);   -- CREATE
SELECT * FROM Depo WHERE DepoAdi = N'Test Depo';                                                  -- READ
UPDATE Depo SET AktifMi = 0 WHERE DepoAdi = N'Test Depo';                                         -- UPDATE
DELETE FROM Depo WHERE DepoAdi = N'Test Depo';                                                    -- DELETE

-- Raf
INSERT INTO Raf (DepoID, DolapNo, RafNo, AktifMi) VALUES (1, N'D9', N'R9', 1);                    -- CREATE
SELECT * FROM Raf WHERE DepoID = 1 AND DolapNo = N'D9' AND RafNo = N'R9';                         -- READ
UPDATE Raf SET AktifMi = 0 WHERE DepoID = 1 AND DolapNo = N'D9' AND RafNo = N'R9';                -- UPDATE
DELETE FROM Raf WHERE DepoID = 1 AND DolapNo = N'D9' AND RafNo = N'R9';                           -- DELETE

-- Kayip ilani
INSERT INTO KayipIlani (KullaniciID, KategoriID, KayipKonumID, Baslik, KayipTarihi)
VALUES (1, 4, 3, N'Test ilani', '2026-12-16');                                                    -- CREATE
SELECT * FROM vw_KayipIlaniDetay WHERE Baslik = N'Test ilani';                                    -- READ
UPDATE KayipIlani SET Aciklama = N'Aciklama eklendi' WHERE Baslik = N'Test ilani';                -- UPDATE
DELETE FROM KayipIlani WHERE Baslik = N'Test ilani';                                              -- DELETE

-- Bulunan esya
INSERT INTO BulunanEsya (KategoriID, BulunduguKonumID, TeslimAlanPersonelID, Baslik, BulunmaTarihi)
VALUES (4, 3, 1, N'Test esyasi', '2026-12-16');                                                   -- CREATE
SELECT * FROM vw_BulunanEsyaDetay WHERE Baslik = N'Test esyasi';                                  -- READ
UPDATE BulunanEsya SET RafID = 1 WHERE Baslik = N'Test esyasi';                                   -- UPDATE
DELETE FROM BulunanEsya WHERE Baslik = N'Test esyasi';                                            -- DELETE
GO
