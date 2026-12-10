<p align="center">
  <img src="Resources/icon-1024.png" width="128" height="128" alt="ADBroom ikonu">
</p>

<h1 align="center">ADBroom</h1>

<p align="center">
  <b>Android TV</b>'ni Mac'ten yönet: kumanda, ekran, uygulamalar ve güvenli debloat.
</p>

<p align="center">
  <a href="https://github.com/tahsingibi/adbroom/releases/latest"><img src="https://img.shields.io/github/v/release/tahsingibi/adbroom?label=s%C3%BCr%C3%BCm&color=1ea86b" alt="Son sürüm"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-111" alt="Universal">
  <img src="https://img.shields.io/badge/SwiftUI-native-F05138?logo=swift&logoColor=white" alt="SwiftUI">
</p>

<p align="center">
  <a href="https://github.com/tahsingibi/adbroom/releases/latest"><b>İndir (DMG)</b></a>
  &nbsp;·&nbsp; <a href="https://adbroom.sungur.dev">Web sitesi</a>
  &nbsp;·&nbsp; <a href="https://github.com/tahsingibi/adbroom-launcher">TV Launcher</a>
  &nbsp;·&nbsp; <b>Türkçe</b> · <a href="README.en.md">English</a>
</p>

---

## Özellikler
- **Kumanda:** uygulamanın kendisi tek parça bir kumanda; yön halkası, ses, kanal, Kaynak, medya, güç, Mac klavyesinden kısayollar ve TV'ye metin yazma. Diğer bölümler kumandanın yanından kayan bir panelde açılır
- **Ekran:** scrcpy ile TV'yi sesli/görüntülü izleme, kalite seçenekleri, PNG ekran görüntüsü
- **Uygulamalar:** APK ve bölünmüş APK yükleme, ad/paket araması, açma/durdurma, varsayılan ana ekran seçimi
- **Güvenli debloat:** gereksiz paketleri yalnızca kapatır (`pm disable-user`), asla silmez; kritik paketler TV'den canlı tespit edilip kilitlenir, her şey tek tıkla geri gelir
- **Launcher editörü:** [ADBroom Launcher](https://github.com/tahsingibi/adbroom-launcher)'ı kurma/güncelleme; sıralama, favoriler, koleksiyonlar, görünüm ve modüller, JSON yedek
- **Sistem:** RAM, depolama, önbellek temizleme, yeniden başlatma, TV animasyon hızı
- **Güncellemeler:** GitHub'dan günlük kontrol; indirilen her paket SHA-256 ile doğrulanır
- Türkçe ve İngilizce arayüz

## Kurulum
1. [Son sürümden](https://github.com/tahsingibi/adbroom/releases/latest) DMG'yi indir, ADBroom'u Uygulamalar'a sürükle.
2. İlk açılışta macOS "açılamıyor" derse: Sistem Ayarları › Gizlilik ve Güvenlik › **Yine de Aç**
   (ADBroom notarize edilmedi; bir kere yapman yeterli).
3. TV araçlarını kur:
   ```sh
   brew install android-platform-tools scrcpy
   ```

**TV'de bir kere:**
- Ayarlar › Cihaz Tercihleri › Hakkında › **Derleme**'ye 7 kez bas
- Geliştirici seçenekleri › **USB hata ayıklama**'yı (bazı TV'lerde ağ / kablosuz hata ayıklama) aç
- Mac ve TV aynı ağda olsun. Kumandanın üstündeki ekrana dokun, TV'nin IP'sini yaz, **Bağlan**'a bas ve TV'deki izni onayla.
- TV eşleştirme kodu istiyorsa (Android 11+) önce bağlantı simgesiyle eşleştir, sonra TV'nin gösterdiği IP:port'a bağlan.

## Launcher
ADBroom Launcher ayrı bir üründür; kendi reposu, sürümleri ve APK'sı vardır:
**[tahsingibi/adbroom-launcher](https://github.com/tahsingibi/adbroom-launcher)**. Mac uygulaması olmadan da çalışır.

Kumandanın altındaki **Launcher** tuşu APK'yı GitHub'dan indirir, SHA-256'yı doğrular ve ADB ile kurar. Editörde düzenleyip
**TV'ye kaydet** ile uygula. TV bağlı değilken **Genel › Hakkında › Launcher APK indir** dosyayı kaydeder.

<details>
<summary><b>Kumanda kısayolları</b></summary>

| | |
|---|---|
| ← ↑ → ↓ | gezin |
| Enter | OK |
| ⌫ | geri |
| H | ana ekran |
| Boşluk | oynat / duraklat |
| = / − | ses |
| ] / [ | kanal |
| M | sessiz |
</details>

<details>
<summary><b>Neleri yapamıyor?</b></summary>

- Anten, HDMI ve DRM'li içerik izlemede siyah görünür.
- Zayıf TV'lerde izleme takılabilir; düşük kaliteyi seç. Ses için Android 11+ gerekir.
- Derin uykudan açma TV'nin Wake-on-LAN desteğine bağlıdır.
- Bazı fabrika servisleri kapatılsa da yeniden başlayabilir; root olmadan durdurulamaz.
- Varsayılan ana ekran, HDMI ve medya desteği TV üreticisinin API'lerine bağlıdır.
</details>

## Geliştirme
```sh
./build.sh                         # build/ADBroom.app (universal)
./build.sh --dmg                   # ayrıca dist/ADBroom-<sürüm>.dmg ve .sha256
swift scripts/make-icon.swift Resources/icon-1024.png   # ikonu yeniden üret
```

Xcode veya Command Line Tools yeterli. Başarısız derleme önceki doğrulanmış uygulamayı korur.

Testler:
```sh
mkdir -p build/.module-cache
swiftc -swift-version 5 -module-cache-path build/.module-cache Sources/L10n.swift Sources/UpdateClient.swift \
  Sources/UpdateModel.swift Sources/LauncherDownload.swift Tests/UpdatesTests.swift -o build/updates-tests
build/updates-tests          # --live: GitHub'a karşı canlı kontrol
```

| Klasör | İçerik |
|---|---|
| `Sources` | SwiftUI uygulaması, ADB bağlantısı, launcher köprüsü |
| `Resources` | uygulama ikonu |
| `Tests` | güncelleme/indirme ve launcher protokol testleri |
| `scripts` | ikon üretici, yayın betikleri |
| `site` | adbroom.sungur.dev landing sayfası (statik, derleme yok) |
| `docs` | [yayın rehberi](docs/RELEASING.md) |

**Sürüm yayınlamak:** `VERSION`, `BUILD_NUMBER` ve `CHANGELOG.md`'yi güncelle, `main`'i gönder, sonra
`./scripts/release.sh` (taslak) ya da `./scripts/release.sh --publish`. Betik `ADBroom-<sürüm>.dmg`, sağlama toplamı ve
sabit adlı `ADBroom.dmg` kopyasını yükler. Site indirme düğmeleri son sürümü GitHub'dan kendisi bulur; yeni sürümde
siteye dokunmak gerekmez.

## Lisans ve notlar
- [MIT](LICENSE). Ekran izleme [scrcpy](https://github.com/Genymobile/scrcpy) ile yapılır.
- TV temizleme akışı [Mert Çobanov'un rehberinden](https://tv.cobanov.dev/) yola çıkar.
- ADBroom; Google, Android veya TV üreticileriyle bağlantılı değildir. Android ve Android TV, Google LLC'nin markalarıdır.

Yapan: [Tahsin Sungur](https://sungur.dev). İşine yaradıysa [bir kahve ısmarlayabilirsin](https://buymeacoffee.com/tahsingibi).
