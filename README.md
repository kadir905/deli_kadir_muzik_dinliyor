# Deli Kadir Müzik Dinliyor

Android cihazdaki yerel müzikleri keşfetmek ve arka planda çalmak için Flutter ile geliştirilmiş, sade ve karanlık temalı bir MP3 oynatıcı.

> Proje sahibi: **ByScienstestKadir**  
> İletişim: **astromoon.1990@gmail.com**

## Özellikler

- Android MediaStore üzerinden cihazdaki müzikleri listeler.
- Android 13 ve üzerindeki `READ_MEDIA_AUDIO`, eski sürümlerde uygun depolama izni akışını kullanır.
- `content://` URI ile scoped storage uyumlu medya erişimi sağlar.
- Oynatma, duraklatma ve parça seçme.
- İlerleme çubuğu ve süre göstergesi.
- Tek parçayı tekrar çalma modu.
- Kulaklık ve sistem medya kontrolleriyle uyumlu oynatma.
- Uygulama ekranda açık değilken foreground audio service ile arka planda oynatma.
- Bildirim panelinde medya kontrolleri.
- Deli Kadir logosu uygulama içi görsel ve Android launcher ikonu olarak kullanılır.
- Hata ve izin durumlarında kullanıcıya anlaşılır bildirimler.

## Ekran görüntüsü / marka

Uygulamanın ana markası `assets/deli_kadir_logo.png` dosyasındadır. Launcher ikonları `flutter_launcher_icons` ile bu kaynaktan üretilir.

## Gereksinimler

- Flutter SDK (proje Dart SDK aralığı: `^3.14.0`)
- Android SDK ve Android Studio
- Android cihaz veya emulator
- Android API 34+ üzerinde test edilmiştir.

Flutter kurulumunu doğrulamak için:

```bash
flutter doctor
```

## Kurulum

Projeyi klonlayıp bağımlılıkları yükleyin:

```bash
git clone https://github.com/kadir905/deli_kadir_muzik_dinliyor.git
cd deli_kadir_muzik_dinliyor
flutter pub get
```

Logo ikonlarını yeniden üretmek için:

```bash
dart run flutter_launcher_icons
```

Bağlı cihazları listelemek ve debug sürümünü çalıştırmak için:

```bash
flutter devices
flutter run
```

## APK oluşturma

Release APK üretmek için:

```bash
flutter build apk --release
```

Oluşan dosya:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Farklı CPU mimarileri için daha küçük APK paketleri üretmek isterseniz:

```bash
flutter build apk --release --split-per-abi
```

## Test ve kalite kontrolü

```bash
flutter analyze --no-fatal-infos
flutter test
```

## Teknik yapı

### Flutter katmanı

- `lib/main.dart`: arayüz, izin akışı, MediaStore kanal çağrısı ve oynatıcı kontrolleri.
- `just_audio`: ses oynatma motoru.
- `just_audio_background`: foreground service, bildirim ve sistem medya kontrolleri.
- `permission_handler`: Android medya izinleri.

### Android katmanı

- `MainActivity`, `AudioServiceActivity` üzerinden çalışır.
- `luma/music` MethodChannel’ı Android MediaStore’dan müzik meta verilerini Flutter’a aktarır.
- Ses dosyaları mutlak dosya yolu ile değil, MediaStore’un `content://` URI’si ile açılır.
- Arka plan oynatma için `AudioService` ve medya tuşu receiver’ı kullanılır.

## İzinler

Uygulama yalnızca cihazdaki yerel müzikleri göstermek için medya erişim izni ister:

- Android 13+: `READ_MEDIA_AUDIO`
- Android 12 ve öncesi: `READ_EXTERNAL_STORAGE`
- Arka plan oynatma: foreground media playback ve wake lock izinleri

İzin verilmezse uygulama çökmez; müzik listesi boş gösterilir ve kullanıcı bilgilendirilir. İzin kalıcı olarak kapatılmışsa Android uygulama ayarlarından tekrar açılabilir.

## Güvenlik yaklaşımı

- Uygulama ağ üzerinden müzik indirmez veya kullanıcı verisini sunucuya göndermez.
- Cleartext HTTP trafiği kapalıdır.
- MediaStore sorgusundan gelen kayıtlar Flutter tarafında tip ve URI biçimi açısından doğrulanır.
- Android tarafında MediaStore sorgusu hatalara karşı yakalanır; hata ayrıntıları kullanıcıya gereksiz dosya yolu sızdırmadan raporlanır.
- `build/`, `.dart_tool/` ve yerel IDE çıktıları kaynak depoya eklenmez.

## Hukuki not

Bu uygulama yalnızca kullanıcının cihazında erişim yetkisi bulunan yerel ses dosyalarını oynatmak üzere tasarlanmıştır. Müzik dosyalarının telif hakları ve kullanım izinleri kullanıcıya aittir. Uygulamayı dağıtırken kullandığınız ses, logo ve diğer içeriklerin lisanslarını kontrol edin.

## Katkı

1. Projeyi fork edin.
2. Yeni bir branch oluşturun.
3. Değişikliklerinizi test edin.
4. Açıklayıcı bir pull request gönderin.

Öneri ve hata bildirimleri için GitHub Issues bölümünü veya `astromoon.1990@gmail.com` adresini kullanabilirsiniz.

## Lisans

Bu depoya özel bir açık kaynak lisansı eklenmedikçe tüm haklar proje sahibine aittir. Kodun yeniden dağıtımı veya ticari kullanımı için proje sahibinden izin alın.
