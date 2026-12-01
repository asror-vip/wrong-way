# Wrong Way — Google Play Console Launch Pack (v1.3.0)

> Google Play Console tasdiqlanishi bilan hech qanday xato va rad etilishsiz **Closed Testing (12 tester × 14 kun)** ga chiqarish uchun tayyor qo‘llanma va copy-paste matnlar.

---

## 1. Yuklanadigan Fayl (`.aab`) va Texnik Talablar

- **Package Name:** `com.asror.wrongway`
- **Version:** `1.3.0` (`versionCode: 2`)
- **Format:** `.aab` (Android App Bundle) → `build/wrong-way-v1.3.0-release.aab`
- **Target SDK:** `36` (Google Play API 35+ talabidan yuqori ✅)
- **Min SDK:** `24` (Android 7.0+) ✅
- **Architectures:** `arm64-v8a` + `armeabi-v7a` (64-bit talabi ✅)
- **NDK:** `29.0.14206865` (16 KB page size mos ✅)

> **⚠️ MUHIM — Yuklagandan keyin Google Sign-In (SHA-1) ni sozlang!**  
> Google Play `.aab` ni o‘zining **Play App Signing** kaliti bilan qayta imzolaydi. Agar buni qo‘shmasangiz, Play Marketdan yuklagan testerlarda **Google Sign-In ishlamaydi!**  
> **Qanday qilinadi (1 daqiqa):**
> 1. `.aab` ni Play Console’ga yuklagach → **Setup → App signing** bo‘limiga kiring.
> 2. **App signing key certificate → SHA-1** ni nusxalang.
> 3. **Google Cloud Console → APIs & Services → Credentials** ga kirib, Android OAuth Client (`com.asror.wrongway`) ga o‘sha yangi SHA-1 ni qo‘shing (eski upload SHA-1 ham tursin).

---

## 2. Vizual Fayllar (Hammasi `store_assets/` ichida tayyor!)

| Play Console maydoni | O‘lchami | Tayyor fayl |
|---|---|---|
| **App icon** | `512 × 512` PNG | `store_assets/huawei_icon_512x512.png` |
| **Feature graphic** | `1024 × 500` PNG/JPG | `store_assets/org_feature_1024x500.png` (yoki `store_assets/promo/huawei_jpg/feature_1024x500.jpg`) |
| **Phone screenshots** (kamida 2 ta, 16:9) | `1920 × 1080` PNG | `store_assets/screenshots/01_main_menu.png` .. `05_chapter3_emerald_woods.png` (yoki `store_assets/promo/01_promo_trust_nothing.png` .. `05_promo_beat_the_world.png`) |

---

## 3. Store Listing Matnlari (Copy-Paste)

### Default Language: English (`en-US`)
- **App name (≤ 30 chars):** `Wrong Way`
- **Short description (76 / 80 chars):**
  `Outsmart sneaky traps, fake exits & shattering twists across 60 dark levels!`
- **Full description:**
  ```
  Never trust the floor. Never trust the door.

  Wrong Way is an atmospheric dark-silhouette trap platformer where every jump hides a surprise—and even the "Level Complete" screen can shatter like glass. Test your reflexes, memory, and nerve across 60 handcrafted levels spanning 3 mystical worlds.

  KEY FEATURES
  • 60 Handcrafted Levels Across 3 Chapters:
    - Chapter 1 — Twilight Mist: Crumbling floors, pop-up spikes, swinging pendulums, and reality-bending illusions.
    - Chapter 2 — Frost Peak: Slippery black ice, blizzards, shattering ice panes, and frozen aurora platforms.
    - Chapter 3 — Emerald Woods: Living vine bridges, bouncing spore clouds, ancient forest curses, and root labyrinths.
  • Paranormal Mind-Bending Twists: Fake doors, runaway exits, gravity shifts, and fake victory screens that crack and shatter at the touch of your finger!
  • Zone Creator (Level Editor): Build, test, save, and replay your own custom trap arenas directly on your phone.
  • 100% Playable Offline: Enjoy all 60 campaign levels and Zone Creator anytime without internet.
  • Customizable Touch Controls: Move and resize your movement, Jump, and Dash buttons for maximum precision.
  • Global & Friends Leaderboards: Optional Google Sign-In to sync cloud progress and compete by stars, speed, and fewest deaths.
  • 4 Languages: English, Russian, Uzbek, and Turkish.

  Can you reach the real exit door with 3 stars?
  ```

### Русский (`ru-RU`)
- **App name:** `Wrong Way`
- **Short description (66 / 80 chars):**
  `Обхитри коварные ловушки и фальшивые выходы на 60 мрачных уровнях!`
- **Full description:** `store_assets/huawei_store_listing.md` dagi ruscha matnni aynan ishlating.

### O‘zbekcha (`uz` / agar Play Console ro‘yxatida bo‘lsa)
- **App name:** `Wrong Way`
- **Short description (78 / 80 chars):**
  `60 ta qorong'u darajada yashirin tuzoqlar va kutilmagan burilishlardan o'ting!`

---

## 4. App Content & Data Safety (Xatosiz to‘ldirish jadvali)

Play Console → **Policy and programs → App content** bo‘limida har bir bandga quyidagicha javob bering:

1. **Privacy Policy URL:**  
   `https://asror-vip.github.io/wrong-way/store_assets/privacy_policy.html`  
   *(Kontakt email `asror8471@gmail.com` ga yangilandi — GitHub’ga push qilgach jonli sahifada ham yangilanadi.)*
2. **App access:**  
   `All functionality in my app is available without any access restrictions`  
   *(Sababi: butun 60 daraja va Zone Creator mehmon sifatida login’siz to‘liq ishlaydi).*
3. **Ads:**  
   **Yes, my app contains ads** *(Yandex Mobile Ads SDK 8.7.0 — interstitial va rewarded).*
4. **Content rating (IARC):**  
   Kategoriya: **Game** → zo‘ravonlik: faqat multfilm/siluet darajasida (qon yo‘q, real odam yo‘q) → odatda **PEGI 3 / PEGI 7 / Everyone** chiqadi.
5. **Target audience and content:**  
   **13–15, 16–17, 18 and over** ni belgilang.  
   *(⚠️ 13 yoshdan kichiklarni BELGILAMANG — aks holda Google Families Policy talab qilib, Yandex Ads SDK sababli ilovani rad etadi!)*
6. **Advertising ID:**  
   **Yes** → belgilang:
   - `Advertising or marketing`
   - `Analytics`
   - `Fraud prevention, security, and compliance`
7. **Data safety:**
   - *Does your app collect or share any of the required user data types?* → **Yes**
   - *Is all of the user data collected by your app encrypted in transit?* → **Yes** (HTTPS/TLS)
   - *Do you provide a way for users to request that their data is deleted?* → **Yes**  
     **Delete account URL:** `https://asror-vip.github.io/wrong-way/store_assets/privacy_policy.html#data-deletion`
   - **Data types to declare:**
     - **Personal info → Name** (Optional, Collected — Google Sign-In / Leaderboard username; Purpose: App functionality, Account management)
     - **Personal info → Email address** (Optional, Collected — Google Sign-In; Purpose: Account management)
     - **Personal info → User IDs** (Optional, Collected — Player Tag `WW-XXXX`; Purpose: App functionality, Account management)
     - **App activity → App interactions** (Collected & Shared — Yandex Mobile Ads SDK; Purpose: Advertising or marketing, Analytics)
     - **Device or other IDs** (Collected & Shared — AAID / Yandex Mobile Ads SDK; Purpose: Advertising or marketing, Analytics, Fraud prevention)
8. **News / COVID / Government / Financial / Health apps:** Hammasi **No**.

---

## 5. 12 Tester × 14 Kunlik Yopiq Test (Xavfsiz Reja)

- **QAT’IYAN MUMKIN EMAS:** Bitta telefonda o‘zingizning 14 ta shaxsiy Gmail akkauntingiz bilan test qilish (Google qurilma ID / IP orqali aniqlaydi → rad etadi yoki akkauntni bloklaydi).
- **TO‘G‘RI YO‘L:**
  1. **Yaqinlar / do‘stlar (4–6 kishi):** Har biri o‘z telefoni va o‘z Gmaili bilan.
  2. **O‘zaro test hamjamiyati (`r/AndroidClosedTesting`):** 12–15 ta indie dasturchi bilan o‘zaro test almashing (sen ularning ilovasini 14 kun saqlaysan, ular senikini).
  3. **Jami 16–20 ta tester yig‘ing** (zaxira bilan, 1–2 kishi chiqib ketsa ham 12 dan tushmasin).
  4. **7–10-kun oralig‘ida kichik `v1.3.1` (`versionCode: 3`) update yuklang** — bu Google’ga real test bo‘lganini isbotlaydi.

### `r/AndroidClosedTesting` uchun tayyor inglizcha post shabloni
*(Google Group + Play Store test linki chiqqach joylaysiz)*

```text
Title: [Test for Test] Need 12 testers for my dark troll platformer "Wrong Way" — I'll test your app for 14 days too!

Hey everyone! I'm a solo indie dev launching my 2D dark-silhouette troll platformer "Wrong Way" (60 handcrafted levels, fake exits, Zone Creator) on Google Play.

I need 12 testers for the 14-day closed test. If you join and keep it installed for 14 days, drop your Google Group + Play Store link in the comments and I will install, test daily, and keep your app for 14+ days too (with screenshot proof!).

1. Join Google Group: [YOUR_GOOGLE_GROUP_LINK]
2. Join on Android: [YOUR_PLAY_STORE_LINK]
   (or Web opt-in: [YOUR_WEB_OPTIN_LINK])

Thank you so much — let's help each other reach production!
```
