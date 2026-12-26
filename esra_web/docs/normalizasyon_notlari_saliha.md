# Normalizasyon Notları — Saliha (Basvuru, Teslim)

## 1. E-R'dan ilişkisel modele dönüşüm

| İlişki (diyagramdaki ad) | Kardinalite | Dönüşüm |
|---|---|---|
| Kullanici — Basvuru (yapar) | 1 : N | `Basvuru.KullaniciID` (FK) |
| BulunanEsya — Basvuru (talep edilen eşya) | 1 : N | `Basvuru.BulunanEsyaID` (FK) |
| KayipIlani — Basvuru (dayandığı ilan) | 1 : N | `Basvuru.KayipIlaniID` (NULL olabilir, FK) |
| Personel — Basvuru (inceler) | 1 : N | `Basvuru.IncelemeyenPersonelID` (NULL olabilir, FK) |
| Basvuru — Teslim (teslim edilir) | 1 : 1 | `Teslim.BasvuruID` (UNIQUE, FK) |
| Personel — Teslim (teslim eder) | 1 : N | `Teslim.TeslimEdenPersonelID` (FK) |

## 2. İlişkisel şema

* **Basvuru**(BasvuruID, KullaniciID → Kullanici, BulunanEsyaID → BulunanEsya, KayipIlaniID [NULL olabilir] → KayipIlani, Aciklama [NULL olabilir], Durum, OlusturmaTarihi, IncelemeyenPersonelID [NULL olabilir] → Personel, IncelemeTarihi [NULL olabilir]) — **UQ**(KullaniciID, BulunanEsyaID)
* **Teslim**(TeslimID, BasvuruID [UQ] → Basvuru, TeslimEdenPersonelID → Personel, TeslimTarihi, Notlar [NULL olabilir])

## 3. Fonksiyonel bağımlılıklar

| Tablo | Bağımlılıklar | Aday anahtarlar |
|---|---|---|
| Basvuru | BasvuruID → diğer tüm sütunlar; (KullaniciID, BulunanEsyaID) → BasvuruID | BasvuruID, (KullaniciID, BulunanEsyaID) |
| Teslim | TeslimID → diğer tüm sütunlar; BasvuruID → TeslimID | TeslimID, BasvuruID |

## 4. Normal form kontrolü

* **1NF:** Tüm sütunlar tek değerli ve atomiktir. Çok değerli alan veya tekrarlayan sütun grubu yoktur.
* **2NF:** Birincil anahtarlar tek sütunlu (`IDENTITY`) olduğundan kısmi bağımlılık yoktur.
* **3NF / BCNF:** Her bağımlılığın sol tarafı bir aday anahtardır. Dolayısıyla her iki tablo da BCNF'dedir.

## 5. Kısıtlar ve bilinçli tasarım kararları

* **CHECK (`CK_Basvuru_Durum`):** `Durum` sütunu yalnızca `'Beklemede'`, `'Onaylandi'`, `'Reddedildi'`, `'TeslimEdildi'` değerlerini alabilir.
* **CHECK (`CK_Basvuru_Inceleme`):** `Durum = 'Beklemede'` değilse `IncelemeyenPersonelID` alanı boş (`NULL`) bırakılamaz.
* **UNIQUE:**
  * `UQ_Basvuru_Kullanici_Esya`: Aynı kullanıcının aynı bulunan eşyaya birden fazla başvuru yapması engellendi.
  * `UQ_Teslim_Basvuru`: Bir başvurunun yalnızca bir kez teslim edilebilmesi sağlandı (1:1 ilişki).
* **Tasarım kararları:**
  * Kullanıcı, personel, kayıp ilanı ve bulunan eşya bilgileri `Basvuru` ve `Teslim` tablolarında tekrarlanmadı; yalnızca FK tutuluyor.
  * `Basvuru.KayipIlaniID`, `Basvuru.IncelemeyenPersonelID` ve `Basvuru.IncelemeTarihi` alanları `NULL` olabilir; diğer modüllerdeki sorgularda kayıt kaybı olmaması için `LEFT JOIN` kullanılmalıdır.
  * Teslim bilgileri `Basvuru` içine eklenmek yerine ayrı bir `Teslim` tablosunda tutularak henüz teslim edilmemiş başvurular için `NULL` alan birikmesi önlendi.
* **İndeks:** Durum ve kullanıcı bazlı sorguları hızlandırmak için `IX_Basvuru_Durum_Kullanici (Durum, KullaniciID)` oluşturuldu.
