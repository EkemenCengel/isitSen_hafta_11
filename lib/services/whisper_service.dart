import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whisper_flutter_new/whisper_flutter_new.dart';

import '../core/constants/app_constants.dart';

/// Whisper tabanlı, tamamen offline çalışan Türkçe konuşma → metin servisi.
///
/// Cihaz belleğinde `ggml-<modelName>.bin` dosyası olmadığında
/// kendisi indirir, dosyanın gerçekten tam indirildiğini doğrular,
/// sonra native whisper.cpp katmanını transkripsiyon için kullanır.
class WhisperService {
  Whisper? _whisper;
  bool _isModelReady = false;
  String _currentModelName = AppConstants.whisperModelDefault;
  String? _customModelUrl;

  bool get isModelReady => _isModelReady;
  String get currentModelName => _currentModelName;

  /// Model dizinini al (Android için app support, iOS için library)
  Future<String> _getModelDir() async {
    final Directory dir = Platform.isAndroid
        ? await getApplicationSupportDirectory()
        : await getLibraryDirectory();
    return dir.path;
  }

  /// Kullanılacak modelin yerel dosya yolu
  Future<String> getModelPath() async {
    final modelDir = await _getModelDir();
    return '$modelDir/ggml-$_currentModelName.bin';
  }

  /// Modelin indirileceği uzak URL
  String _buildDownloadUrl() {
    if (_customModelUrl != null && _customModelUrl!.isNotEmpty) {
      return _customModelUrl!;
    }
    return '${AppConstants.whisperDownloadHost}/ggml-$_currentModelName.bin';
  }

  /// Model dosyasının var olup olmadığını ve geçerli büyüklükte olduğunu kontrol et
  Future<bool> checkModelExists() async {
    final path = await getModelPath();
    final file = File(path);
    if (!file.existsSync()) {
      _isModelReady = false;
      return false;
    }
    // Çok küçük bir dosya indirme yarıda kalmıştır; geçerli kabul etme.
    final size = file.lengthSync();
    final ok = size > 10 * 1024 * 1024; // en az 10 MB
    _isModelReady = ok;
    return ok;
  }

  /// Ayarlardan gelen tercihleri uygula (henüz indirme yapmaz)
  void configure({required String modelName, String? customModelUrl}) {
    _currentModelName = modelName;
    _customModelUrl = (customModelUrl ?? '').trim().isEmpty
        ? null
        : customModelUrl!.trim();
    _isModelReady = false;
    _whisper = null;
  }

  /// Modeli indir ve native Whisper nesnesini hazırla.
  /// [onProgress] 0.0 – 1.0 arası yüzdeyle gelir.
  Future<void> initModel({
    void Function(double)? onProgress,
    void Function(int downloaded, int? total)? onBytes,
  }) async {
    try {
      // 1) Yerelde model var mı?
      if (!await checkModelExists()) {
        onProgress?.call(0.01);
        await _downloadModel(onProgress: onProgress, onBytes: onBytes);
      } else {
        onProgress?.call(1.0);
      }

      // 2) Native Whisper nesnesini hazırla. Özel URL kullanıldığında
      //    dosya zaten doğru yoldadır; paketin kendi indirmesine düşmeyiz.
      _whisper = Whisper(
        model: _modelEnumFromName(_currentModelName),
        downloadHost: AppConstants.whisperDownloadHost,
      );

      _isModelReady = await checkModelExists();
      if (!_isModelReady) {
        throw Exception('Model indirme tamamlanamadı');
      }

      if (kDebugMode) {
        final size = await getModelSizeMB();
        debugPrint(
            'Whisper modeli hazır: $_currentModelName (${size.toStringAsFixed(1)} MB)');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Whisper init error: $e');
      _isModelReady = false;
      rethrow;
    }
  }

  /// whisper_flutter_new enum'ına eşleme
  WhisperModel _modelEnumFromName(String name) {
    switch (name) {
      case 'tiny':
        return WhisperModel.tiny;
      case 'base':
        return WhisperModel.base;
      case 'medium':
        return WhisperModel.medium;
      case 'small':
      default:
        return WhisperModel.small;
    }
  }

  /// Model dosyasını progress ile indirir
  Future<void> _downloadModel({
    void Function(double)? onProgress,
    void Function(int downloaded, int? total)? onBytes,
  }) async {
    final url = _buildDownloadUrl();
    final destPath = await getModelPath();
    final tempPath = '$destPath.part';

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);

    try {
      final uri = Uri.parse(url);
      final request = await client.getUrl(uri);
      request.headers.set('User-Agent', 'IsitsenApp/1.0');
      final response = await request.close();

      if (response.statusCode != 200) {
        throw Exception(
            'Model indirilemedi (HTTP ${response.statusCode}). URL: $url');
      }

      final total = response.contentLength; // -1 olabilir
      final tempFile = File(tempPath);
      if (tempFile.existsSync()) tempFile.deleteSync();
      final raf = tempFile.openSync(mode: FileMode.write);

      int downloaded = 0;
      await for (final chunk in response) {
        raf.writeFromSync(chunk);
        downloaded += chunk.length;
        if (total > 0) {
          onProgress?.call((downloaded / total).clamp(0.0, 1.0));
        }
        onBytes?.call(downloaded, total > 0 ? total : null);
      }
      await raf.close();

      if (downloaded < 10 * 1024 * 1024) {
        tempFile.deleteSync();
        throw Exception('İndirilen model dosyası çok küçük, bozulmuş olabilir');
      }

      // Başarılı: geçici dosyayı hedef yola taşı
      final finalFile = File(destPath);
      if (finalFile.existsSync()) finalFile.deleteSync();
      tempFile.renameSync(destPath);
      onProgress?.call(1.0);
    } finally {
      client.close(force: true);
    }
  }

  /// Ses dosyasını transkribe et
  Future<String> transcribeChunk(String audioPath) async {
    if (_whisper == null || !_isModelReady) {
      throw Exception('Whisper modeli hazır değil');
    }
    try {
      final response = await _whisper!.transcribe(
        transcribeRequest: TranscribeRequest(
          audio: audioPath,
          isTranslate: false, // direkt Türkçe
          isNoTimestamps: true,
          splitOnWord: false,
          language: AppConstants.whisperLanguage,
        ),
      );
      return response.text.trim();
    } catch (e) {
      if (kDebugMode) debugPrint('Transcription error: $e');
      return '';
    }
  }

  /// Model dosyasını sil
  Future<void> deleteModel() async {
    final path = await getModelPath();
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    _isModelReady = false;
    _whisper = null;
  }

  /// Model boyutunu MB cinsinden getir
  Future<double> getModelSizeMB() async {
    final path = await getModelPath();
    final file = File(path);
    if (file.existsSync()) {
      return file.lengthSync() / (1024 * 1024);
    }
    return 0;
  }

  void dispose() {
    _whisper = null;
    _isModelReady = false;
  }
}
