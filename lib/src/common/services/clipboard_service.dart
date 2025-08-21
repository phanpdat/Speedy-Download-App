import '../../core/data/local/hive/models/file_model.dart';
import '../../core/data/local/hive/models/folder_model.dart';

class ClipboardService {
  static FileModel? _copiedFile;
  static FolderModel? _copiedFolder;
  static List<FileModel> _copiedFiles = [];
  static List<FolderModel> _copiedFolders = [];
  static ClipboardItemType _itemType = ClipboardItemType.none;

  static void copyFile(FileModel file) {
    _copiedFile = file;
    _copiedFolder = null;
    _copiedFiles = [file];
    _copiedFolders = [];
    _itemType = ClipboardItemType.file;
  }

  static void copyFiles(List<FileModel> files) {
    _copiedFile = null;
    _copiedFolder = null;
    _copiedFiles = List.from(files);
    _copiedFolders = [];
    _itemType = ClipboardItemType.multipleFiles;
  }

  static void copyFolder(FolderModel folder) {
    _copiedFolder = folder;
    _copiedFile = null;
    _copiedFiles = [];
    _copiedFolders = [folder];
    _itemType = ClipboardItemType.folder;
  }

  static void copyFolders(List<FolderModel> folders) {
    _copiedFolder = null;
    _copiedFile = null;
    _copiedFiles = [];
    _copiedFolders = List.from(folders);
    _itemType = ClipboardItemType.multipleFolders;
  }

  static void copyFilesAndFolders(
      List<FileModel> files, List<FolderModel> folders) {
    _copiedFile = null;
    _copiedFolder = null;
    _copiedFiles = List.from(files);
    _copiedFolders = List.from(folders);
    _itemType = ClipboardItemType.multipleFilesAndFolders;
  }

  static FileModel? getFile() {
    return _itemType == ClipboardItemType.file ? _copiedFile : null;
  }

  static List<FileModel> getFiles() {
    return (_itemType == ClipboardItemType.multipleFiles ||
            _itemType == ClipboardItemType.multipleFilesAndFolders)
        ? _copiedFiles
        : [];
  }

  static bool hasFile() {
    return _itemType == ClipboardItemType.file && _copiedFile != null;
  }

  static bool hasFiles() {
    return (_itemType == ClipboardItemType.multipleFiles ||
            _itemType == ClipboardItemType.multipleFilesAndFolders) &&
        _copiedFiles.isNotEmpty;
  }

  static FolderModel? getFolder() {
    return _itemType == ClipboardItemType.folder ? _copiedFolder : null;
  }

  static List<FolderModel> getFolders() {
    return (_itemType == ClipboardItemType.multipleFolders ||
            _itemType == ClipboardItemType.multipleFilesAndFolders)
        ? _copiedFolders
        : [];
  }

  static bool hasFolder() {
    return _itemType == ClipboardItemType.folder && _copiedFolder != null;
  }

  static bool hasFolders() {
    return (_itemType == ClipboardItemType.multipleFolders ||
            _itemType == ClipboardItemType.multipleFilesAndFolders) &&
        _copiedFolders.isNotEmpty;
  }

  static bool hasAnyContent() {
    return hasFile() || hasFolder() || hasFiles() || hasFolders();
  }

  static ClipboardItemType getItemType() {
    return _itemType;
  }

  static void clear() {
    _copiedFile = null;
    _copiedFolder = null;
    _copiedFiles = [];
    _copiedFolders = [];
    _itemType = ClipboardItemType.none;
  }
}

enum ClipboardItemType {
  none,
  file,
  multipleFiles,
  folder,
  multipleFolders,
  multipleFilesAndFolders,
}
