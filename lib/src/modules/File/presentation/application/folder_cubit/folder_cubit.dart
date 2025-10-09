import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../../../domain/folder_repository.dart';

part 'folder_state.dart';
part 'folder_cubit.freezed.dart';

class FolderCubit extends Cubit<FolderState> {
  final FolderRepository _folderRepository;

  FolderCubit(this._folderRepository) : super(const FolderState.initial());

  Future<void> getAllFolders() async {
    emit(const FolderState.loading());
    try {
      final folders = await _folderRepository.getAllFolders();
      emit(FolderState.loaded(folders: folders));
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> getFoldersByParentId(String? parentId) async {
    emit(const FolderState.loading());
    try {
      final folders = await _folderRepository.getFoldersByParentId(parentId);
      emit(FolderState.loaded(folders: folders));
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> createFolder(String name, String? parentFolderId) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.createFolder(name, parentFolderId);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> createFolderModel(FolderModel folder) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.createFolderModel(folder);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> updateFolder(FolderModel folder) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.updateFolder(folder);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> moveFolder(String folderId, String? destinationFolderId) async {
    emit(const FolderState.loading());
    try {
      final folders = await _folderRepository.getAllFolders();
      final folder = folders.firstWhere((f) => f.id == folderId);

      final updatedFolder =
          folder.copyWith(parentFolderId: destinationFolderId);

      await _folderRepository.updateFolder(updatedFolder);

      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> deleteFolder(String id) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.deleteFolder(id);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> addFileToFolder(String folderId, String fileId) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.addFileToFolder(folderId, fileId);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<void> removeFileFromFolder(String folderId, String fileId) async {
    emit(const FolderState.loading());
    try {
      await _folderRepository.removeFileFromFolder(folderId, fileId);
      await getAllFolders();
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
    }
  }

  Future<List<String>> getFilesInFolder(String folderId) async {
    try {
      final folder = await _folderRepository.getFolderById(folderId);
      if (folder != null) {
        return folder.fileIds;
      }
      return [];
    } catch (e) {
      emit(FolderState.error(message: e.toString()));
      return [];
    }
  }
}
