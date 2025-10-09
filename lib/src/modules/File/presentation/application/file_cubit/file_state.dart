part of 'file_cubit.dart';

@freezed
class FileState with _$FileState {
  const factory FileState.initial() = _Initial;
  const factory FileState.loading() = _Loading;
  const factory FileState.loaded({required List<FileModel> files}) = _Loaded;
  const factory FileState.error({required String message}) = _Error;
}
