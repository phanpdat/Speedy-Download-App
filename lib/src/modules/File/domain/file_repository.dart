import 'dart:convert';
import 'dart:io';
import 'package:uuid/uuid.dart';

import '../../../core/data/local/hive/models/file_model.dart';
import '../../../core/data/local/hive/hivebox/hive_boxes.dart';

abstract class FileRepository {
  Future<List<FileModel>> getAllFiles();
  Future<FileModel> saveFile(File file);
  Future<FileModel> saveFileModel(FileModel fileModel);
  Future<FileModel> updateFileName(FileModel fileModel);
  Future<FileModel?> getFileById(String id);
  Future<void> deleteFile(String id);
  Future<void> clearAllFiles();
}

class FileRepositoryImpl implements FileRepository {
  final _uuid = const Uuid();

  @override
  Future<List<FileModel>> getAllFiles() async {
    final box = HiveBoxes.getFilesBox();
    return box.values.toList();
  }

  @override
  Future<FileModel> saveFile(File file) async {
    final box = HiveBoxes.getFilesBox();
    final bytes = await file.readAsBytes();
    final base64Data = base64Encode(bytes);
    final fileName = file.path.split('/').last;
    final fileExt = fileName.split('.').last.toLowerCase();
    final uniqueFileName = await _generateUniqueFileName(fileName);
    final fileModel = FileModel(
      id: _uuid.v4(),
      name: uniqueFileName,
      extension: fileExt,
      base64Data: base64Data,
      size: bytes.length,
      createdAt: DateTime.now(),
      originalPath: file.path,
    );
    await box.put(fileModel.id, fileModel);

    return fileModel;
  }

  @override
  Future<FileModel> saveFileModel(FileModel fileModel) async {
    final box = HiveBoxes.getFilesBox();
    await box.put(fileModel.id, fileModel);
    return fileModel;
  }

  @override
  Future<FileModel> updateFileName(FileModel fileModel) async {
    final box = HiveBoxes.getFilesBox();
    final uniqueFileName = await _generateUniqueFileName(fileModel.name);
    final updatedFileModel = uniqueFileName != fileModel.name
        ? fileModel.copyWith(name: uniqueFileName)
        : fileModel;
    await box.put(updatedFileModel.id, updatedFileModel);

    return updatedFileModel;
  }

  @override
  Future<FileModel?> getFileById(String id) async {
    final box = HiveBoxes.getFilesBox();
    return box.get(id);
  }

  @override
  Future<void> deleteFile(String id) async {
    final box = HiveBoxes.getFilesBox();
    await box.delete(id);
  }

  @override
  Future<void> clearAllFiles() async {
    final box = HiveBoxes.getFilesBox();
    await box.clear();
  }

  Future<String> _generateUniqueFileName(String originalFileName) async {
    final lastDotIndex = originalFileName.lastIndexOf('.');
    final nameWithoutExt = lastDotIndex != -1
        ? originalFileName.substring(0, lastDotIndex)
        : originalFileName;
    final extension =
        lastDotIndex != -1 ? originalFileName.substring(lastDotIndex) : '';

    final allFiles = await getAllFiles();
    final allFileNames = allFiles.map((file) => file.name).toList();

    if (!allFileNames.contains(originalFileName)) {
      return originalFileName;
    }
    int counter = 1;
    String newFileName;

    do {
      newFileName = '$nameWithoutExt ($counter)$extension';
      counter++;
    } while (allFileNames.contains(newFileName));

    return newFileName;
  }

  Future<File> base64ToFile(FileModel fileModel, String outputPath,
      {String? fileName}) async {
    final bytes = base64Decode(fileModel.base64Data);
    final file = File('$outputPath/${fileName ?? fileModel.name}');
    return await file.writeAsBytes(bytes);
  }
}
