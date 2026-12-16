# Alabaş 🐾

İş yoldaşların açıq qalmış Teams hesabından hamıya qonaqlıq söz verməsin deyə Mac-in menyu sətrində yaşayan 3D keşikçi.

[Apple silicon üçün yüklə](https://github.com/Alilock/alabash/releases/latest) · [English](README.md) · [Layihəyə qoşul](CONTRIBUTING.md)

![Alabaşın keşik çəkməsi və qapının bağlanması](docs/patrol.gif)

**Alabaş qısa fasilələr və ofis zarafatları üçündür.** Tətbiqi məcburi bağlamaq və örtüyü keçmək mümkündür. Məxfi məlumatların açıqdırsa, **Control–Command–Q** ilə Mac-i kilidlə.

## Başlamaq üçün

macOS 14 və ya daha yeni sistemdə DMG-ni aç, Alabash tətbiqini Applications qovluğuna köçür. Paket lokal imzalanıb. Apple notarizasiyasından keçmədiyi üçün macOS açılışı bloklaya bilər. Mənbə kodundan da yığa bilərsən.

Pəncə menyusunda göz işarəsi ilə səhnələri və hürmə səsini sına. Kamera könüllüdür. Profil yaratmaq üçün **Ayarlar → Kamera** bölməsini aç.

| Rejim | Necə işləyir |
| --- | --- |
| Əl ilə | **İndi ekranı ört** düyməsini bas və ya ayarlarda ⌃⌥⌘G qısayolunu aktivləşdir. |
| Dərhal | Taymer bitəndə və aktiv kamera səni tanımayanda qapı bütün monitorlarda bağlanır. Kamerasız rejimdə taymer kifayətdir. |
| İlk toxunuşda | Ekran görünür. Şəffaf örtük hazır olanda ilk toxunuşu Alabaş tutur. Kamera aktivdirsə, səni yoxlayır. |

Taymer və ilkin kamera yoxlaması tamamlanana qədər kompüter açıq qalır. Başqa tətbiq klaviatura fokusunu ala bilər. Qapı bağlandıqdan sonra **Return** ilə macOS təsdiqini başlat. Alabaş parolu görmür.

**Ümumi** bölməsində 5 hazır mesajdan birini seç və ya öz mesajını yaz. Səsi, taymeri, qısayolu, girişdə başlamağı və Mac-i 15 dəqiqə oyaq saxlamağı da oradan idarə et. Pəncə menyusundan mühafizəyə 5, 15 və ya 30 dəqiqəlik fasilə verə bilərsən.

## Məxfilik və yeniləmələr

- Kamera kadrları saxlanmır və serverə göndərilmir. Rəqəmsal üz profili bu Mac-in Keychain yaddaşında qalır. Silmək üçün **Ayarlar → Kamera → Profili sil** seç.
- **Məni tanıyanda aç** yalnız şəffaf örtüyü götürür. Adi kamera foto və ya videoya aldana bilər. İnsan görünürsə, amma üz aydın deyilsə, ilk toxunuşdan sonra örtük girişi tutaraq 5 saniyəyədək gözləyir. Üz yenə aydınlaşmasa, qapı səssiz bağlanır.
- **Ayarlar → Haqqında → Yeniləmələri yoxla** düyməsi GitHub-a müraciət edir. Gündəlik yoxlama seçimlidir. Yeni versiya çıxanda **Yenilə** keçidi GitHub Releases səhifəsini açır. Alabaşdan çıx, yeni tətbiqi əvvəlkinin yerinə köçür və aç. macOS yenidən kamera və ya Keychain icazəsi istəyə bilər.

## Mənbə kodundan yığmaq

Xcode quraşdırıldıqdan sonra repo qovluğunda `./make.sh .build/Alabash.app` və sonra `open .build/Alabash.app` işlət. DMG üçün `./package.sh` istifadə et.

**Pull request-lərə açığıq!** Yeni mesajlar, tərcümələr, əlçatanlıq və xəta düzəlişləri üçün [bələdçiyə bax](CONTRIBUTING.md).

Kod, orijinal it modeli və sintez edilmiş səs [MIT](LICENSE), OpenCV Zoo SFace modelinin Core ML versiyası isə [Apache 2.0](SFace-LICENSE.txt) lisenziyası ilə paylaşılır.
