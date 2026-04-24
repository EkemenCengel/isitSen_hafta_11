import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/recording_history_provider.dart';
import '../../providers/settings_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(recordingHistoryProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = settings.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Kayıt Geçmişi'),
        actions: [
          if (historyState.sessions.isNotEmpty)
            IconButton(
              onPressed: () => _showClearDialog(context, ref),
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Geçmişi Temizle',
            ),
        ],
      ),
      body: historyState.sessions.isEmpty
          ? _buildEmptyState(isDark)
          : _buildSessionList(historyState, isDark, ref, context),
    );
  }

  Widget _buildSessionList(RecordingHistoryState historyState, bool isDark, WidgetRef ref, BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: historyState.sessions.length,
      itemBuilder: (ctx, index) {
        final session = historyState.sessions[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _showDetail(context, session.text, session.formattedDate, isDark),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accentBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.subtitles, color: AppColors.accentBlue, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(session.sessionTitle.isNotEmpty ? session.sessionTitle : 'Kayıt',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
                          const SizedBox(height: 4),
                          Text(session.formattedDate,
                            style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentPurple.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(session.formattedDuration,
                          style: const TextStyle(color: AppColors.accentPurple, fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => ref.read(recordingHistoryProvider.notifier).deleteSession(session.id),
                        icon: Icon(Icons.delete_outline, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, size: 20),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Text(session.text.length > 120 ? '${session.text.substring(0, 120)}...' : session.text,
                      style: TextStyle(fontSize: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, height: 1.5),
                      maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.history, size: 80, color: isDark ? AppColors.darkTextInterim : AppColors.lightTextInterim),
          const SizedBox(height: 24),
          Text('Henüz Kayıt Yok',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
          const SizedBox(height: 12),
          Text('Kayıt süresi ayarladıktan sonra\nkonuşma metinleri burada görünecek',
            style: TextStyle(fontSize: 15, color: isDark ? AppColors.darkTextInterim : AppColors.lightTextInterim, height: 1.5),
            textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  void _showClearDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Geçmişi Temizle'),
        content: const Text('Tüm kayıtlar kalıcı olarak silinecektir.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(
            onPressed: () { ref.read(recordingHistoryProvider.notifier).clearAll(); Navigator.pop(ctx); },
            child: const Text('Temizle', style: TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context, String text, String date, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7, minChildSize: 0.4, maxChildSize: 0.95, expand: false,
        builder: (ctx, sc) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text('Kayıt Detayı', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
            const SizedBox(height: 4),
            Text(date, style: TextStyle(fontSize: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            Expanded(child: SingleChildScrollView(controller: sc, child: Text(text, style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary, height: 1.8)))),
          ]),
        ),
      ),
    );
  }
}
