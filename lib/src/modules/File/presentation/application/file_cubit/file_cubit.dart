import 'dart:io';
import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../domain/file_repository.dart';

part 'file_state.dart';
part 'file_cubit.freezed.dart';

class FileCubit extends Cubit<FileState> {
  final FileRepository _fileRepository;

  FileCubit(this._fileRepository) : super(const FileState.initial());

  Future<void> getAllFiles() async {
    emit(const FileState.loading());
    try {
      final files = await _fileRepository.getAllFiles();
      emit(FileState.loaded(files: files));
    } catch (e) {
      emit(FileState.error(message: e.toString()));
    }
  }

  Future<FileModel> saveFile(File file) async {
    emit(const FileState.loading());
    try {
      final fileModel = await _fileRepository.saveFile(file);
      await getAllFiles();
      return fileModel;
    } catch (e) {
      emit(FileState.error(message: e.toString()));
      rethrow;
    }
  }

  Future<void> updateFileName(FileModel fileModel) async {
    emit(const FileState.loading());
    try {
      await _fileRepository.updateFileName(fileModel);
      await getAllFiles();
    } catch (e) {
      emit(FileState.error(message: e.toString()));
    }
  }

  Future<void> deleteFile(String id) async {
    emit(const FileState.loading());
    try {
      await _fileRepository.deleteFile(id);
      await getAllFiles();
    } catch (e) {
      emit(FileState.error(message: e.toString()));
    }
  }

  Future<void> clearAllFiles() async {
    emit(const FileState.loading());
    try {
      await _fileRepository.clearAllFiles();
      getAllFiles();
    } catch (e) {
      emit(FileState.error(message: e.toString()));
    }
  }

  Future<FileModel?> getFileById(String id) async {
    try {
      return await _fileRepository.getFileById(id);
    } catch (e) {
      emit(FileState.error(message: e.toString()));
      return null;
    }
  }

  Future<FileModel> saveFileModel(FileModel fileModel) async {
    emit(const FileState.loading());
    try {
      await _fileRepository.saveFileModel(fileModel);
      await getAllFiles();
      return fileModel;
    } catch (e) {
      emit(FileState.error(message: e.toString()));
      rethrow;
    }
  }
}
