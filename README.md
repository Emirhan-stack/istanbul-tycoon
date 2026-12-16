# İstanbul Tycoon

**İstanbul Tycoon**, Flutter ve Flame ile geliştirilen; harita yönetimi ile stilize 2.5D sürüşü birleştiren mobil tycoon oyunudur.

Oyuncu Kadıköy'de **₺25.000** ve eski bir sedanla bireysel şoför olarak başlar; taksi, kurye ve araç teslimat görevleriyle para ve itibar kazanarak kendi şubelerini kurar, araç filosu ve çalışanlar yönetir.

## Teknoloji Yığını

- **Arayüz ve Ekonomi:** Flutter + `flutter_riverpod`
- **Harita:** `maplibre_gl` + OpenFreeMap (ve internetsiz kullanım için stilize İstanbul harita görünümü + gömülü GeoJSON verisi)
- **2.5D Sürüş Motoru:** `flame`
- **Yerel Kayıt:** `shared_preferences`
- **CI / APK Derleme:** GitHub Actions (`.github/workflows/build-apk.yml`)

## Proje Yapısı

```text
.github/                  # GitHub Actions APK derleme workflow'u
android_widget_template/  # CI sırasında Android runner'a uygulanan manifest şablonu
assets/                   # Gömülü harita GeoJSON ve oyun varlıkları
lib/
  data/                   # Başlangıç semtleri, araç kataloğu, dinamik görev üretici
  game/                   # Flame 2.5D perspektif sürüş sahnesi
  models/                 # District, Vehicle, Employee, Branch, JobOffer, GameState
  screens/                # Harita, Görevler, Sürüş, Garaj, İşletme, Özet
  services/               # Ekonomi motoru ve çevrimdışı kâr simülasyonu
  state/                  # Riverpod GameController
test/                     # Ekonomi motoru birim testleri
```

## GitHub Actions ile APK Alma

Yerel bilgisayarda Flutter / Android SDK kurulu olmadan derleme almak için:

1. Projeyi GitHub deposuna pushlayın.
2. **Actions → Build Android APK** iş akışının tamamlanmasını bekleyin (`flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`).
3. İş akışı çıktılarından `istanbul-tycoon-debug-apk` dosyasını indirin.
