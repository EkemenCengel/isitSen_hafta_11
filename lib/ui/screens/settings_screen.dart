import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/model_state_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/recording_history_provider.dart';
import '../widgets/model_download_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _keywordController = TextEditingController();
  final _nameController = TextEditingController();
  final _customUrlController = TextEditingController();
  bool _nameInitialized = false;
  bool _urlInitialized = false;

  @override
  void dispose() {
    _keywordController.dispose();
    _nameController.dispose();
    _customUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = settings.isDarkMode;

    if (!_nameInitialized && settings.userName.isNotEmpty) {
      _nameController.text = settings.userName;
      _nameInitialized = true;
    }
    if (!_urlInitialized) {
      _customUrlController.text = settings.customModelUrl;
      _urlInitialized = true;
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Görünüm & Erişilebilirlik', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            _buildSwitchTile('Koyu Tema', Icons.dark_mode, settings.isDarkMode,
                isDark, (v) {
              ref.read(settingsProvider.notifier).setDarkMode(v);
            }),
            const Divider(height: 1),
            _buildSwitchTile(
                'Yüksek Kontrast (a11y)',
                Icons.contrast,
                settings.highContrast,
                isDark, (v) {
              ref.read(settingsProvider.notifier).setHighContrast(v);
            }),
            const Divider(height: 1),
            _buildSliderTile(
                'Font Boyutu', Icons.format_size, settings.fontSize, isDark),
          ]),

          const SizedBox(height: 24),
          _sectionTitle('Offline Konuşma Tanıma Modeli', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            _buildModelPicker(settings, isDark),
            const Divider(height: 1),
            _buildCustomUrlTile(settings, isDark),
            const Divider(height: 1),
            _buildModelStatusTile(isDark),
          ]),

          const SizedBox(height: 24),
          _sectionTitle('Titreşim Uyarıları', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            _buildSwitchTile('Titreşim', Icons.vibration, settings.vibrationEnabled, isDark, (v) {
              ref.read(settingsProvider.notifier).setVibrationEnabled(v);
            }),
            const Divider(height: 1),
            _buildNameTile(isDark),
            const Divider(height: 1),
            _buildKeywordsTile(settings, isDark),
          ]),

          const SizedBox(height: 24),
          _sectionTitle('Kayıt', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            _buildRadioTile('Kaydetme Yok', 0, settings.recordDurationMinutes, isDark),
            _buildRadioTile('15 Dakika', 15, settings.recordDurationMinutes, isDark),
            _buildRadioTile('30 Dakika', 30, settings.recordDurationMinutes, isDark),
          ]),

          const SizedBox(height: 24),
          _sectionTitle('Veri Yönetimi', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            ListTile(
              leading: const Icon(Icons.delete_forever, color: AppColors.alertRed),
              title: Text('Tüm Verileri Sil', style: TextStyle(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
              subtitle: Text('Kayıtlar ve ayarlar silinir', style: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontSize: 12)),
              onTap: () => _showDeleteDialog(context, ref),
            ),
          ]),

          const SizedBox(height: 24),
          _sectionTitle('Hakkında', isDark),
          const SizedBox(height: 8),
          _buildCard(isDark, [
            ListTile(
              leading: ShaderMask(
                shaderCallback: (b) => AppColors.primaryGradient.createShader(b),
                child: const Icon(Icons.hearing, color: Colors.white),
              ),
              title: Text(AppConstants.appName, style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
              subtitle: Text('v${AppConstants.appVersion}\n${AppConstants.appDescription}', style: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontSize: 12, height: 1.4)),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, letterSpacing: 0.5)),
    );
  }

  Widget _buildCard(bool isDark, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildSwitchTile(String title, IconData icon, bool value, bool isDark, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.accentBlue),
      title: Text(title, style: TextStyle(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildSliderTile(String title, IconData icon, double value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: AppColors.accentBlue),
            const SizedBox(width: 16),
            Text(title, style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
            const Spacer(),
            Text('${value.toInt()}sp', style: TextStyle(color: AppColors.accentBlue, fontWeight: FontWeight.w600)),
          ]),
          Slider(
            value: value,
            min: AppConstants.fontSizeMin,
            max: AppConstants.fontSizeMax,
            divisions: (AppConstants.fontSizeMax - AppConstants.fontSizeMin).toInt(),
            onChanged: (v) => ref.read(settingsProvider.notifier).setFontSize(v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('Örnek metin boyutu', style: TextStyle(fontSize: value, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildNameTile(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.person, color: AppColors.accentBlue),
            const SizedBox(width: 16),
            Text('Kullanıcı Adı', style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(hintText: 'Adınızı girin (sesleniş tespiti için)'),
            onChanged: (v) => ref.read(settingsProvider.notifier).setUserName(v),
          ),
        ],
      ),
    );
  }

  Widget _buildKeywordsTile(SettingsState settings, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.label_important, color: AppColors.accentBlue),
            const SizedBox(width: 16),
            Text('Anahtar Kelimeler', style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
          ]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: settings.alertKeywords.map((k) => Chip(
              label: Text(k),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => ref.read(settingsProvider.notifier).removeKeyword(k),
              backgroundColor: AppColors.accentBlue.withValues(alpha: 0.1),
              labelStyle: const TextStyle(color: AppColors.accentBlue),
              deleteIconColor: AppColors.accentBlue,
              side: BorderSide.none,
            )).toList(),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _keywordController,
                decoration: const InputDecoration(hintText: 'Yeni kelime ekle'),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) {
                    ref.read(settingsProvider.notifier).addKeyword(v.trim());
                    _keywordController.clear();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () {
                final v = _keywordController.text.trim();
                if (v.isNotEmpty) {
                  ref.read(settingsProvider.notifier).addKeyword(v);
                  _keywordController.clear();
                }
              },
              icon: const Icon(Icons.add_circle, color: AppColors.accentBlue, size: 32),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildRadioTile(String title, int value, int groupValue, bool isDark) {
    return RadioListTile<int>(
      title: Text(title, style: TextStyle(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
      value: value,
      groupValue: groupValue,
      activeColor: AppColors.accentBlue,
      onChanged: (v) {
        if (v != null) ref.read(settingsProvider.notifier).setRecordDuration(v);
      },
    );
  }

  Widget _buildModelPicker(SettingsState settings, bool isDark) {
    const models = <({String value, String label, String size})>[
      (value: 'tiny', label: 'Tiny', size: '~75 MB'),
      (value: 'base', label: 'Base', size: '~142 MB'),
      (value: 'small', label: 'Small (önerilen)', size: '~466 MB'),
      (value: 'medium', label: 'Medium', size: '~1.4 GB'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.hearing, color: AppColors.accentBlue),
            const SizedBox(width: 16),
            Text('Model Boyutu',
                style: TextStyle(
                    fontSize: 16,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary)),
          ]),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: models.map((m) {
              final isSelected = settings.whisperModelName == m.value;
              return ChoiceChip(
                label: Text('${m.label} · ${m.size}'),
                selected: isSelected,
                onSelected: (_) async {
                  await ref
                      .read(settingsProvider.notifier)
                      .setWhisperModel(m.value);
                  // Seçim değişince model durum yenilensin
                  await ref.read(modelStateProvider.notifier).checkModel();
                },
                selectedColor: AppColors.accentBlue.withValues(alpha: 0.18),
                backgroundColor:
                    isDark ? AppColors.darkBorder : AppColors.lightBorder,
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.accentBlue
                      : (isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary),
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.accentBlue
                      : Colors.transparent,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildCustomUrlTile(SettingsState settings, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.link, color: AppColors.accentBlue),
            const SizedBox(width: 16),
            Text('Özel Model URL (distil-whisper-tr)',
                style: TextStyle(
                    fontSize: 16,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary)),
          ]),
          const SizedBox(height: 6),
          Text(
            'Boş bırakılırsa varsayılan Whisper modeli kullanılır. '
            'Bir Hugging Face ".bin" ggml dosyası URL\'si girerseniz '
            '(örn. distil-whisper-tr), o model indirilir.',
            style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _customUrlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              hintText: 'https://huggingface.co/.../ggml-model.bin',
            ),
            onSubmitted: (v) async {
              await ref
                  .read(settingsProvider.notifier)
                  .setCustomModelUrl(v.trim());
              await ref.read(modelStateProvider.notifier).checkModel();
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Kaydet'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await ref
                    .read(settingsProvider.notifier)
                    .setCustomModelUrl(_customUrlController.text.trim());
                await ref.read(modelStateProvider.notifier).checkModel();
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                      content: Text('Özel model URL kaydedildi')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModelStatusTile(bool isDark) {
    final m = ref.watch(modelStateProvider);
    final isReady = m.status == ModelDownloadStatus.ready;
    final isDownloading = m.status == ModelDownloadStatus.downloading;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(isReady ? Icons.check_circle : Icons.cloud_off,
                color: isReady ? AppColors.accentGreen : AppColors.accentBlue),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                isReady
                    ? 'Model hazır · ${m.modelName} · ${m.sizeMB.toStringAsFixed(1)} MB'
                    : isDownloading
                        ? 'İndiriliyor... %${(m.progress * 100).toInt()}'
                        : 'Model indirilmedi (${m.modelName})',
                style: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            if (!isReady && !isDownloading)
              ElevatedButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => const ModelDownloadDialog(),
                  );
                },
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Şimdi İndir'),
              ),
            if (isReady)
              TextButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Modeli Sil'),
                      content: const Text(
                          'Model dosyası cihazdan silinecek. Sonraki kullanımda tekrar indirilmesi gerekir.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('İptal')),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Sil',
                                style:
                                    TextStyle(color: AppColors.alertRed))),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref.read(modelStateProvider.notifier).deleteModel();
                  }
                },
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.alertRed, size: 18),
                label: const Text('Modeli Sil',
                    style: TextStyle(color: AppColors.alertRed)),
              ),
          ]),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tüm Verileri Sil'),
        content: const Text('Bu işlem geri alınamaz. Tüm kayıtlar silinecektir.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              ref.read(recordingHistoryProvider.notifier).clearAll();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tüm veriler silindi'), backgroundColor: AppColors.accentGreen));
            },
            child: const Text('Sil', style: TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );
  }
}
