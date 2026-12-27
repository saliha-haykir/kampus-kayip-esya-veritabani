# Normalizasyon Notları — Esra (Depo, Raf, KayipIlani, BulunanEsya)

## 1. E-R'dan ilişkisel modele dönüşüm

| İlişki (diyagramdaki ad) | Kardinalite | Dönüşüm |
|---|---|---|
| Personel — Depo (sorumludur) | 1 : N | `Depo.SorumluPersonelID` (FK) |
| Depo — Raf (icerir) | 1 : N | `Raf.DepoID` (FK) |
| Raf — BulunanEsya (saklanir) | 1 : N | `BulunanEsya.RafID` (FK, NULL olabilir: rafa konmamış eşya) |
| Personel — BulunanEsya (teslim alır) | 1 : N | `BulunanEsya.TeslimAlanPersonelID` (FK) |
| Kullanici — BulunanEsya (bulup getirir) | 1 : N | `BulunanEsya.BulanKullaniciID` (FK, NULL olabilir) |
| Kategori — BulunanEsya (sınıflandır (eşya)) | 1 : N | `BulunanEsya.KategoriID` (FK) |
| Kategori — KayipIlani (sınıflandır (ilan)) | 1 : N | `KayipIlani.KategoriID` (FK) |
| Konum — BulunanEsya (bulundu) | 1 : N | `BulunanEsya.BulunduguKonumID` (FK) |
| Konum — KayipIlani (kaybedildi) | 1 : N | `KayipIlani.KayipKonumID` (FK) |
| Kullanici — KayipIlani (acar) | 1 : N | `KayipIlani.KullaniciID` (FK) |

## 2. İlişkisel şema

- **Depo**(<u>DepoID</u>, DepoAdi [UQ], KonumAciklama, AktifMi, SorumluPersonelID → Personel)
- **Raf**(<u>RafID</u>, DepoID → Depo, DolapNo, RafNo, AktifMi) — UQ(DepoID, DolapNo, RafNo)
- **KayipIlani**(<u>KayipIlaniID</u>, KullaniciID → Kullanici, KategoriID → Kategori, KayipKonumID → Konum, Baslik, Aciklama, GizliDetay, KayipTarihi, Durum, OlusturmaTarihi)
- **BulunanEsya**(<u>BulunanEsyaID</u>, KategoriID → Kategori, BulunduguKonumID → Konum, RafID → Raf (NULL), TeslimAlanPersonelID → Personel, BulanKullaniciID → Kullanici (NULL), Baslik, Aciklama, GizliDetay, BulunmaTarihi, Durum, KayitTarihi)

## 3. Fonksiyonel bağımlılıklar

| Tablo | Bağımlılıklar | Aday anahtarlar |
|---|---|---|
| Depo | DepoID → diğer tüm sütunlar; DepoAdi → DepoID | DepoID, DepoAdi |
| Raf | RafID → DepoID, DolapNo, RafNo, AktifMi; (DepoID, DolapNo, RafNo) → RafID, AktifMi | RafID, (DepoID, DolapNo, RafNo) |
| KayipIlani | KayipIlaniID → tüm sütunlar | KayipIlaniID |
| BulunanEsya | BulunanEsyaID → tüm sütunlar | BulunanEsyaID |

## 4. Normal form kontrolü

- **1NF:** Tüm sütunlar tek değerli. Dolap ve raf numarası tek sütunda birleştirilmeden `DolapNo` ve `RafNo` olarak ayrı tutuldu.
- **2NF:** Birincil anahtarlar tek sütunlu (IDENTITY) olduğundan kısmi bağımlılık yoktur.
- **3NF / BCNF:** Her bağımlılığın sol tarafı bir aday anahtardır. Dolayısıyla **dört tablo da BCNF'dedir.**

## 5. Bilinçli tasarım kararları

- `BulunanEsya` içinde **DepoID tutulmadı.** `RafID → DepoID` olduğundan DepoID'yi de tutmak `BulunanEsyaID → RafID → DepoID` geçişli bağımlılığı (3NF ihlali) yaratırdı. Depo bilgisi `Raf` üzerinden JOIN ile alınır (`vw_BulunanEsyaDetay`).
- Kategori, konum, kullanıcı ve personel bilgileri bu tablolarda tekrarlanmadı; yalnızca FK tutuluyor.
- Depo doluluk bilgisi (raf/eşya sayısı) türetilebilir olduğu için saklanmadı, `vw_DepoDoluluk` ile hesaplanır.
- `Depo.KonumAciklama` diyagramda `Konum` tablosuna bağlı değil, serbest metindir; bu yüzden Depo–Konum arasında FK kurulmadı.
- `Depo.DepoAdi` için `UNIQUE` kısıtı, `Depo.DepoAdi / Raf.DolapNo / Raf.RafNo / Baslik` için boşluk `CHECK` kısıtları ve `Durum` CHECK değerleri (`KayipIlani`: Acik/Kapandi, `BulunanEsya`: Depoda/TeslimEdildi) E-R görselinde işaretli olmayan bilinçli şema iyileştirmeleridir.
- `BulunanEsya.RafID` ve `BulunanEsya.BulanKullaniciID` alanları `NULL` olabilir; diğer modüllerdeki sorgularda kayıt kaybı olmaması için `LEFT JOIN` kullanılmalıdır.
- `sp_EslesmeOner` prosedüründe `Kategori.UstKategoriID` hiyerarşisi yerine birebir kategori eşleşmesi ve `[KayipTarihi, KayipTarihi + GunAraligi]` tarih aralığı tercih edilmiştir.
