class AppConstants {
  static const int kDebounceTime = 300; //mili second
  static const int connectTimeout = 10; //second
  static const int kMaxLengthOfText = 600; //character

  // Storage Constants
  static const String kFilesBoxName = 'files_box';
  static const String kFoldersBoxName = 'folders_box';

  // App Routes
  static const String kHomeRoute = 'home';
  static const String kTransferRoute = 'transfer';
  static const String kSettingRoute = 'setting';
  static const String kFileRoute = 'file';
  static const String kDownloadRoute = 'download';

  // File Types
  static const String kImageType = 'image';
  static const String kDocumentType = 'document';
  static const String kVideoType = 'video';
  static const String kAudioType = 'audio';
  static const String kArchiveType = 'archive';
  static const String kOtherType = 'other';
}
