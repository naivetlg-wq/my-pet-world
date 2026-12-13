# MY PET WORLD — Proje Mimarisi ve İlk Prototip (v0.1.0)

Godot 4.7.2 · GDScript · Android + iPhone · Dikey ekran · Türkçe / İngilizce

## 1. Şu an çalışan özellikler (Aşama 1 + Aşama 2'nin kodu)
- Ana menü: **Yeni Bir Dost Edin** / **Dostumun Hatırası** (hatıra bölümü Aşama 8'de gelecek; şu an açıklama gösterir).
- Sahiplenme: kedi seçimi (köpek "yakında"), isim, 6 tüy rengi, 4 desen (düz, tekir, smokin, benekli), 4 karakter (oyuncu, sakin, meraklı, tembel). Karakter davranışı değiştirir.
- 3D kedi: yürür, oturur, yemek yer, su içer, uyur, göz kırpar, kuyruk sallar, oyuncuya bakar.
- **Sevme:** parmağını kedinin üzerinde kaydır. Baş → gözlerini kapatıp mırlar. Sırt → kuyruğunu dikip mırlar. Karın → bazen pati atar. Sevgi artar, kalpler çıkar.
- **Besleme:** 3 mama çeşidi + su. Kap kedinin önüne konur, kedi yürüyüp gelir, yer, kap boşalır.
- **Yanıma Gel** düğmesi, boş zemine dokununca oraya yürüme.
- İhtiyaçlar (mama, su, sevgi, oyun, enerji, temizlik, sağlık) gerçek saate göre azalır. Oyun kapalıyken de devam eder ama **20'nin altına inmez** (oyuncu cezalandırılmaz). Gece kapalı kalırsa kedi uyumuş sayılır; sabah açınca "Günaydın" der.
- Seviye, XP, altın; otomatik kayıt (`user://save.json`).
- **AR modu (telefonda):** kamera açılır, zemin taranır, zemine dokununca kedi oraya *çapa (anchor)* ile sabitlenir; telefonu gezdirseniz de yerinde kalır. Gerçek zemine gölge düşer. Kedi ekrandan çıkarsa kenarda **pati + yön oku** ("Minnoş solunda!") çıkar.
- **3D Oda modu:** AR desteklemeyen cihazlarda (ve bilgisayarda) sanal oda. Sürükle = kamerayı döndür, iki parmak = yakınlaştır.

## 2. Teknik kararlar
| Konu | Seçim | Neden |
|---|---|---|
| AR | **PocketAR 0.0.2** eklentisi (MIT lisans, ücretsiz) | Godot 4.7.2'de hem ARCore (Android) hem ARKit (iPhone) için tek API. Godot'un resmi ARCore eklentisi uzun süredir bakımsız. |
| Çizim | Mobile (Vulkan / Metal) | PocketAR bunu şart koşuyor. |
| Model | Kod (Blender betiği) ile üretilmiş stilize kedi | Telif sorunu yok, renk/desen oyunda değişebiliyor. |
| Dil | Godot Localization, her dil ayrı CSV (`localization/tr.csv`, `en.csv`) | Yeni dil = yeni CSV, kod değişmez. |

**Cihaz gereksinimleri:** Android 10+ (API 29), 64-bit, Vulkan; AR için ARCore destekli telefon. iPhone: iOS 16+.

## 3. Dürüstçe: henüz doğrulanmamış / sınırlı olanlar
- **AR modu gerçek bir telefonda henüz test edilmedi.** Kod bilgisayarda derlendi, 3D mod bilgisayarda çalıştırılıp ekran görüntüsüyle kontrol edildi. AR yalnızca telefonda çalışır.
- PocketAR erken sürüm (0.0.2). Şunları **desteklemiyor**: kedinin mobilyanın *arkasına* gizlenmesi (derinlik örtmesi), ortam ışığına uyum, **uygulama kapanınca evdeki konumun hatırlanması**. Yani uygulamayı her açtığınızda kediyi zemine yeniden yerleştirirsiniz. Aşama 3'teki "evin içinde dolaşma ve önceki konumu bulma" için ek yerel (native) geliştirme gerekecek (iPhone: ARWorldMap, Android: kalıcı çapalar). Bu, projenin teknik olarak en zor kısmı.
- Kedi sesleri şimdilik **bilgisayarla sentezlenmiş geçici seslerdir**. Yayından önce gerçek kedi kayıtları eklenecek.
- Köpek, yıkama, oyuncaklar, bildirimler, mağaza, aile paneli, hatıra bölümü: plana göre sonraki aşamalarda.

## 4. Klasör yapısı
```
scripts/core/   game_state.gd (kayıt, altın), i18n.gd (dil), sfx.gd (sesler)
scripts/pet/    pet_data.gd (ihtiyaçlar), cat_body.gd (model+animasyon), pet_controller.gd (davranış), food_bowl.gd
scripts/play/   pet_home.gd (oyun ekranı), ar_stage.gd (AR), home_3d.gd (3D oda)
scripts/ui/     main_menu.gd, adopt.gd, pet_preview.gd, ui_kit.gd
assets/         models/cat.glb, audio/*.wav, icons/*.png
localization/   tr.csv, en.csv
tests/          run_tests.gd (otomatik testler)
.github/workflows/  android.yml (APK), ios.yml (iPhone IPA)
```
`addons/pocketar/bin/` (110 MB) depoda tutulmaz; derleme sırasında otomatik indirilir.

## 5. Nasıl denenir
- **Bilgisayar (Windows):** `MyPetWorld-Windows.zip` içini bir klasöre çıkarın, `MyPetWorld.exe`'ye çift tıklayın (3D oda modu).
- **Android:** GitHub deposunun "Releases" sayfasındaki `MyPetWorld.apk`.
- **iPhone:** "Releases" sayfasındaki `MyPetWorld.ipa` → Sideloadly ile yükleme (önceki oyunlarınızdaki gibi).

## 6. Sonraki aşamalar ve harici servisler
| Aşama | İhtiyaç | Maliyet |
|---|---|---|
| 3 – Ev içinde dolaşma | Kalıcı AR konumu için native kod | Ücretsiz (geliştirme emeği) |
| 6 – Sesli bildirimler | Android/iOS yerel bildirim eklentisi | Ücretsiz |
| 8 – Fotoğraftan 3D hatıra | Yapay zekâ 3D model servisi (ör. Meshy, Tripo) | Model başına ücretli; o aşamada fiyatlar araştırılıp yazılacak |
| 9 – Satın alma | Google Play Billing eklentisi + sunucu doğrulama | Google Play geliştirici hesabı 25 $ (tek sefer); Apple App Store'a çıkılacaksa 99 $/yıl |
| 10 – 14 dil | Çeviri + CJK/Arapça/Hintçe yazı tipleri (Noto, ücretsiz) | Ücretsiz / çeviri emeği |

API anahtarları koda yazılmayacak.
