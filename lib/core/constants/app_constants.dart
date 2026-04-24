class AppConstants {
  AppConstants._();

  // ── Uygulama Bilgileri ─────────────────────────────────────
  static const String appName = 'İşitSen';
  static const String appVersion = '1.0.0';
  static const String appDescription =
      'İşitme engelli bireyler için gerçek zamanlı, tamamen offline çalışan konuşma-metin dönüştürme uygulaması';

  // ── Whisper / distil-whisper-tr Offline Model ──────────────
  // Uygulama cihaz üstünde çalışan Whisper tabanlı offline bir
  // STT kullanır. Varsayılan olarak "small" boyutlu çok dilli
  // ggml modelini Hugging Face üzerinden indirir.
  //
  // Kullanıcı ayarlardan aşağıdaki seçenekler arasından seçim yapabilir:
  //   - tiny   (~75 MB)   — en hızlı, düşük doğruluk
  //   - base   (~142 MB)  — dengeli
  //   - small  (~466 MB)  — Türkçe için önerilen (varsayılan)
  //
  // "distil-whisper-tr" gibi özel Türkçe fine-tuned bir ggml
  // modeline geçmek isteyen geliştiriciler, aşağıdaki
  // `customModelUrl` alanını kullanabilir. Tanımlandığında,
  // o url cihazın uygulama destek dizinine `ggml-custom.bin`
  // olarak indirilir ve tüm transkripsiyonlarda kullanılır.
  static const String whisperDownloadHost =
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main';
  static const String whisperLanguage = 'tr';

  /// Model dosyasının tanımlı adı (ggml-modelName.bin biçiminde)
  static const String whisperModelDefault = 'small';

  /// Özel (ör. distil-whisper-tr) bir ggml modeli kullanmak isteyen
  /// kullanıcıların ayarlardan girebileceği Hugging Face ham dosya
  /// URL'si (`.bin`). Boş bırakılırsa varsayılan Whisper modeli kullanılır.
  static const String defaultCustomModelUrl = '';

  // ── Audio Kayıt ────────────────────────────────────────────
  static const int audioSampleRate = 16000;
  static const int audioChannels = 1; // mono
  static const int chunkDurationSeconds = 4; // her chunk süresi
  static const double chunkOverlapSeconds = 0.5; // overlap süresi

  // ── Font Boyutu ────────────────────────────────────────────
  static const double fontSizeMin = 18.0;
  static const double fontSizeMax = 36.0;
  static const double fontSizeDefault = 22.0;

  // ── Kayıt Süresi Seçenekleri (dakika) ──────────────────────
  static const int recordDuration15Min = 15;
  static const int recordDuration30Min = 30;
  static const int recordDurationNone = 0; // Kaydetme yok

  // ── Varsayılan Anahtar Kelimeler ───────────────────────────
  static const List<String> defaultAlertKeywords = [
    'dikkat',
    'tehlike',
    'dur',
    'acil',
    'yangın',
    'yardım',
  ];

  // ── Varsayılan Hitap İfadeleri ─────────────────────────────
  static const List<String> defaultAddressTerms = [
    'hey',
    'siz',
    'sen',
    'beyefendi',
    'hanımefendi',
  ];

  // ── Hive Box İsimleri ──────────────────────────────────────
  static const String hiveTranscriptsBox = 'transcripts';
  static const String hiveSettingsBox = 'settings';

  // ── SharedPreferences Keys ─────────────────────────────────
  static const String prefOnboardingCompleted = 'onboarding_completed';
  static const String prefFontSize = 'font_size';
  static const String prefDarkMode = 'dark_mode';
  static const String prefUserName = 'user_name';
  static const String prefAlertKeywords = 'alert_keywords';
  static const String prefRecordDuration = 'record_duration';
  static const String prefVibrationEnabled = 'vibration_enabled';
  static const String prefWhisperModel = 'whisper_model_name';
  static const String prefCustomModelUrl = 'custom_model_url';
  static const String prefHighContrast = 'high_contrast';

  // ── KVKK / Gizlilik Metni ─────────────────────────────────
  static const String privacyText = '''
İşitSen Gizlilik Aydınlatma Metni

Bu uygulama, işitme engelli bireylerin günlük iletişimini kolaylaştırmak amacıyla geliştirilmiştir.

Veri İşleme Politikası:
• Konuşma tanıma tamamen cihazınızda (offline) çalışır; sesiniz hiçbir sunucuya gönderilmez.
• Konuşma metni (transkript) yalnızca cihazınızda saklanır.
• Kayıtlar, seçtiğiniz süre sonunda otomatik olarak silinir (15 / 30 dakika veya hiç).
• Hiçbir kişisel veri üçüncü taraflarla paylaşılmaz.
• İstediğiniz zaman tüm verilerinizi silebilirsiniz.

Mikrofon İzni:
Uygulama, konuşmaları metne dönüştürebilmek için mikrofon erişimine ihtiyaç duyar. Mikrofon verisi yalnızca cihaz üzerinde işlenir.

Model İndirme:
İlk açılışta Whisper tabanlı Türkçe destekli offline bir model (yaklaşık 75–500 MB) cihazınıza indirilir. İndirme tamamlandıktan sonra uygulama internetsiz çalışır.

KVKK Kapsamında Haklarınız:
• Verilerinize erişim hakkı
• Verilerinizin düzeltilmesini isteme hakkı
• Verilerinizin silinmesini isteme hakkı
''';
}
