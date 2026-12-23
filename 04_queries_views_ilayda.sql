-- =====================================================
-- Modul sorgulari (CRUD, JOIN'li sorgular) ve view'lar (Ilayda)
-- Kullanici, Personel, Kategori, Konum, IslemLog
-- Calistirma: tum 01, 02 dosyalarindan sonra
-- =====================================================
USE KayipEsyaBurosu;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ------------------------- VIEW'LAR (API bunlari kullanir) -------------------------

-- Kategori + ust kategorisi (self join)
CREATE OR ALTER VIEW vw_KategoriHiyerarsi AS
SELECT k.KategoriID, k.KategoriAdi,
       u.KategoriID  AS UstKategoriID,
       u.KategoriAdi AS UstKategoriAdi,
       COALESCE(u.KategoriAdi + N' > ', N'') + k.KategoriAdi AS TamYol
FROM Kategori k
LEFT JOIN Kategori u ON u.KategoriID = k.UstKategoriID;   -- ana kategorilerin ustu yok
GO

-- Kullanici basina ilan, buldugu esya ve basvuru sayisi
CREATE OR ALTER VIEW vw_KullaniciOzet AS
SELECT u.KullaniciID, u.TcNo, u.OkulNo, u.Ad, u.Soyad,
       u.Ad + N' ' + u.Soyad AS AdSoyad, u.Eposta, u.Rol,
       (SELECT COUNT(*) FROM KayipIlani  i WHERE i.KullaniciID      = u.KullaniciID) AS IlanSayisi,
       (SELECT COUNT(*) FROM BulunanEsya b WHERE b.BulanKullaniciID = u.KullaniciID) AS BulduguEsyaSayisi,
       (SELECT COUNT(*) FROM Basvuru     v WHERE v.KullaniciID      = u.KullaniciID) AS BasvuruSayisi
FROM Kullanici u;
GO

-- Personelin is yuku (diyagramdaki 4 iliski: sorumludur, teslim alir, inceler, teslim eder)
CREATE OR ALTER VIEW vw_PersonelIsYuku AS
SELECT p.PersonelID, p.TcNo, p.Ad, p.Soyad, p.Ad + N' ' + p.Soyad AS AdSoyad,
       CONVERT(CHAR(5), p.MesaiBaslangic, 108) AS MesaiBaslangic,
       CONVERT(CHAR(5), p.MesaiBitis, 108)     AS MesaiBitis,
       p.AktifMi,
       (SELECT COUNT(*) FROM Depo        d WHERE d.SorumluPersonelID     = p.PersonelID) AS SorumluDepoSayisi,
       (SELECT COUNT(*) FROM BulunanEsya b WHERE b.TeslimAlanPersonelID  = p.PersonelID) AS TeslimAldigiEsya,
       (SELECT COUNT(*) FROM Basvuru     v WHERE v.IncelemeyenPersonelID = p.PersonelID) AS InceledigiBasvuru,
       (SELECT COUNT(*) FROM Teslim      t WHERE t.TeslimEdenPersonelID  = p.PersonelID) AS TeslimEttigiEsya
FROM Personel p;
GO

-- Konum basina kayip ilan ve bulunan esya sayisi
CREATE OR ALTER VIEW vw_KonumIstatistik AS
SELECT k.KonumID, k.BinaAdi, k.YerAdi,
       k.BinaAdi + N' - ' + k.YerAdi AS KonumAdi,
       (SELECT COUNT(*) FROM KayipIlani  i WHERE i.KayipKonumID     = k.KonumID) AS KayipIlanSayisi,
       (SELECT COUNT(*) FROM BulunanEsya b WHERE b.BulunduguKonumID = k.KonumID) AS BulunanEsyaSayisi
FROM Konum k;
GO

-- Log + esya adi ve kategorisi (silinen esyanin logu da gorunsun diye LEFT JOIN)
CREATE OR ALTER VIEW vw_IslemLogDetay AS
SELECT l.IslemLogID, l.IslemTarihi, l.TabloAdi, l.KayitID,
       b.Baslik AS EsyaBaslik, k.KategoriAdi,
       l.EskiDurum, l.YeniDurum,
       CASE WHEN l.YeniDurum IS NULL THEN N'Silindi' ELSE N'Durum değişti' END AS IslemTuru,
       l.IslemYapan
FROM IslemLog l
LEFT JOIN BulunanEsya b ON l.TabloAdi = 'BulunanEsya' AND b.BulunanEsyaID = l.KayitID
LEFT JOIN Kategori    k ON k.KategoriID = b.KategoriID;
GO

-- ------------------------- JOIN'LI SORGULAR -------------------------

-- 1) Ana kategoriye gore bulunan esya sayisi (self join + GROUP BY)
SELECT COALESCE(ust.KategoriAdi, k.KategoriAdi) AS AnaKategori,
       COUNT(b.BulunanEsyaID)                   AS EsyaSayisi
FROM Kategori k
LEFT JOIN Kategori    ust ON ust.KategoriID = k.UstKategoriID
LEFT JOIN BulunanEsya b   ON b.KategoriID   = k.KategoriID
GROUP BY COALESCE(ust.KategoriAdi, k.KategoriAdi)
ORDER BY EsyaSayisi DESC;

-- 2) En cok esya kaybolan / bulunan yerler
SELECT TOP 3 KonumAdi, KayipIlanSayisi, BulunanEsyaSayisi
FROM vw_KonumIstatistik
ORDER BY KayipIlanSayisi + BulunanEsyaSayisi DESC;

-- 3) Hic ilan acmamis ve basvuru yapmamis kullanicilar (NOT EXISTS)
SELECT u.KullaniciID, u.Ad, u.Soyad
FROM Kullanici u
WHERE NOT EXISTS (SELECT 1 FROM KayipIlani i WHERE i.KullaniciID = u.KullaniciID)
  AND NOT EXISTS (SELECT 1 FROM Basvuru    v WHERE v.KullaniciID = u.KullaniciID);

-- 4) Su an mesaide olan aktif personel
SELECT PersonelID, Ad, Soyad, MesaiBaslangic, MesaiBitis
FROM Personel
WHERE AktifMi = 1
  AND CAST(SYSDATETIME() AS TIME) BETWEEN MesaiBaslangic AND MesaiBitis;

-- 5) Bir esyanin durum gecmisi (log)
SELECT IslemTarihi, IslemTuru, EskiDurum, YeniDurum, IslemYapan
FROM vw_IslemLogDetay
WHERE TabloAdi = 'BulunanEsya' AND KayitID = 1
ORDER BY IslemLogID;

-- 6) View kontrolleri
SELECT * FROM vw_KategoriHiyerarsi ORDER BY TamYol;
SELECT * FROM vw_KullaniciOzet     ORDER BY KullaniciID;
SELECT * FROM vw_PersonelIsYuku    ORDER BY PersonelID;
GO

-- ------------------------- CRUD ORNEKLERI (test satiri ekler ve siler) -------------------------

-- Kullanici
INSERT INTO Kullanici (TcNo, OkulNo, Ad, Soyad, Eposta, Rol)
VALUES ('10000000902', '240201099', N'Deniz', N'Aksoy', N'deniz.aksoy@ogr.kampus.edu.tr', N'Ogrenci');   -- CREATE
SELECT * FROM Kullanici WHERE TcNo = '10000000902';                                                     -- READ
UPDATE Kullanici SET Eposta = N'deniz.aksoy2@ogr.kampus.edu.tr' WHERE TcNo = '10000000902';             -- UPDATE
DELETE FROM Kullanici WHERE TcNo = '10000000902';                                                       -- DELETE
-- Not: ilani/basvurusu olan kullanici FK yuzunden silinemez (hata 547)

-- Personel (silinmez, pasif yapilir; gecmis kayitlarda adi kalmali)
INSERT INTO Personel (TcNo, Ad, Soyad, MesaiBaslangic, MesaiBitis)
VALUES ('20000000999', N'Test', N'Personel', '10:00', '18:00');                                        -- CREATE
SELECT * FROM Personel WHERE TcNo = '20000000999';                                                      -- READ
UPDATE Personel SET AktifMi = 0 WHERE TcNo = '20000000999';                                             -- UPDATE (pasife al)
DELETE FROM Personel WHERE TcNo = '20000000999';                                                        -- DELETE (hic kaydi yoksa)

-- Kategori
INSERT INTO Kategori (KategoriAdi, UstKategoriID) VALUES (N'Şarj aleti', 1);                            -- CREATE
SELECT * FROM vw_KategoriHiyerarsi WHERE KategoriAdi = N'Şarj aleti';                                   -- READ
UPDATE Kategori SET KategoriAdi = N'Şarj cihazı' WHERE KategoriAdi = N'Şarj aleti';                     -- UPDATE
DELETE FROM Kategori WHERE KategoriAdi = N'Şarj cihazı';                                                -- DELETE

-- Konum
INSERT INTO Konum (BinaAdi, YerAdi) VALUES (N'Kampüs Girişi', N'Otopark');                              -- CREATE
SELECT * FROM Konum WHERE YerAdi = N'Otopark';                                                          -- READ
UPDATE Konum SET YerAdi = N'Açık otopark' WHERE YerAdi = N'Otopark';                                    -- UPDATE
DELETE FROM Konum WHERE YerAdi = N'Açık otopark';                                                       -- DELETE
GO
