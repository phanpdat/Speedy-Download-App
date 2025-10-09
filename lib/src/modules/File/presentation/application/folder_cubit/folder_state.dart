part of 'folder_cubit.dart';

@freezed
class FolderState with _$FolderState {
  const factory FolderState.initial() = _Initial;
  const factory FolderState.loading() = _Loading;
  const factory FolderState.loaded({required List<FolderModel> folders}) =
      _Loaded;
  const factory FolderState.error({required String message}) = _Error;
}
