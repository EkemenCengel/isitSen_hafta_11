import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/transcript_record.dart';
import '../data/repositories/transcript_repository.dart';
import 'settings_provider.dart';

class RecordingHistoryState {
  final List<TranscriptRecord> sessions;
  final bool isLoading;

  const RecordingHistoryState({this.sessions = const [], this.isLoading = false});

  RecordingHistoryState copyWith({List<TranscriptRecord>? sessions, bool? isLoading}) {
    return RecordingHistoryState(
      sessions: sessions ?? this.sessions,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class RecordingHistoryNotifier extends Notifier<RecordingHistoryState> {
  late final TranscriptRepository _repository;

  @override
  RecordingHistoryState build() {
    _repository = ref.read(transcriptRepositoryProvider);
    _init();
    return const RecordingHistoryState(isLoading: true);
  }

  Future<void> _init() async {
    await _repository.init();
    await _cleanExpired();
    _loadSessions();
  }

  void _loadSessions() {
    state = state.copyWith(sessions: _repository.getSessions(), isLoading: false);
  }

  Future<void> saveSession(TranscriptRecord record) async {
    final settings = ref.read(settingsProvider);
    if (settings.recordDurationMinutes == 0) return;
    await _repository.saveSession(record);
    _loadSessions();
  }

  Future<void> deleteSession(String id) async {
    await _repository.deleteSession(id);
    _loadSessions();
  }

  Future<void> clearAll() async {
    await _repository.clearAll();
    _loadSessions();
  }

  Future<void> _cleanExpired() async {
    final settings = ref.read(settingsProvider);
    if (settings.recordDurationMinutes == 0) return;
    final cleaned = await _repository.cleanExpired(settings.recordDuration);
    if (cleaned > 0 && kDebugMode) debugPrint('Cleaned $cleaned expired records');
  }

  Future<void> cleanExpiredManual() async {
    await _cleanExpired();
    _loadSessions();
  }

  void refresh() => _loadSessions();
}

final transcriptRepositoryProvider = Provider<TranscriptRepository>((ref) => TranscriptRepository());

final recordingHistoryProvider = NotifierProvider<RecordingHistoryNotifier, RecordingHistoryState>(
  RecordingHistoryNotifier.new,
);
