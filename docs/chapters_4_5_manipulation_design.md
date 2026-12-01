# Wrong Way — 4- va 5-boblar (61–100-darajalar): Psixologik Manipulyatsiya Dizayn Hujjati

**Holat:** Reja (v2.0 katta yangilanish uchun saqlab qo‘yildi — avval 3 bobli v1.3.0 relizini omma ko‘radi).  
**Maqsad:** Oddiy taymerli tuzoqlardan o‘tib, *Level Devil* darajasidagi **o‘yinchining instinkti, refleksi, qo‘rquvi va xotirasini o‘qib jazolaydigan** darajalarni yaratish.  
**Oltin qoida:** Hech bir tuzoq tasodifiy (RNG) emas — o‘yinchi hiylani tushunib yetgach, har bir darajadan 100% halol va mahorat bilan o‘tish yo‘li bor.

---

## Boblar tuzilmasi (Taklif)

- **4-bob (61–80-darajalar) — *Clockwork Mirror* (Soatsozlik / Mexanik Ko‘zgu)**  
  Asosiy urg‘u: 1–36-usullar (input-o‘quvchi arralar, mushak xotirasini sindirish, eshik xiyonati, soya egizak, fizika va kamera aldashlari).
- **5-bob (81–100-darajalar) — *The Mind / Glitch Void* (Ong Bo‘shlig‘i — 4-devor buzilishi)**  
  Asosiy urg‘u: 37–55-usullar (UI, HUD, tovush, soxta pauza, qulovchi `DEATHS` bloki, dejavu daraja, zanjirli dilemmalar va 100-daraja final imtihoni).

---

## 55 ta Psixologik Manipulyatsiya Usuli

### 1. Input-o‘quvchi va Refleksga qarshi (1–10)
*O‘yinchi qaysi tugmani bosganiga qarab tuzoq darhol qaror o‘zgartiradi.*

1. **Tormoz-Arra (Brake-Saw):** Arra senga qarab keladi; sakraganing zahoti tagida tormoz berib to‘xtaydi va vaqtdan yutqazib ustiga tushasan. *Yechim:* kichik sakrash + dash yoki oldin sakrab to‘xtatib, keyin o‘tish.
2. **Sakrashga bog‘langan shift:** Har sakraganingda shift bir pog‘ona pastga tushadi — ko‘p sakrasang yo‘l yopilib qoladi. *Yechim:* minimal sakrashlar bilan o‘tish.
3. **Dash-Qopqon:** Dash bosganing zahoti yo‘lingdan tikanli devor yoki lazer chiqadi. *Yechim:* dash ishlatmasdan yurib/sakrab o‘tish (yoki teskari dash).
4. **Harakatga bog‘langan arra (Superhot-troll):** Arra faqat sen havoda bo‘lganingda yuradi, yerga qo‘nsang qotib qoladi — sakrash ritmingni buzadi.
5. **Orqaga qaytish jazolovchisi:** Oldindan dahshatli (lekin soxta) xavf chiqadi; o‘yinchi instinktiv orqaga tisarilganda aynan orqasidan haqiqiy tikan chiqadi. *Yechim:* qo‘rqmay oldinga yurish.
6. **Baland sakrash jazolovchisi (Apex Freeze):** Sakrashning eng yuqori nuqtasiga (apex) yetganingda qo‘nadigan platforma yo‘qoladi — baland sakragan o‘ladi, past/qisqa sakragan o‘tadi.
7. **Qisqa "Teskari boshqaruv" chaqnashi:** Ekranda qizil glitch chaqnaganda 1.5 soniyaga chap-o‘ng almashadi — aynan jarlik oldida.
8. **Sakrash solig‘i (Jump Tax):** Har 3-sakrashda pol qulaydi yoki barcha tikanlar sakraydi. O‘yinchi buni 2-sakrashgacha sezmaydi.
9. **To‘xtashga allergiya (Anti-Hesitation):** Qiyin joydan o‘tib 0.5 soniya nafas rostlab to‘xtaganing zahoti aynan turgan joying qulaydi yoki shift boshga tushadi.
10. **Tezlik lazeri:** Sekin yursang lazer o‘chiq turadi; yugurib sakrasang yoki dash qilsang yonib kesib tashlaydi (sabrni sinaydi).

---

### 2. Mushak xotirasini sindirish (11–18)
*O‘yinchini 2 marta bitta qoidaga o‘rgatib, 3-martada shafqatsiz aldaydi.*

11. **"3-qoida" xiyonati (Rule of 3):** 1- va 2-tuzoq bir xil tempda ishlaydi; 3-sida o‘yinchi avtomatik sakraydi, lekin 3-tuzoq 0.3s kechikib yoki 2x tezroq uradi.
12. **O‘lim xotirasi (`death_count`):** 1-urinishda o‘ng pol qulaydi. 2-urinishda o‘yinchi "chapdan boray" deydi — o‘yin oldingi o‘limingni eslab, endi **chapni** qulatadi.
13. **Ikki martalik zarba (Double-Tap):** Tikan chiqib qaytib kiradi; o‘yinchi "o‘tib ketdi" deb ustiga yurganda darhol 2-marta chiqib uradi.
14. **Xotirjamlik tuzog‘i (Lull):** 1-urinishda joyida tikan chiqadi. 2-urinishda o‘yinchi tayyorlanib keladi — hech narsa bo‘lmaydi! Bo‘shashgan zahoti 2 metr narida haqiqiy tuzoq uradi.
15. **Yolg‘on ritmli press:** Presslar bir maromda tushib-chiqadi, lekin bittasi tepaga ko‘tarilayotganda yarmida to‘xtab qaytib tushadi.
16. **Xoin prujina:** 1- va 2-prujina seni to‘g‘ri platformaga otadi; 3-prujina 2 barobar kuchli otib shiftdagi tikanga tiqib qo‘yadi. *Yechim:* 3-prujinaga tegmay chetidan sakrash.
17. **Oldindan qulovchi platforma:** 1- va 2-platformalar ustiga chiqqanda qulaydi; 3-si esa ustiga yetishingdan **oldin** (havodaligingda) qulab tushadi.
18. **Torayuvchi xavfsiz zona:** Har safar o‘sha platformaga qo‘nganingda u oldingidan 30% torayib boraveradi.

---

### 3. Eshik, Maqsad va Qutqaruv Xiyonati (19–27)
*O‘yinchi "uf, qutuldim!" degan eng zaif soniyada zarba beradi.*

19. **Soxta Checkpoint:** Daraja o‘rtasida yashil bayroqcha turadi; tegsang "SAVED!" deb yonib, 0.2s da qizil tikanga aylanib o‘ldiradi.
20. **Sakrashdan qochuvchi eshik:** Eshik oldida sakrasang u ham tepaga ko‘tariladi; tushsang tushadi. *Yechim:* sakramay yurib kirish yoki tepadan tushish.
21. **Eshik ramkasidagi pistirma:** Eshikka 1 qadam qolganda o‘yinchi qo‘lini tugmadan oladi — aynan eshik ramkasidan arra/tikan chiqib uradi.
22. **Boshiga ko‘chuvchi eshik:** Eshikka yetganingda u g‘oyib bo‘lib, **spawn nuqtangda** paydo bo‘ladi — endi butun yo‘lni orqaga qaytib bosasan (va tuzoqlar qaytishga moslashgan).
23. **Yirtqich eshik (Predator Door):** Eshik o‘zi senga qarab yurib keladi — kutib tursang yeb qo‘yadi (soxta); haqiqiy eshik orqangda jim turgan bo‘ladi.
24. **La’natlangan kalit:** Qulflangan eshik uchun kalitni olasan — olgan zahoting butun darajada gravitatsiya ag‘dariladi yoki yashirin tikanlar uyg‘onadi.
25. **"Qaramasang ochiladigan" eshik:** Eshikka qarab yursang qulflanadi; unga orqangni o‘girib teskari yursang (yoki orqaga dash qilsang) ochiladi.
26. **Tuzoq panohgoh ("SAFE" zona):** O‘rtadagi xavfsiz ko‘ringan xonachaga kirib nafas olsang, ikki tomoni yopilib ichi lazer bilan to‘ladi.
27. **Xoin qutqaruv prujinasi:** Jarlikka tushayotganingda pastda prujina qutqarib qoladi — va to‘g‘ri shiftdagi tikanga otib yuboradi.

---

### 4. Fizika, Makon va Kamera Aldashlari (28–36)
*O‘yinchining ko‘ziga va fazoviy hisiga qarshi o‘ynaydi.*

28. **Soxta jarlik (Ko‘rinmas ko‘prik):** Dahshatli jarlik ustida aslida ko‘rinmas qattiq pol bor; sakragan odam tepadan tushadigan tuzoqqa o‘ladi, shunchaki yurib o‘tgan tirik qoladi.
29. **Ko‘rinmas past shift:** Oddiy sakrash qilsang havoda ko‘rinmas blokka boshing tegib jarlikka tushasan — juda past sakrash (tap jump) kerak.
30. **Havodagi og‘irlik zarbasi:** Sakrashning o‘rtasida 0.4 soniyaga gravitatsiya 2x og‘irlashib, yarim yo‘lda yerga tortib tushiradi.
31. **Yashirin muz pol:** Oddiy qora toshga o‘xshaydi, lekin ishqalanish nolga teng — tormoz bossang to‘g‘ri tikanga sirpanib ketasan.
32. **Yolg‘onchi kamera:** Kamera ataylab o‘ng tomonni ko‘rsatib chalg‘itadi, xavf esa chapdan (ekran tashqarisidan) uchib keladi; yoki kamera 5° qiyshayadi.
33. **Aldamchi yorug‘lik:** Qorong‘u darajada bitta yoritilgan chiroyli yo‘l bor — u o‘lim; haqiqiy xavfsiz yo‘l qorong‘uda yashiringan.
34. **Tezlikka bog‘liq dunyo:** Sen qancha tez yugursang, arralar va presslar shuncha tezlashadi; sekin yursang ular ham sekinlashadi.
35. **Soya egizak (Shadow Mimic):** Sening 1.5 soniya oldingi yo‘lingni takrorlaydigan qora soyang orqangdan quvlaydi — to‘xtasang yoki orqaga qaytsang, o‘zingga tegib o‘lasan.
36. **Kauchuk devor:** Devorga suyanib to‘xtamoqchi bo‘lasan — u seni prujinadek orqaga, jarlikka otib yuboradi.

---

### 5. UI, Ovoz va 4-Devor (Meta-Manipulyatsiya) (37–46)
*O‘yinning interfeysi va ovozi ham o‘yinchiga qarshi fitna uyushtiradi.*

37. **Yolg‘onchi maslahat matni:** 1-marta ekranda *"JUMP NOW"* deb to‘g‘ri yordam beradi (ishonch qozonadi); 2-marta *"STOP"* deydi — to‘xtasang ustingga press tushadi!
38. **Joyini almashtiruvchi HUD tugmalari:** Maxsus glitch paytida ekrandagi Chap/O‘ng tugmalari ko‘z oldingda joyini almashtiradi (vizual aniq ko‘rinadi, adolatli).
39. **Soxta "PAUSED" ekrani:** O‘rtada soxta pauza oynasi chiqadi; o‘yinchi "Resume" bosmoqchi bo‘lib to‘xtaydi, lekin orqada o‘yin to‘xtamagan — arra kelib uradi.
40. **Soxta "LEVEL COMPLETE" v2:** G‘alaba oynasi chiqadi, *"NEXT"* tugmasini bossang ekran sinib tuzoq tushadi; haqiqiy chiqish oynaning o‘zining orqasida yashiringan.
41. **Yolg‘on ogohlantirish ovozi (Audio Bait):** Oldin *"tik-tik"* tovushidan keyin tikan chiqishiga o‘rgatamiz. Keyin faqat tovush chiqadi — o‘yinchi vahimada sakrab jarlikka tushadi, tikan esa chiqmagan!
42. **Qulovchi `DEATHS` hisoblagichi:** Yuqoridagi `DEATHS: 7` yozuvi og‘irlashib yerga qulaydi — ustingga tushsa o‘ldiradi, yerga tushgach esa ustiga chiqib sakrash uchun **platformaga** aylanadi!
43. **Vahima taymeri (`3... 2... 1...`):** Katta qizil taymer sanaydi; vahimada yugurgan o‘ladi. Aslida `0` bo‘lganda portlamaydi — aksincha barcha tikanlar o‘chib, xavfsiz yo‘l ochiladi!
44. **Soxta "SKIP LEVEL" tugmasi:** 3 marta o‘lgach *"Too hard? SKIP"* chiqadi — bossang chaqmoq uradi yoki eshik yanada uzoqlashadi.
45. **O‘yin oynasining chekkasi xoin (Wrap-Around):** Ekran chegarasi devordek ko‘rinadi, lekin o‘ngdan chiqib ketsang chapdan tushasan — haqiqiy yo‘l ekran tashqarisidan o‘tadi.
46. **Dejavu daraja (Loop Trap):** Darajadan chiqasan — xuddi o‘sha daraja yana ochiladi, faqat bitta kichik detal o‘zgargan (masalan, bu safar shiftda yashirin eshik bor).

---

### 6. Dilemmalar va Zanjirli Tuzoqlar (47–55)
*Bir tuzoqdan qochish harakating seni 2-tuzoqning og‘ziga olib kiradi.*

47. **Qaychi pistirma:** Pastdan arra, tepadan tikan keladi; o‘rtadan dash qilsang arra ham tepaga sakraydi. *Yechim:* avval orqaga chekinib tikan tushishini kutish.
48. **Estafeta tuzog‘i (Trap Relay):** Qulayotgan pol seni jarlikka emas, pastda kutib turgan harakatlanuvchi arraning aniq yo‘liga tashlab beradi.
49. **Weeping Angel (Qarasang qotadi):** Senga yuzma-yuz turgan tuzoq qimirlamaydi; orqangni o‘girib qochganing zahoti senga qarab uchib keladi!
50. **Coyote-Time xiyonati:** Platformaning oxirgi 20 pikseli chizilgan, lekin havo — o‘yinchi eng chetidan sakramoqchi bo‘lib yiqiladi.
51. **Kechikkan domino:** Bosgan plitang hech narsa qilmaydi; 3 soniya o‘tib, xotirjam ketayotganingda oldingdagi ko‘prikni qulatadi.
52. **Dushmanning ustiga min (Ride the Trap):** Jarlikdan sakrab o‘tib bo‘lmaydi — yagona yo‘l xavfli ko‘ringan katta harakatlanuvchi blok/toshning tepasiga sakrab minish.
53. **Hech narsa qilma! (Do Nothing):** Boshlanishi bilan hamma yoqdan arralar, lazerlar, toshlar yog‘iladi. Biror tugma bossang o‘lasan — **qimirlamay 4 soniya tursang**, hammasi seni 1 millimetr chetlab o‘tib, eshikning o‘zi senga keladi!
54. **Bo‘linuvchi arra (Split-on-Jump):** Bitta arraning ustidan sakraganing zahoti u ikkiga bo‘linib, biri chapga biri o‘ngga (qo‘nadigan joyingga) ketadi.
55. **100-daraja — Xotira Imtihoni (Grand Betrayal):** 4- va 5-bobdagi eng dahshatli 6 ta manipulyatsiya (Brake-Saw → Soxta Checkpoint → Weeping Angel → Yolg‘on maslahat → Qulovchi `DEATHS` bloki → Soxta "Victory") bitta uzun final darajada ketma-ket keladi!

---

## Keyingi bosqich uchun texnik arxitektura eslatmasi

Har bir usulga alohida chalkash skript yozmasdan, `scripts/levels/level_arena.gd` va `scripts/traps/trap_base.gd` ga yagona **ManipulationDirector** ulanadi:

- **O‘yinchi signallari (`player_controller.gd`):**
  - `player_jumped(pos, jump_count)`
  - `player_dashed(pos, dir)`
  - `player_stopped(duration)`
  - `player_facing_changed(dir)`
  - `player_apex_reached(pos)`
- **Daraja holati (`level_arena.gd` / `game_manager.gd`):**
  - `level_death_count` va `last_death_pos`
- **JSON daraja formati (`data/levels.json`):**
  - Har bir mavjud tuzoq `params` ichida `"manip": "<trait_name>"` (masalan, `"brake_on_jump"`, `"death_memory"`, `"weeping_angel"`, `"dash_trigger"`, `"split_on_jump"`) va kerakli parametrlarini oladi.
  - Bu tuzoq turlarini keyinchalik **Zone Creator (Level Editor)** ga ham qo‘shish oson bo‘ladi.
