# Normalizasyon Notları — İlayda (Kullanici, Personel, Kategori, Konum, IslemLog)

## 1. E-R'dan ilişkisel modele dönüşüm

| İlişki (diyagramdaki ad) | Kardinalite | Dönüşüm |
|---|---|---|
| Kategori — Kategori (üst kategorisidir) | 1 : N | `Kategori.UstKategoriID` (kendi tablosuna FK, NULL = ana kategori) |
| Personel — Depo (sorumludur) | 1 : N | `Depo.SorumluPersonelID` |
| Personel — BulunanEsya (teslim alır) | 1 : N | `BulunanEsya.TeslimAlanPersonelID` |
| Personel — Basvuru (inceler) | 1 : N | `Basvuru.IncelemeyenPersonelID` (NULL olabilir) |
| Personel — Teslim (teslim eder) | 1 : N | `Teslim.TeslimEdenPersonelID` |
| Kullanici — KayipIlani / BulunanEsya / Basvuru | 1 : N | ilgili tablolarda `KullaniciID` / `BulanKullaniciID` |
| Konum — KayipIlani / BulunanEsya | 1 : N | `KayipKonumID` / `BulunduguKonumID` |
| IslemLog — BulunanEsya | (trigger) | FK yok: `TabloAdi` + `KayitID` ile genel referans, kayıt silinse de log kalır |

## 2. İlişkisel şema

- **Kullanici**(<u>KullaniciID</u>, TcNo [UQ], OkulNo [UQ, NULL olabilir], Ad, Soyad, Eposta [UQ], Rol)
- **Personel**(<u>PersonelID</u>, TcNo [UQ], Ad, Soyad, MesaiBaslangic, MesaiBitis, AktifMi)
- **Kategori**(<u>KategoriID</u>, KategoriAdi [UQ], UstKategoriID → Kategori)
- **Konum**(<u>KonumID</u>, YerAdi, BinaAdi) — UQ(BinaAdi, YerAdi)
- **IslemLog**(<u>IslemLogID</u>, TabloAdi, KayitID, EskiDurum, YeniDurum, IslemTarihi, IslemYapan)

## 3. Fonksiyonel bağımlılıklar

| Tablo | Bağımlılıklar | Aday anahtarlar |
|---|---|---|
| Kullanici | KullaniciID → diğer tüm sütunlar; TcNo → KullaniciID; Eposta → KullaniciID; OkulNo → KullaniciID | KullaniciID, TcNo, Eposta, OkulNo |
| Personel | PersonelID → diğer tüm sütunlar; TcNo → PersonelID | PersonelID, TcNo |
| Kategori | KategoriID → KategoriAdi, UstKategoriID; KategoriAdi → KategoriID | KategoriID, KategoriAdi |
| Konum | KonumID → YerAdi, BinaAdi; (BinaAdi, YerAdi) → KonumID | KonumID, (BinaAdi, YerAdi) |
| IslemLog | IslemLogID → diğer tüm sütunlar | IslemLogID |

## 4. Normal formlar

- **1NF:** Bütün sütunlar atomik; Ad ve Soyad ayrı, çok değerli alan yok.
- **2NF:** Bütün PK'ler tek sütunlu (IDENTITY) olduğu için kısmi bağımlılık oluşamaz.
- **3NF:** Anahtar olmayan bir sütun başka bir anahtar olmayan sütunu belirlemiyor.
  - Kategoride üst kategorinin adı tekrar yazılmıyor, sadece `UstKategoriID` tutuluyor.
  - Yer bilgisi `Konum` tablosunda; ilan ve eşya tabloları yer adını metin olarak tekrarlamıyor.
  - `Personel` ile `Kullanici` ayrı tablolar; tek tabloda olsaydı kullanıcılarda mesai sütunları boş kalırdı.
  - `BinaAdi` ayrı bir `Bina` tablosuna da çıkarılabilirdi; binanın başka özelliği olmadığı için `Konum` içinde bırakıldı.

## 5. Kısıtlar

- `CHECK`: TC 11 hane ve sadece rakam, e-posta biçimi, Rol değerleri, öğrenciyse okul no zorunlu, mesai bitişi başlangıçtan sonra, kategori kendi üst kategorisi olamaz. Ad, soyad, kategori adı, bina ve yer adı gibi metinler sadece boşluktan oluşamaz (`LEN(LTRIM(RTRIM(...))) > 0`).
- `OkulNo` NULL olabildiği için `UNIQUE` kısıtı yerine filtreli benzersiz index (`WHERE OkulNo IS NOT NULL`) kullanıldı; `UNIQUE` kısıtı sadece bir NULL'a izin verir.
