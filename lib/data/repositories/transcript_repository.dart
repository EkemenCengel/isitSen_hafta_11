import 'package:hive_flutter/hive_flutter.dart';
import '../models/transcript_record.dart';
import '../../core/constants/app_constants.dart';

class TranscriptRepository {
  late Box<TranscriptRecord> _box;

  /// Hive box'ı açar
  Future<void> init() async {
    _box = await Hive.openBox<TranscriptRecord>(AppConstants.hiveTranscriptsBox);
  }

  /// Yeni oturum kaydet
  Future<void> saveSession(TranscriptRecord record) async {
    await _box.put(record.id, record);
  }

  /// Tüm oturumları getir (en yeniden en eskiye)
  List<TranscriptRecord> getSessions() {
    final sessions = _box.values.toList();
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions;
  }

  /// Belirli bir oturum getir
  TranscriptRecord? getSession(String id) {
    return _box.get(id);
  }

  /// Belirli bir oturumu sil
  Future<void> deleteSession(String id) async {
    await _box.delete(id);
  }

  /// Süresi dolan kayıtları temizle
  Future<int> cleanExpired(Duration ttl) async {
    if (ttl == Duration.zero) return 0;

    final expiredKeys = <String>[];
    for (final entry in _box.toMap().entries) {
      if (entry.value.isExpired(ttl)) {
        expiredKeys.add(entry.key);
      }
    }

    if (expiredKeys.isNotEmpty) {
      await _box.deleteAll(expiredKeys);
    }

    return expiredKeys.length;
  }

  /// Tüm kayıtları sil
  Future<void> clearAll() async {
    await _box.clear();
  }

  /// Toplam kayıt sayısı
  int get count => _box.length;

  /// Box'ı kapat
  Future<void> close() async {
    await _box.close();
  }
}
