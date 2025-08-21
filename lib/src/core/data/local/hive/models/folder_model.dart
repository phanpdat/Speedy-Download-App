import 'package:hive/hive.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'folder_model.freezed.dart';
part 'folder_model.g.dart';

@freezed
@HiveType(typeId: 2)
class FolderModel with _$FolderModel {
  const FolderModel._();

  const factory FolderModel({
    @HiveField(0) required String id,
    @HiveField(1) required String name,
    @HiveField(2) required DateTime createdAt,
    @HiveField(3) required List<String> fileIds,
    @HiveField(4) String? parentFolderId,
  }) = _FolderModel;

  factory FolderModel.fromJson(Map<String, dynamic> json) =>
      _$FolderModelFromJson(json);
}
