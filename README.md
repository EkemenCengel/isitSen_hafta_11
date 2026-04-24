Ekemen Çengel
22080410024

# İşitSen

İşitSen, işitme engelli bireyler için geliştirilen bir Flutter mobil uygulamasıdır. Uygulama, çevredeki konuşmaları gerçek zamanlı olarak metne dönüştürür, belirli kelime ve hitapları algıladığında titreşimle uyarı verir ve tüm veriyi mümkün olduğunca cihaz üzerinde tutar.

Transkripsiyon işlemi offline çalışır. İnternet yalnızca ilk model indirme aşamasında veya kullanıcı özel bir model URL'si verdiğinde gerekir.

## Öne Çıkan Özellikler

- Offline konuşma-metin dönüşümü
- Türkçe odaklı Whisper tabanlı model desteği
- Canlı altyazı ekranı
- Anahtar kelimeye göre titreşim uyarısı
- Kullanıcı adına veya hitap kalıplarına göre güçlü uyarı
- Büyük yazı boyutu, koyu tema ve yüksek kontrast modu
- 15 dakika, 30 dakika veya hiç saklamama seçenekleriyle yerel geçmiş
- İlk açılışta mikrofon izni ve KVKK/gizlilik onayı akışı
- Varsayılan model dışında özel `ggml` model URL'si tanımlayabilme

## Uygulama Akışı

1. Açılışta splash ekranı çalışır ve onboarding durumu kontrol edilir.
2. İlk kullanımda kullanıcı mikrofon izni verir ve gizlilik metnini onaylar.
3. Seçili Whisper modeli cihazda yoksa model indirme diyaloğu açılır.
4. Canlı ekranda mikrofon başlatılır, ses 4 saniyelik parçalara bölünür ve metne çevrilir.
5. Tespit edilen metin ekranda akarken eşleşen kelimeler için titreşim ve uyarı bandı gösterilir.
6. Kayıt saklama süresi açıksa oturum Hive üzerinde yerel olarak tutulur.

## Kullanılan Teknolojiler

- Flutter
- Dart
- `flutter_riverpod` ile durum yönetimi
- `whisper_flutter_new` ile yerel Whisper entegrasyonu
- `record` ile mikrofon kaydı
- `hive` ve `hive_flutter` ile yerel veri saklama
- `shared_preferences` ile kullanıcı ayarları
- `permission_handler` ile izin yönetimi

## Proje Yapısı

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/
│   └── theme/
├── data/
│   ├── models/
│   └── repositories/
├── providers/
├── services/
└── ui/
    ├── screens/
    └── widgets/
```

Öne çıkan katmanlar:

- `services/`: ses kaydı, Whisper model yönetimi ve titreşim mantığı
- `providers/`: ayarlar, transkripsiyon akışı, model durumu ve kayıt geçmişi
- `data/`: Hive modeli ve kayıt deposu
- `ui/screens/`: splash, onboarding, canlı dinleme, geçmiş ve ayarlar ekranları

## Kurulum

### Gereksinimler

- Flutter SDK
- Android Studio veya Xcode kurulu bir Flutter geliştirme ortamı
- Mikrofon erişimi olan bir cihaz veya emülatör
- Model indirimi için ilk kurulum sırasında internet bağlantısı

### Çalıştırma

```bash
flutter pub get
flutter run
```

## Kullanım Notları

- Varsayılan model `small` olup yaklaşık `466 MB` boyutundadır.
- Ayarlar ekranından `tiny`, `base`, `small` ve `medium` modelleri seçilebilir.
- İstenirse Hugging Face üzerindeki doğrudan bir `ggml-*.bin` dosya URL'si girilerek özel model kullanılabilir.
- Saklama süresi `0` ise oturum geçmişe yazılmaz.
- Geçmiş kayıtları cihazda tutulur; süre dolan kayıtlar uygulama içi temizlik akışında silinir.

## İzinler ve Gizlilik

- Android tarafında mikrofon, titreşim ve ilk model indirme için internet izni kullanılır.
- iOS tarafında mikrofon izni istenir.
- Ses verisi sunucuya gönderilmez; transkripsiyon cihaz üzerinde yapılır.
- Kullanıcı tüm yerel kayıtları ayarlar ekranından silebilir.

## Geliştirme Notları

- Uygulama yalnızca dikey kullanım için yapılandırılmıştır.
- Test klasöründe temel bir smoke test bulunmaktadır.
- Ayrıntılı proje raporu kök dizindeki `isitme_engelli_proje_raporu.docx` dosyasında yer alır.

## Lisans

Bu çalışma eğitim/akademik proje niteliğindedir. Kullanılan Whisper modeli ve ilgili üçüncü taraf paketler kendi lisans koşullarına tabidir.
