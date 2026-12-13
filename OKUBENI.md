# MY PET WORLD — Proje Mimarisi ve İlk Prototip (v0.1.0)

Godot 4.7.2 · GDScript · Android + iPhone · Dikey ekran · Türkçe / İngilizce

## 1. Şu anki sürüm: YALNIZCA GERÇEK KAMERA (Pokémon GO tarzı AR)
Sanal ev, sanal oda, sanal zemin ya da mobilya **yoktur** (önceki 3D oda modu tamamen silindi).
1. Oyun açılır → kamera izni istenir → telefonun **arka kamerası** açılır, ekranda gerçek ortam görünür.
2. ARCore gerçek zemini tarar (bulunan zemin hafif mavi görünür), ekranın ortasında bir **yerleştirme halkası** belirir.
3. Halkaya veya zemine dokunulur → kedi oraya bir **ARCore Anchor** (çapa) ile sabitlenir.
4. Telefon sağa sola çevrilse de kedi gerçek dünyadaki aynı noktada kalır; ekrandan çıkarsa kenarda pati + yön oku çıkar.
5. Kedinin üzerinde parmağı kaydırınca sevilir (mırlar, kalpler çıkar); Mama / Su düğmesiyle kap gerçek zemine konur, kedi gidip yer.
6. ↺ düğmesi kediyi yeniden yerleştirir. Gerçek zemine kedinin gölgesi düşer.

ARCore desteklemeyen cihazda "Bu cihaz Google ARCore desteklemiyor" yazar; yerine sahte bir 3D oda açılmaz.
Ana menü ve sahiplenme ekranı kodda duruyor ama AR gerçek cihazda doğrulanana kadar bağlı değil (varsayılan kedi: Minnoş).

**Bilgisayardaki test:** PocketAR'ın "kayıtlı oturum" özelliğiyle, telefonun sağa sola döndüğü sahte bir kamera kaydı
(`tests/fixtures/floor.jsonl`) üzerinde AR kodu baştan sona çalıştırıldı: zemin bulma, halka, çapa ile yerleştirme,
kamera dönerken kedinin yerinde kalması, besleme ve sevme. Gerçek ARCore ise ancak gerçek cihazda denenebilir.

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
- Ana menü/sahiplenme bağlantısı, köpek, yıkama, oyuncaklar, bildirimler, mağaza, aile paneli, hatıra bölümü: plana göre sonraki aşamalarda.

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
