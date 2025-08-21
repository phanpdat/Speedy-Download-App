import 'package:hive/hive.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'file_model.freezed.dart';
part 'file_model.g.dart';

@freezed
@HiveType(typeId: 1)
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

  }) = _FileModel;

  factory FileModel.fromJson(Map<String, dynamic> json) =>
      _$FileModelFromJson(json);
}
