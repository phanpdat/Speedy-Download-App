import 'package:uuid/uuid.dart';
import '../../../core/data/local/hive/hivebox/hive_boxes.dart';
import '../../../core/data/local/hive/models/folder_model.dart';

abstract class FolderRepository {
  Future<List<FolderModel>> getAllFolders();
  Future<List<FolderModel>> getFoldersByParentId(String? parentId);
  Future<FolderModel> createFolder(String name, String? parentFolderId);
  Future<FolderModel> createFolderModel(FolderModel folder);
  Future<FolderModel?> getFolderById(String id);
  Future<void> updateFolder(FolderModel folder);
  Future<void> deleteFolder(String id);
  Future<void> addFileToFolder(String folderId, String fileId);
  Future<void> removeFileFromFolder(String folderId, String fileId);
}

class FolderRepositoryImpl implements FolderRepository {
  final _uuid = const Uuid();

  @override
  Future<List<FolderModel>> getAllFolders() async {
    final box = HiveBoxes.getFoldersBox();
    return box.values.toList();
  }

  @override
  Future<List<FolderModel>> getFoldersByParentId(String? parentId) async {
    final box = HiveBoxes.getFoldersBox();
    return box.values
        .where((folder) => folder.parentFolderId == parentId)
        .toList();
  }

  @override
  Future<FolderModel> createFolder(String name, String? parentFolderId) async {
    final box = HiveBoxes.getFoldersBox();
    final uniqueName = await _generateUniqueFolderName(name, parentFolderId);

    final folder = FolderModel(
      id: _uuid.v4(),
      name: uniqueName,
      createdAt: DateTime.now(),
      fileIds: [],
      parentFolderId: parentFolderId,
    );

    await box.put(folder.id, folder);
    return folder;
  }

  Future<String> _generateUniqueFolderName(
      String originalName, String? parentFolderId) async {
    final folders = await getFoldersByParentId(parentFolderId);
    final folderNames = folders.map((folder) => folder.name).toList();
    if (!folderNames.contains(originalName)) {
      return originalName;
    }
    int counter = 1;
    String newName;

    do {
      newName = '$originalName ($counter)';
      counter++;
    } while (folderNames.contains(newName));

    return newName;
  }

  @override
  Future<FolderModel> createFolderModel(FolderModel folder) async {
    final box = HiveBoxes.getFoldersBox();

    final uniqueName =
        await _generateUniqueFolderName(folder.name, folder.parentFolderId);

    final updatedFolder =
        uniqueName != folder.name ? folder.copyWith(name: uniqueName) : folder;

    await box.put(updatedFolder.id, updatedFolder);

    return updatedFolder;
  }

  @override
  Future<FolderModel?> getFolderById(String id) async {
    final box = HiveBoxes.getFoldersBox();
    return box.get(id);
  }

  @override
  Future<void> updateFolder(FolderModel folder) async {
    final box = HiveBoxes.getFoldersBox();
    final oldFolder = await getFolderById(folder.id);

    if (oldFolder != null && oldFolder.name != folder.name) {
      final uniqueName =
          await _generateUniqueFolderName(folder.name, folder.parentFolderId);
      final updatedFolder = folder.copyWith(name: uniqueName);
      await box.put(updatedFolder.id, updatedFolder);
    } else {
      await box.put(folder.id, folder);
    }
  }

  @override
  Future<void> deleteFolder(String id) async {
    final folderBox = HiveBoxes.getFoldersBox();
    final fileBox = HiveBoxes.getFilesBox();
    final folder = folderBox.get(id);
    if (folder == null) return;

    for (final fileId in folder.fileIds) {
      await fileBox.delete(fileId);
    }
    final childFolders = await getFoldersByParentId(id);
    for (final childFolder in childFolders) {
      await deleteFolder(childFolder.id);
    }
    await folderBox.delete(id);
  }

  @override
  Future<void> addFileToFolder(String folderId, String fileId) async {
    final box = HiveBoxes.getFoldersBox();
    final folder = box.get(folderId);

    if (folder != null) {
      final updatedFileIds = List<String>.from(folder.fileIds)..add(fileId);
      final updatedFolder = folder.copyWith(fileIds: updatedFileIds);
      await box.put(folderId, updatedFolder);
    }
  }

  @override
  Future<void> removeFileFromFolder(String folderId, String fileId) async {
    final box = HiveBoxes.getFoldersBox();
    final folder = box.get(folderId);

    if (folder != null) {
      final updatedFileIds = List<String>.from(folder.fileIds)..remove(fileId);
      final updatedFolder = folder.copyWith(fileIds: updatedFileIds);
      await box.put(folderId, updatedFolder);
    }
  }
}
