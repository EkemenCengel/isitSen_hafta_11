import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/whisper_service.dart';
import 'settings_provider.dart';
import 'transcription_provider.dart';

/// Model durumu
enum ModelDownloadStatus {
  checking,
  notDownloaded,
  downloading,
  ready,
  error,
}

class ModelState {
  final ModelDownloadStatus status;
  final double progress; // 0.0 – 1.0
  final int downloadedBytes;
  final int? totalBytes;
  final double sizeMB;
  final String? errorMessage;
  final String modelName;

  const ModelState({
    this.status = ModelDownloadStatus.checking,
    this.progress = 0.0,
    this.downloadedBytes = 0,
    this.totalBytes,
    this.sizeMB = 0,
    this.errorMessage,
    this.modelName = 'small',
  });

  ModelState copyWith({
    ModelDownloadStatus? status,
    double? progress,
    int? downloadedBytes,
    int? totalBytes,
    double? sizeMB,
    String? errorMessage,
    String? modelName,
    bool clearError = false,
  }) {
    return ModelState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      sizeMB: sizeMB ?? this.sizeMB,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      modelName: modelName ?? this.modelName,
    );
  }
}

class ModelStateNotifier extends Notifier<ModelState> {
  @override
  ModelState build() => const ModelState();

  WhisperService get _whisperService => ref.read(whisperServiceProvider);

  /// Ayarlardaki tercihleri servise uygular
  void _applySettings() {
    final s = ref.read(settingsProvider);
    _whisperService.configure(
      modelName: s.whisperModelName,
      customModelUrl: s.customModelUrl,
    );
    state = state.copyWith(modelName: s.whisperModelName);
  }

  Future<void> checkModel() async {
    _applySettings();
    state = state.copyWith(status: ModelDownloadStatus.checking, clearError: true);
    try {
      final exists = await _whisperService.checkModelExists();
      final size = await _whisperService.getModelSizeMB();
      state = state.copyWith(
        status: exists
            ? ModelDownloadStatus.ready
            : ModelDownloadStatus.notDownloaded,
        sizeMB: size,
        progress: exists ? 1.0 : 0.0,
      );
      if (exists) {
        // Yerel model var; whisper native nesnesini hemen hazırla
        await _whisperService.initModel();
      }
    } catch (e) {
      state = state.copyWith(
        status: ModelDownloadStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> downloadAndInitModel() async {
    _applySettings();
    state = state.copyWith(
      status: ModelDownloadStatus.downloading,
      progress: 0.0,
      downloadedBytes: 0,
      totalBytes: null,
      clearError: true,
    );

    try {
      await _whisperService.initModel(
        onProgress: (p) {
          state = state.copyWith(progress: p);
        },
        onBytes: (d, t) {
          state = state.copyWith(downloadedBytes: d, totalBytes: t);
        },
      );
      final size = await _whisperService.getModelSizeMB();
      state = state.copyWith(
        status: ModelDownloadStatus.ready,
        progress: 1.0,
        sizeMB: size,
      );
    } catch (e) {
      state = state.copyWith(
        status: ModelDownloadStatus.error,
        errorMessage: 'Model indirme hatası: $e',
      );
    }
  }

  Future<void> deleteModel() async {
    try {
      await _whisperService.deleteModel();
      state = state.copyWith(
        status: ModelDownloadStatus.notDownloaded,
        progress: 0,
        sizeMB: 0,
      );
    } catch (e) {
      state = state.copyWith(
        status: ModelDownloadStatus.error,
        errorMessage: e.toString(),
      );
    }
  }
}

final modelStateProvider = NotifierProvider<ModelStateNotifier, ModelState>(
  ModelStateNotifier.new,
);
