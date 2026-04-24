import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/whisper_service.dart';
import '../services/audio_recorder_service.dart';
import '../services/vibration_service.dart';
import 'settings_provider.dart';

class TranscriptSegment {
  final String text;
  final bool isFinal;
  final DateTime timestamp;

  const TranscriptSegment({required this.text, required this.isFinal, required this.timestamp});
}

class TranscriptionState {
  final bool isListening;
  final bool isProcessing;
  final List<TranscriptSegment> segments;
  final String interimText;
  final AlertResult currentAlert;
  final int elapsedSeconds;
  final String fullTranscriptText;

  const TranscriptionState({
    this.isListening = false,
    this.isProcessing = false,
    this.segments = const [],
    this.interimText = '',
    this.currentAlert = AlertResult.none,
    this.elapsedSeconds = 0,
    this.fullTranscriptText = '',
  });

  TranscriptionState copyWith({
    bool? isListening,
    bool? isProcessing,
    List<TranscriptSegment>? segments,
    String? interimText,
    AlertResult? currentAlert,
    int? elapsedSeconds,
    String? fullTranscriptText,
  }) {
    return TranscriptionState(
      isListening: isListening ?? this.isListening,
      isProcessing: isProcessing ?? this.isProcessing,
      segments: segments ?? this.segments,
      interimText: interimText ?? this.interimText,
      currentAlert: currentAlert ?? this.currentAlert,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      fullTranscriptText: fullTranscriptText ?? this.fullTranscriptText,
    );
  }
}

class TranscriptionNotifier extends Notifier<TranscriptionState> {
  StreamSubscription<String>? _chunkSubscription;
  Timer? _elapsedTimer;
  Timer? _alertDismissTimer;

  /// Aynı anda birden fazla transkripsiyon çalışmasın; aksi halde
  /// mobil cihazda isolate yığılması, bellek tüketimi ve donma olur.
  bool _transcribingInFlight = false;

  @override
  TranscriptionState build() => const TranscriptionState();

  WhisperService get _whisperService => ref.read(whisperServiceProvider);
  AudioRecorderService get _audioService => ref.read(audioRecorderServiceProvider);
  VibrationService get _vibrationService => ref.read(vibrationServiceProvider);

  Future<void> startListening() async {
    if (state.isListening) return;
    if (!_whisperService.isModelReady) {
      throw Exception('Whisper modeli henüz hazır değil');
    }

    state = const TranscriptionState(isListening: true);

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
    });

    final chunkStream = _audioService.startRecording();
    _chunkSubscription = chunkStream.listen(_onChunkReady, onError: (e) {
      if (kDebugMode) debugPrint('Audio stream error: $e');
    });
  }

  Future<void> _onChunkReady(String chunkPath) async {
    if (!state.isListening) {
      _safeDelete(chunkPath);
      return;
    }
    // Bir transkripsiyon hâlâ devam ediyorsa bu chunk'ı düşür (drop frame);
    // aksi takdirde cihaz donar veya OOM olur.
    if (_transcribingInFlight) {
      if (kDebugMode) debugPrint('Chunk dropped (busy): $chunkPath');
      _safeDelete(chunkPath);
      return;
    }

    _transcribingInFlight = true;
    state = state.copyWith(isProcessing: true, interimText: 'İşleniyor...');

    try {
      final raw = await _whisperService.transcribeChunk(chunkPath);
      final text = _cleanWhisperOutput(raw);
      if (text.isNotEmpty && state.isListening) {
        final segment = TranscriptSegment(
            text: text, isFinal: true, timestamp: DateTime.now());
        final updatedSegments = [...state.segments, segment];
        final fullText = updatedSegments.map((s) => s.text).join(' ');
        state = state.copyWith(
            segments: updatedSegments,
            interimText: '',
            isProcessing: false,
            fullTranscriptText: fullText);
        _checkVibration(text);
      } else {
        state = state.copyWith(isProcessing: false, interimText: '');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Transcription error: $e');
      state = state.copyWith(isProcessing: false, interimText: '');
    } finally {
      _transcribingInFlight = false;
      _safeDelete(chunkPath);
    }
  }

  void _safeDelete(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  /// Whisper bazen `[BLANK_AUDIO]`, `(Music)`, `[ Sessizlik ]` gibi
  /// meta işaretler döndürür. Bunları kullanıcıya yazı olarak göstermeyiz.
  String _cleanWhisperOutput(String raw) {
    var t = raw;
    t = t.replaceAll(RegExp(r'\[[^\]]*\]'), '');
    t = t.replaceAll(RegExp(r'\([^\)]*\)'), '');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Sadece noktalama kaldıysa boş say
    if (RegExp(r'^[\s\.\,\?\!\-\*]+$').hasMatch(t)) return '';
    return t;
  }

  Future<void> _checkVibration(String text) async {
    final settings = ref.read(settingsProvider);
    final result = await _vibrationService.processText(
      text: text,
      alertKeywords: settings.alertKeywords,
      userName: settings.userName,
    );
    if (result.type != VibrationAlertType.none) {
      state = state.copyWith(currentAlert: result);
      _alertDismissTimer?.cancel();
      _alertDismissTimer = Timer(const Duration(seconds: 5), () {
        state = state.copyWith(currentAlert: AlertResult.none);
      });
    }
  }

  Future<String> stopListening() async {
    if (!state.isListening) return state.fullTranscriptText;
    _chunkSubscription?.cancel();
    _elapsedTimer?.cancel();
    _alertDismissTimer?.cancel();

    final lastChunkPath = await _audioService.stopRecording();
    if (lastChunkPath != null) {
      try {
        final text = await _whisperService.transcribeChunk(lastChunkPath);
        if (text.isNotEmpty) {
          final segment = TranscriptSegment(text: text, isFinal: true, timestamp: DateTime.now());
          final updatedSegments = [...state.segments, segment];
          state = state.copyWith(segments: updatedSegments, fullTranscriptText: updatedSegments.map((s) => s.text).join(' '));
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Final chunk error: $e');
      }
    }

    final fullText = state.fullTranscriptText;
    state = state.copyWith(isListening: false, isProcessing: false, interimText: '', currentAlert: AlertResult.none);
    await _audioService.cleanupTempFiles();
    return fullText;
  }

  void dismissAlert() {
    state = state.copyWith(currentAlert: AlertResult.none);
    _alertDismissTimer?.cancel();
  }
}

// ── Provider tanımları ──────────────────────────────────────
final whisperServiceProvider = Provider<WhisperService>((ref) => WhisperService());

final audioRecorderServiceProvider = Provider<AudioRecorderService>((ref) {
  final service = AudioRecorderService();
  ref.onDispose(() => service.dispose());
  return service;
});

final vibrationServiceProvider = Provider<VibrationService>((ref) => VibrationService());

final transcriptionProvider = NotifierProvider<TranscriptionNotifier, TranscriptionState>(
  TranscriptionNotifier.new,
);
