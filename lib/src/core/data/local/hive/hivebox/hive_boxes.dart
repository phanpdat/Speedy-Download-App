import 'package:hive_flutter/hive_flutter.dart';
import '../../../../../common/constants/app_constants.dart';
import '../models/file_model.dart';
import '../models/folder_model.dart';

class HiveBoxes {
  static const String filesBoxName = AppConstants.kFilesBoxName;
  static const String foldersBoxName = AppConstants.kFoldersBoxName;

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register adapters for enums first
    Hive.registerAdapter(DownloadStatusAdapter());
    Hive.registerAdapter(FileTypeAdapter());

    // Then register model adapters
    Hive.registerAdapter(FileModelAdapter());
    Hive.registerAdapter(FolderModelAdapter());

    await Hive.openBox<FileModel>(filesBoxName);
    await Hive.openBox<FolderModel>(foldersBoxName);
  }

  static Box<FileModel> getFilesBox() {
    return Hive.box<FileModel>(filesBoxName);
  }

  static Box<FolderModel> getFoldersBox() {
    return Hive.box<FolderModel>(foldersBoxName);
  }
}
