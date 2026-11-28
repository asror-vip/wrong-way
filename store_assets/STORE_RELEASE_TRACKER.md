# Wrong Way — Do'konlar va Versiyalar Ro'yxati (Release Tracker)

> Barcha do'konlar, konsol havolalari, ID'lar va qaysi versiya yuklangani shu faylda saqlanadi.

---

## 1. Faol Do'konlar Jadvali

| # | Do'kon | Platforma | Narx / Reklama | Yuklangan versiya | Holati | Konsol / Havola |
|---|--------|-----------|----------------|-------------------|--------|-----------------|
| 1 | **itch.io** | Android APK | Bepul + Yandex Ads | `v1.2.0` *(v1.3.0 ga yangilash kerak)* | ✅ **JONLI** | Sahifa: https://asror-coder.itch.io/wrong-way <br> Konsol: https://itch.io/dashboard |
| 2 | **Huawei AppGallery** | Android APK | Bepul + Yandex Ads | `v1.2.0` (`versionCode: 1`) | ⏳ Tekshiruvda (~199 davlat, Xitoysiz) | App ID: `120017971` <br> Konsol: https://developer.huawei.com/consumer/en/service/josp/agc/index.html |
| 3 | **Uptodown** | Android APK | Bepul + Yandex Ads | `v1.2.0` (`versionCode: 1`) | ⏳ Tekshiruvda (`Pending review`) | Konsol: https://developers.uptodown.com/ |
| 4 | **APKPure** | Android APK | Bepul + Yandex Ads | `v1.2.0` (`versionCode: 1`) | ⏳ Tekshiruvda (`Pending Approval`) | Package: `com.asror.wrongway` <br> Konsol: https://developer.apkpure.com/ |
| 5 | **Microsoft Store** | Windows PC (`.msix`) | **\$0.99 (No Ads!)** | **`v1.3.0.0`** (`x64`) | ⏳ Sertifikatsiyada (`In certification`) | Store ID: `9NRN45LGP77R` <br> Sahifa: https://apps.microsoft.com/detail/9NRN45LGP77R <br> Konsol: https://partner.microsoft.com/ |

---

## 2. Keyingi Rejadagi Do'konlar
- **Yandex Games (Web HTML5 + Yandex SDK Ads):** Konsol `https://games.yandex.ru/console` (telefon raqamga SMS ulangach).
- **Google Play Store (Android):** **\$25** yig'ilgach ochiladi va katta TikTok / Reels / Shorts marketing boshlanadi!

---

## 3. Muhim Kalitlar, Havolalar va Eslatmalar
- **Android Package Name:** `com.asror.wrongway`
- **Microsoft Store Identity:**
  - `Package/Identity/Name`: `MyselfStudio.WrongWay`
  - `Package/Identity/Publisher`: `CN=68820559-1E58-432F-990C-186160A55F67`
  - `PublisherDisplayName`: `Myself Studio`
  - Payout bank: **Uzum Bank** + **W-8BEN** (Tasdiqlangan ✅)
- **Privacy Policy (Ochiq HTTPS):**
  `https://asror-vip.github.io/wrong-way/store_assets/privacy_policy.html`
- **Yandex Advertising Network (Android Ads):**
  - App ID: `20506671`
  - Interstitial: `R-M-20506671-1`
  - Rewarded Video: `R-M-20506671-2`
  - **ESLATMA:** Huawei AppGallery tasdiqlanishi bilan do'kon linkini **Yandex Ads (`ID 20506671 → Edit`)** ga qo'ying — shunda barcha Android do'konlarda haqiqiy reklama daromadi yoqiladi!

---

## 4. Yangilanish Chiqarish Tartibi (`v1.3.0` Android uchun!)
Hozir kodda **`v1.3.0` (`versionCode: 2`)** tayyor (`origin/mobile` branch):
1. Godot'da `v1.3.0` Release APK chiqaring (`Export With Debug` o'chiq).
2. Huawei AppGallery, Uptodown, APKPure va itch.io da `v1.2.0` tasdiqlanib chiqqach, 4 lasini ham **`v1.3.0` (`versionCode: 2`)** APK'ga yangilang!
3. **Git branchlar:**
   - **Android (Mobile):** `https://github.com/asror-vip/wrong-way` → `mobile` branch (eski `v1.2.0` tegi saqlangan).
   - **PC (Desktop):** `https://github.com/asror-vip/wrong-way-web-v1` → `desktop` branch.
