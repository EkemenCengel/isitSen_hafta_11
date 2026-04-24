import 'package:hive/hive.dart';

@HiveType(typeId: 0)
class TranscriptRecord extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String text;

  @HiveField(2)
  final DateTime createdAt;

  @HiveField(3)
  final int durationSeconds;

  @HiveField(4)
  final String sessionTitle;

  TranscriptRecord({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.durationSeconds,
    this.sessionTitle = '',
  });

  bool isExpired(Duration ttl) {
    if (ttl == Duration.zero) return false;
    return DateTime.now().difference(createdAt) > ttl;
  }

  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedDate {
    final day = createdAt.day.toString().padLeft(2, '0');
    final month = createdAt.month.toString().padLeft(2, '0');
    final year = createdAt.year;
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}
