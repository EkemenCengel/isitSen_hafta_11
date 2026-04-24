import 'package:hive/hive.dart';
import 'transcript_record.dart';

// Hive TypeAdapter — elle yazıldı (hive_generator uyumsuzluğu nedeniyle)
class TranscriptRecordAdapter extends TypeAdapter<TranscriptRecord> {
  @override
  final int typeId = 0;

  @override
  TranscriptRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      final key = reader.readByte();
      final value = reader.read();
      fields[key] = value;
    }
    return TranscriptRecord(
      id: fields[0] as String,
      text: fields[1] as String,
      createdAt: fields[2] as DateTime,
      durationSeconds: fields[3] as int,
      sessionTitle: fields[4] as String? ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, TranscriptRecord obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.createdAt)
      ..writeByte(3)
      ..write(obj.durationSeconds)
      ..writeByte(4)
      ..write(obj.sessionTitle);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TranscriptRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
