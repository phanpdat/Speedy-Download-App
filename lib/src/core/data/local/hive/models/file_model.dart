import 'package:hive/hive.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'file_model.freezed.dart';
part 'file_model.g.dart';

@HiveType(typeId: 0)
enum DownloadStatus {
  @HiveField(0)
  pending,
  @HiveField(1)
  downloading,
  @HiveField(2)
  paused,
  @HiveField(3)
  completed,
  @HiveField(4)
  failed,
  @HiveField(5)
  cancelled,
}

@HiveType(typeId: 1)
enum FileType {
  @HiveField(0)
  video,
  @HiveField(1)
  audio,
  @HiveField(2)
  image,
  @HiveField(3)
  document,
  @HiveField(4)
  archive,
  @HiveField(5)
  other,
}

@freezed
@HiveType(typeId: 2)
class FileModel with _$FileModel {
  const FileModel._();

  const factory FileModel({
    @HiveField(0) required String id,
    @HiveField(1) required String name,
    @HiveField(2) required String extension,
    @HiveField(3) required String base64Data,
    @HiveField(4) required int size,
    @HiveField(5) required DateTime createdAt,
    @HiveField(6) String? originalPath,
    // Download-specific fields
    @HiveField(7) String? downloadId,
    @HiveField(8) @Default(DownloadStatus.pending) DownloadStatus status,
    @HiveField(9) @Default(0.0) double progress,
    @HiveField(10) String? downloadSpeed,
    @HiveField(11) String? eta,
    @HiveField(12) String? errorMessage,
    @HiveField(13) DateTime? completedAt,
    @HiveField(14) @Default(FileType.other) FileType fileType,
    @HiveField(15) Duration? duration,
    @HiveField(16) String? resolution,
    @HiveField(17) Map<String, dynamic>? metadata,
    @HiveField(18) @Default(false) bool isInTrash,
    @HiveField(19) DateTime? deletedAt,
  }) = _FileModel;

  factory FileModel.fromJson(Map<String, dynamic> json) =>
      _$FileModelFromJson(json);
}
