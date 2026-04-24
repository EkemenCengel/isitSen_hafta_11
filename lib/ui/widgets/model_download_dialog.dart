import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/model_state_provider.dart';

/// Offline Whisper modelinin indirilmesi için kullanılan diyalog.
/// Byte-bazlı gerçek progress gösterir ve hata halinde tekrar dene imkânı verir.
class ModelDownloadDialog extends ConsumerStatefulWidget {
  const ModelDownloadDialog({super.key});

  @override
  ConsumerState<ModelDownloadDialog> createState() =>
      _ModelDownloadDialogState();
}

class _ModelDownloadDialogState extends ConsumerState<ModelDownloadDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    await ref.read(modelStateProvider.notifier).downloadAndInitModel();
  }

  String _fmtMB(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(modelStateProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    String progressLabel;
    if (s.totalBytes != null && s.totalBytes! > 0) {
      progressLabel =
          '${_fmtMB(s.downloadedBytes)} / ${_fmtMB(s.totalBytes!)} MB  (%${(s.progress * 100).toStringAsFixed(0)})';
    } else if (s.downloadedBytes > 0) {
      progressLabel = '${_fmtMB(s.downloadedBytes)} MB indirildi...';
    } else {
      progressLabel = 'Hazırlanıyor...';
    }

    return AlertDialog(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.cloud_download_outlined, color: AppColors.accentBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Offline Model (${s.modelName})',
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Konuşma tanıma modeli cihazınıza indiriliyor. '
            'İndirme tamamlandıktan sonra uygulama tamamen offline çalışır.',
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          if (s.status == ModelDownloadStatus.downloading ||
              s.status == ModelDownloadStatus.checking) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: s.progress > 0 ? s.progress : null,
                minHeight: 10,
                backgroundColor:
                    isDark ? AppColors.darkBorder : AppColors.lightBorder,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.accentBlue),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              progressLabel,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ] else if (s.status == ModelDownloadStatus.ready) ...[
            const Icon(Icons.check_circle,
                color: AppColors.accentGreen, size: 48),
            const SizedBox(height: 8),
            Text(
              'Model hazır • ${s.sizeMB.toStringAsFixed(1)} MB',
              style: const TextStyle(
                color: AppColors.accentGreen,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (s.status == ModelDownloadStatus.error) ...[
            const Icon(Icons.error_outline,
                color: AppColors.alertRed, size: 48),
            const SizedBox(height: 8),
            Text(
              s.errorMessage ?? 'Bir hata oluştu',
              style: const TextStyle(color: AppColors.alertRed, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        if (s.status == ModelDownloadStatus.ready)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Başla',
                style: TextStyle(color: AppColors.accentBlue, fontSize: 16)),
          ),
        if (s.status == ModelDownloadStatus.error) ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'İptal',
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: _start,
            child: const Text('Tekrar Dene',
                style: TextStyle(color: AppColors.accentBlue, fontSize: 16)),
          ),
        ],
        if (s.status == ModelDownloadStatus.downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Arka Planda Devam Et',
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
