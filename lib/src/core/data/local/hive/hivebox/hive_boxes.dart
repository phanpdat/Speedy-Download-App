import 'package:hive_flutter/hive_flutter.dart';
import '../../../../../common/constants/app_constants.dart';
import '../../../../../modules/scheduled_downloads/domain/models/scheduled_download_models.dart';
import '../models/file_model.dart';
import '../models/folder_model.dart';

class HiveBoxes {
  static const String filesBoxName = AppConstants.kFilesBoxName;
  static const String foldersBoxName = AppConstants.kFoldersBoxName;
  static const String scheduledDownloadsBoxName = 'scheduled_downloads';

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register adapters for enums first
    Hive.registerAdapter(DownloadStatusAdapter());
    Hive.registerAdapter(FileTypeAdapter());
    Hive.registerAdapter(ScheduledStatusAdapter());

    // Then register model adapters
    Hive.registerAdapter(FileModelAdapter());
    Hive.registerAdapter(FolderModelAdapter());
    Hive.registerAdapter(ScheduledDownloadTaskAdapter());

    await Hive.openBox<FileModel>(filesBoxName);
    await Hive.openBox<FolderModel>(foldersBoxName);
    await Hive.openBox<ScheduledDownloadTask>(scheduledDownloadsBoxName);
  }

  static Box<FileModel> getFilesBox() {
    return Hive.box<FileModel>(filesBoxName);
  }

  static Box<FolderModel> getFoldersBox() {
    return Hive.box<FolderModel>(foldersBoxName);
  }

  static Box<ScheduledDownloadTask> getScheduledDownloadsBox() {
    return Hive.box<ScheduledDownloadTask>(scheduledDownloadsBoxName);
  }
}
