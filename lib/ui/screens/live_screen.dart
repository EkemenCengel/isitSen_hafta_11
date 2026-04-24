import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../data/models/transcript_record.dart';
import '../../providers/transcription_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/model_state_provider.dart';
import '../../providers/recording_history_provider.dart';
import '../../services/vibration_service.dart';
import '../widgets/model_download_dialog.dart';

class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({super.key});

  @override
  ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends ConsumerState<LiveScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _pulseController;
  late AnimationController _bannerController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _bannerAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _bannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _bannerAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _bannerController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pulseController.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _toggleListening() async {
    final transcription = ref.read(transcriptionProvider);
    final modelState = ref.read(modelStateProvider);

    if (transcription.isListening) {
      // Durdur
      final fullText =
          await ref.read(transcriptionProvider.notifier).stopListening();

      // Kaydet (eğer ayarlanmışsa)
      final settings = ref.read(settingsProvider);
      if (settings.recordDurationMinutes > 0 && fullText.isNotEmpty) {
        final record = TranscriptRecord(
          id: const Uuid().v4(),
          text: fullText,
          createdAt: DateTime.now(),
          durationSeconds: transcription.elapsedSeconds,
          sessionTitle:
              'Oturum ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        );
        await ref.read(recordingHistoryProvider.notifier).saveSession(record);
      }
      return;
    }

    // Başlatmadan önce izin ve model hazır mı kontrol et
    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mikrofon izni verilmedi'),
            backgroundColor: AppColors.alertRed,
          ),
        );
      }
      return;
    }

    // Model hazır değilse önce indirme dialog'unu göster
    if (modelState.status != ModelDownloadStatus.ready) {
      await _showModelDownloadDialog();
      final newState = ref.read(modelStateProvider);
      if (newState.status != ModelDownloadStatus.ready) return; // iptal/hata
    }

    try {
      await ref.read(transcriptionProvider.notifier).startListening();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: AppColors.alertRed,
          ),
        );
      }
    }
  }

  Future<void> _showModelDownloadDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const ModelDownloadDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transcription = ref.watch(transcriptionProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = settings.isDarkMode;

    // Alert banner kontrolü
    if (transcription.currentAlert.type != VibrationAlertType.none) {
      _bannerController.forward();
    } else {
      _bannerController.reverse();
    }

    // Otomatik scroll
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: (bounds) =>
                  AppColors.primaryGradient.createShader(bounds),
              child: const Icon(Icons.hearing, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 8),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          // Titreşim toggle
          IconButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).setVibrationEnabled(
                !settings.vibrationEnabled,
              );
            },
            icon: Icon(
              settings.vibrationEnabled
                  ? Icons.vibration
                  : Icons.phone_android,
              color: settings.vibrationEnabled
                  ? AppColors.accentBlue
                  : (isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary),
            ),
            tooltip: settings.vibrationEnabled
                ? 'Titreşim Açık'
                : 'Titreşim Kapalı',
          ),
          if (transcription.isListening)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.alertRed.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.alertRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.alertRed,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatDuration(transcription.elapsedSeconds),
                        style: const TextStyle(
                          color: AppColors.alertRed,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Alert Banner
          AnimatedBuilder(
            animation: _bannerAnimation,
            builder: (context, child) {
              if (_bannerAnimation.value == 0) return const SizedBox.shrink();
              return ClipRect(
                child: Align(
                  heightFactor: _bannerAnimation.value,
                  child: _buildAlertBanner(transcription.currentAlert),
                ),
              );
            },
          ),

          // Canlı transkript alanı
          Expanded(
            child: transcription.segments.isEmpty && !transcription.isListening
                ? _buildEmptyState(isDark)
                : _buildTranscriptView(transcription, settings, isDark),
          ),

          // İşleniyor göstergesi
          if (transcription.isProcessing)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.accentBlue.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'İşleniyor...',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextInterim
                          : AppColors.lightTextInterim,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),

      // Başlat/Durdur FAB
      floatingActionButton: Semantics(
        button: true,
        label: transcription.isListening
            ? 'Dinlemeyi durdur'
            : 'Dinlemeyi başlat',
        child: _buildRecordButton(transcription.isListening),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildAlertBanner(AlertResult alert) {
    final isAddress = alert.type == VibrationAlertType.address;
    return GestureDetector(
      onTap: () => ref.read(transcriptionProvider.notifier).dismissAlert(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: isAddress
              ? AppColors.alertRed.withValues(alpha: 0.15)
              : AppColors.alertOrange.withValues(alpha: 0.15),
          border: Border(
            bottom: BorderSide(
              color: isAddress
                  ? AppColors.alertRed.withValues(alpha: 0.3)
                  : AppColors.alertOrange.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isAddress ? Icons.person_pin : Icons.warning_amber,
              color: isAddress ? AppColors.alertRed : AppColors.alertOrange,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAddress ? 'Size Seslenildi!' : 'Anahtar Kelime Tespit Edildi',
                    style: TextStyle(
                      color:
                          isAddress ? AppColors.alertRed : AppColors.alertOrange,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '"${alert.matchedWord}" algılandı',
                    style: TextStyle(
                      color: isAddress
                          ? AppColors.alertRed.withValues(alpha: 0.8)
                          : AppColors.alertOrange.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.close,
              color: (isAddress ? AppColors.alertRed : AppColors.alertOrange)
                  .withValues(alpha: 0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none,
              size: 80,
              color: isDark
                  ? AppColors.darkTextInterim
                  : AppColors.lightTextInterim,
            ),
            const SizedBox(height: 24),
            Text(
              'Dinlemeye Hazır',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Aşağıdaki butona basarak\nçevrenizdeki konuşmaları metne dönüştürmeye başlayın',
              style: TextStyle(
                fontSize: 15,
                color: isDark
                    ? AppColors.darkTextInterim
                    : AppColors.lightTextInterim,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptView(
    TranscriptionState transcription,
    SettingsState settings,
    bool isDark,
  ) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: transcription.segments.length +
          (transcription.interimText.isNotEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < transcription.segments.length) {
          final segment = transcription.segments[index];
          // Yüksek kontrast modu aktifse saf beyaz/siyah metin
          final finalColor = settings.highContrast
              ? (isDark ? Colors.white : Colors.black)
              : (isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                segment.text,
                style: TextStyle(
                  fontSize: settings.fontSize,
                  color: segment.isFinal
                      ? finalColor
                      : (isDark
                          ? AppColors.darkTextInterim
                          : AppColors.lightTextInterim),
                  fontWeight:
                      segment.isFinal ? FontWeight.w400 : FontWeight.w300,
                  fontStyle:
                      segment.isFinal ? FontStyle.normal : FontStyle.italic,
                  height: 1.6,
                ),
              ),
            ),
          );
        } else {
          // Interim text
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              transcription.interimText,
              style: TextStyle(
                fontSize: settings.fontSize - 2,
                color: isDark
                    ? AppColors.darkTextInterim
                    : AppColors.lightTextInterim,
                fontStyle: FontStyle.italic,
                height: 1.6,
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildRecordButton(bool isListening) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: isListening ? _pulseAnimation.value : 1.0,
          child: GestureDetector(
            onTap: _toggleListening,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: isListening
                    ? AppColors.recordingGradient
                    : AppColors.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isListening ? AppColors.alertRed : AppColors.accentBlue)
                        .withValues(alpha: 0.4),
                    blurRadius: isListening ? 20 : 12,
                    spreadRadius: isListening ? 4 : 2,
                  ),
                ],
              ),
              child: Icon(
                isListening ? Icons.stop_rounded : Icons.mic,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
