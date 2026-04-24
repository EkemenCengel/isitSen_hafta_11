import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/constants/app_constants.dart';

class AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<RecordState>? _stateSubscription;
  Timer? _chunkTimer;
  bool _isRecording = false;
  int _chunkIndex = 0;
  String? _currentChunkPath;
  DateTime? _recordingStartTime;

  bool get isRecording => _isRecording;

  /// Kayıt başlangıç zamanı
  DateTime? get recordingStartTime => _recordingStartTime;

  /// Geçen süre (saniye)
  int get elapsedSeconds {
    if (_recordingStartTime == null) return 0;
    return DateTime.now().difference(_recordingStartTime!).inSeconds;
  }

  /// Geçici dosya dizinini al
  Future<String> _getTempDir() async {
    final dir = await getTemporaryDirectory();
    final audioDir = Directory('${dir.path}/audio_chunks');
    if (!audioDir.existsSync()) {
      audioDir.createSync(recursive: true);
    }
    return audioDir.path;
  }

  /// Mikrofon iznini kontrol et
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  /// Chunk-bazlı kayıt başlat
  /// Her [chunkDuration] saniyede bir WAV dosya yolu döndürür
  Stream<String> startRecording() {
    final controller = StreamController<String>();

    _startRecordingInternal(controller);

    return controller.stream;
  }

  Future<void> _startRecordingInternal(StreamController<String> controller) async {
    if (_isRecording) return;

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      controller.addError('Mikrofon izni verilmedi');
      controller.close();
      return;
    }

    _isRecording = true;
    _chunkIndex = 0;
    _recordingStartTime = DateTime.now();

    // İlk chunk'ı başlat
    await _startNewChunk();

    // Periyodik timer ile chunk'ları yönet
    _chunkTimer = Timer.periodic(
      Duration(seconds: AppConstants.chunkDurationSeconds),
      (timer) async {
        if (!_isRecording) {
          timer.cancel();
          return;
        }

        try {
          // Mevcut kaydı durdur
          final completedPath = await _stopCurrentChunk();

          if (completedPath != null && !controller.isClosed) {
            controller.add(completedPath);
          }

          // Yeni chunk başlat
          if (_isRecording) {
            await _startNewChunk();
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Chunk error: $e');
          }
        }
      },
    );

    // Controller kapanınca temizle
    controller.onCancel = () {
      stopRecording();
    };
  }

  /// Yeni bir chunk kaydı başlat
  Future<void> _startNewChunk() async {
    final tempDir = await _getTempDir();
    _currentChunkPath = '$tempDir/chunk_$_chunkIndex.wav';
    _chunkIndex++;

    const config = RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: AppConstants.audioSampleRate,
      numChannels: AppConstants.audioChannels,
      bitRate: 256000,
    );

    await _recorder.start(config, path: _currentChunkPath!);

    if (kDebugMode) {
      debugPrint('Recording chunk $_chunkIndex to $_currentChunkPath');
    }
  }

  /// Mevcut chunk kaydını durdur ve dosya yolunu döndür
  Future<String?> _stopCurrentChunk() async {
    if (_currentChunkPath == null) return null;

    await _recorder.stop();
    final completedPath = _currentChunkPath;
    _currentChunkPath = null;

    // Dosyanın var olduğunu ve boş olmadığını kontrol et
    if (completedPath != null) {
      final file = File(completedPath);
      if (file.existsSync() && file.lengthSync() > 44) {
        // 44 = WAV header size
        return completedPath;
      }
    }

    return null;
  }

  /// Kaydı tamamen durdur
  Future<String?> stopRecording() async {
    _isRecording = false;
    _chunkTimer?.cancel();
    _chunkTimer = null;

    String? lastChunkPath;

    try {
      // Son chunk'ı kaydet
      lastChunkPath = await _stopCurrentChunk();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Stop recording error: $e');
      }
    }

    _recordingStartTime = null;
    return lastChunkPath;
  }

  /// Geçici dosyaları temizle
  Future<void> cleanupTempFiles() async {
    try {
      final tempDir = await _getTempDir();
      final dir = Directory(tempDir);
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Cleanup error: $e');
      }
    }
  }

  void dispose() {
    _isRecording = false;
    _chunkTimer?.cancel();
    _stateSubscription?.cancel();
    _recorder.dispose();
  }
}
