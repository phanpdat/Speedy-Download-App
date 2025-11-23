import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/data/local/hive/hivebox/hive_boxes.dart';
import '../../../../core/data/local/hive/models/file_model.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/download_service.dart';
import '../../../File/presentation/components/utils/file_icon_helper.dart';

class DownloadRepository {
  static final DownloadRepository _instance = DownloadRepository._internal();
  factory DownloadRepository() => _instance;
  DownloadRepository._internal();

  final DownloadService _downloadService = DownloadService();

  // // Dispose resources
  // void dispose() {
  //   _downloadService.dispose();
  // }

  // Start a new download
  Future<DownloadTask> startDownload({
    required String url,
    required int threads,
    String? suggestedFilename,
  }) async {
    final task = DownloadTask.fromUrl(
      url: url,
      threads: threads,
    );

    try {
      // Start download via API
      final suggestedName =
          suggestedFilename ?? '${task.fileName}.${task.fileExtension}';
      task.suggestedFilename = suggestedName;

      final resultMap = await _downloadService.startDownload(
        userId: await _getSavedUserId(),
        url: url,
        filename: suggestedName,
        threads: threads,
      );

      final result = StartDownloadResponse.fromMap(resultMap);
      task.downloadId = result.downloadId;
      task.filePath = result.filePath ?? '';

      // Save initial entry to Hive
      await _saveToHive(task, status: DownloadStatus.pending);

      return task;
    } catch (e) {
      task.updateStatus(DownloadStatus.failed, errorMessage: e.toString());
      rethrow;
    }
  }

  // Watch download progress
  Stream<DownloadTask> watchDownloadProgress(DownloadTask task) {
    if (task.downloadId == null) {
      throw Exception('Download ID is null');
    }

    return _downloadService.watchProgress(task.downloadId!).map((data) {
      final progressData = ProgressResponse.fromJson(data);
      final percent = progressData.percent;
      final speed = progressData.speed;
      final eta = progressData.eta;

      // Calculate total speed from all threads
      String totalSpeed = '';
      if (progressData.threads.isNotEmpty) {
        double totalSpeedBps = 0.0;
        progressData.threads.forEach((key, value) {
          final speedBps = (value['speedBps'] as num?)?.toDouble() ?? 0.0;
          totalSpeedBps += speedBps;
        });

        if (totalSpeedBps > 0) {
          if (totalSpeedBps >= 1024 * 1024) {
            totalSpeed =
                '${(totalSpeedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
          } else if (totalSpeedBps >= 1024) {
            totalSpeed = '${(totalSpeedBps / 1024).toStringAsFixed(1)} KB/s';
          } else {
            totalSpeed = '${totalSpeedBps.toStringAsFixed(0)} B/s';
          }
        }
      }

      // Update task progress
      // Backend progress: 0-100% → scale to 0-40% on UI (chậm 2.5 lần)
      // This ensures backend progress NEVER exceeds 40% on progress bar
      final scaledBackendProgress =
          (percent.clamp(0.0, 100.0) * 0.4).clamp(0.0, 40.0);
      task.targetProgress = scaledBackendProgress;
      task.speed = totalSpeed.isNotEmpty ? totalSpeed : speed;
      task.eta = eta;
      task.updateStatus(DownloadStatus.downloading);

      // Update Hive with progress
      _updateHiveProgress(
          task, percent, totalSpeed.isNotEmpty ? totalSpeed : speed, eta);

      return task;
    });
  }

  // Pause download
  Future<bool> pauseDownload(DownloadTask task) async {
    if (task.downloadId == null) return false;

    try {
      final success = await _downloadService.pauseDownload(task.downloadId!);

      if (success) {
        task.updateStatus(DownloadStatus.paused);

        // Update Hive
        final current = HiveBoxes.getFilesBox().get(task.id);
        if (current != null) {
          await HiveBoxes.getFilesBox().put(
            task.id,
            current.copyWith(status: DownloadStatus.paused),
          );
        }
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  // Resume download
  Future<bool> resumeDownload(DownloadTask task) async {
    if (task.downloadId == null) return false;

    try {
      final success = await _downloadService.resumeDownload(task.downloadId!);

      if (success) {
        task.updateStatus(DownloadStatus.downloading);
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  // Cancel download
  Future<void> cancelDownload(DownloadTask task) async {
    if (task.downloadId != null) {
      await _downloadService.cancelDownload(task.downloadId!);
    }

    task.updateStatus(DownloadStatus.cancelled);

    // Update Hive
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.cancelled,
          errorMessage: 'Cancelled by user',
        ),
      );
    }
  }

  // Download and finalize file
  Future<void> downloadAndFinalize(DownloadTask task) async {
    try {
      final startTime = DateTime.now();
      print('🚀 Starting file download from backend...');

      // Get download info to get filename
      final infoMap = await _downloadService.getDownloadInfo(task.downloadId!);
      final info = DownloadInfoResponse.fromJson(infoMap);
      final filename = info.filename ?? task.suggestedFilename;
      final size = info.fileSize;

      if (filename == null) {
        throw Exception('No filename available from backend');
      }

      print('📁 File info: $filename, size: ${size ?? 'unknown'} bytes');

      // Prepare local path
      final dir = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${dir.path}/downloads');
      await downloadsDir.create(recursive: true);
      final localPath = '${downloadsDir.path}/$filename';

      // Download file from backend to local path
      // Progress bar will follow the speed of saving file to local
      int lastLoggedPercent = -1;

      // Create cancel token for local save (can be cancelled when paused)
      task.localSaveCancelToken ??= CancelToken();

      await _downloadService.downloadFileToLocalWithProgress(
        task.downloadId!,
        localPath,
        cancelToken: task.localSaveCancelToken,
        onProgress: (received, total) {
          if (total != -1) {
            final progress = (received / total * 100).clamp(0.0, 100.0);
            final currentPercent = progress.toInt();

            // Update task progress immediately (for UI)
            // Local save progress: 0-100% → scale to 40-100% of total
            // This ensures local save always runs from 40% to 100%, regardless of backend speed
            final scaledLocalProgress = 40.0 + (progress * 0.6); // 40-100%
            task.progress = scaledLocalProgress.clamp(40.0, 100.0);
            task.targetProgress = scaledLocalProgress.clamp(40.0, 100.0);

            // Only log every 5% to reduce overhead
            if (currentPercent >= lastLoggedPercent + 5) {
              lastLoggedPercent = currentPercent;
              print(
                  '📥 Downloading file: ${progress.toStringAsFixed(1)}% (${(received / 1024 / 1024).toStringAsFixed(2)} MB / ${(total / 1024 / 1024).toStringAsFixed(2)} MB)');
            }
          }
        },
      );

      final endTime = DateTime.now();
      final duration = endTime.difference(startTime);
      print('✅ File download completed in ${duration.inMilliseconds}ms');

      // Update task
      task.progress = 100.0;
      task.targetProgress = 100.0;
      task.updateStatus(DownloadStatus.completed);

      // Update Hive with local path and size
      final current = HiveBoxes.getFilesBox().get(task.id);
      if (current != null) {
        await HiveBoxes.getFilesBox().put(
          task.id,
          current.copyWith(
            originalPath: localPath,
            size: size ?? current.size,
            status: DownloadStatus.completed,
            progress: 100.0,
            completedAt: DateTime.now(),
          ),
        );
      }
    } catch (e) {
      task.updateStatus(DownloadStatus.failed, errorMessage: e.toString());
      _updateHiveError(task, 'Download failed: $e');
      rethrow;
    }
  }

  // Load download history
  Future<List<FileModel>> loadDownloadHistory() async {
    try {
      try {
        final backendHistory = await _downloadService.getDownloadHistory(
            userId: await _getSavedUserId());
        print('📋 Loaded ${backendHistory.length} items from backend history');

        if (backendHistory.isEmpty) {
          print(
              '⚠️ Backend returned empty array, falling back to local Hive data');
          throw Exception(
              'Backend returned empty array - using local fallback');
        }

        final List<FileModel> backendFiles = backendHistory.map((item) {
          // Parse createdAt from string
          DateTime? createdAt;
          try {
            createdAt = DateTime.parse(item.createdAt);
          } catch (e) {
            createdAt = DateTime.now();
          }

          // Calculate download speed from durationMs and fileSize
          String? downloadSpeed;
          if (item.durationMs != null &&
              item.fileSize != null &&
              item.durationMs! > 0) {
            final speedBps =
                (item.fileSize! * 1000) / item.durationMs!; // bytes per second
            if (speedBps >= 1024 * 1024) {
              downloadSpeed =
                  '${(speedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
            } else if (speedBps >= 1024) {
              downloadSpeed = '${(speedBps / 1024).toStringAsFixed(1)} KB/s';
            } else {
              downloadSpeed = '${speedBps.toStringAsFixed(0)} B/s';
            }
          }

          return FileModel(
            id: item.id.toString(),
            name: item.fileName,
            extension: _getFileExtensionFromFilename(item.fileName),
            base64Data: '', // Not needed for history
            size: item.fileSize ?? 0,
            createdAt: createdAt,
            originalPath: item.filePath,
            downloadId: item.uuid,
            status: DownloadStatus.completed,
            progress: 100.0,
            downloadSpeed: downloadSpeed,
            eta: null,
            errorMessage: null,
            completedAt: createdAt, // Use createdAt as completedAt for now
            fileType: FileIconHelper.getFileTypeFromExtension(
                _getFileExtensionFromFilename(item.fileName)),
            duration: item.durationMs != null
                ? Duration(milliseconds: item.durationMs!)
                : null,
            resolution: null,
            metadata: {
              'threads': item.threads,
              'durationMs': item.durationMs,
              'speedMbps': item.speedMbps,
            },
            isInTrash: false,
            deletedAt: null,
          );
        }).toList();

        // Sort by completion date (newest first)
        backendFiles.sort((a, b) => (b.completedAt ?? DateTime.now())
            .compareTo(a.completedAt ?? DateTime.now()));

        return backendFiles;
      } catch (apiError) {
        print('⚠️ Backend API failed, falling back to local Hive: $apiError');
      }

      // Fallback to local Hive data
      final files = HiveBoxes.getFilesBox().values.toList();
      final completedFiles = files
          .where((file) => file.status == DownloadStatus.completed)
          .toList();

      // Sort by completion date (newest first)
      completedFiles.sort((a, b) => (b.completedAt ?? DateTime.now())
          .compareTo(a.completedAt ?? DateTime.now()));

      print('📋 Loaded ${completedFiles.length} items from local Hive');
      return completedFiles;
    } catch (e) {
      print('❌ Error loading download history: $e');
      return [];
    }
  }

  // Delete a history record from backend by download uuid
  Future<bool> deleteHistoryByUuid(String uuid) async {
    try {
      final ok = await _downloadService.deleteHistoryItem(
        uuid: uuid,
        userId: await _getSavedUserId(),
      );
      return ok;
    } catch (e) {
      return false;
    }
  }

  Future<int> _getSavedUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt('user_id') ?? 1;
    } catch (_) {
      return 1;
    }
  }

  // Open file
  Future<void> openFile(FileModel file) async {
    try {
      if (file.originalPath != null && file.originalPath!.isNotEmpty) {
        // File is stored locally
        final filePath = file.originalPath!;
        final fileExists = await File(filePath).exists();

        if (fileExists) {
          // Use open_filex package to open the file
          // You might need to add this package to pubspec.yaml
          // import 'package:open_filex/open_filex.dart';
          // await OpenFilex.open(filePath);

          print('Mở file: $filePath');
        } else {
          throw Exception('File không tồn tại');
        }
      } else {
        throw Exception('Không thể mở file này');
      }
    } catch (e) {
      throw Exception('Lỗi mở file: $e');
    }
  }

  // Private helper methods
  Future<void> _saveToHive(DownloadTask task,
      {required DownloadStatus status}) async {
    final fileModel = FileModel(
      id: task.id,
      name: task.fileName,
      extension: task.fileExtension,
      base64Data: '',
      size: 0,
      createdAt: DateTime.now(),
      originalPath: task.url,
      downloadId: task.downloadId,
      status: status,
      progress: 0.0,
      downloadSpeed: null,
      eta: null,
      errorMessage: null,
      completedAt: null,
      fileType: FileIconHelper.getFileTypeFromExtension(task.fileExtension),
      duration: null,
      resolution: null,
      metadata: null,
      isInTrash: false,
      deletedAt: null,
    );

    await HiveBoxes.getFilesBox().put(fileModel.id, fileModel);
  }

  Future<void> _updateHiveProgress(
      DownloadTask task, double progress, String speed, String eta) async {
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.downloading,
          progress: progress,
          downloadSpeed: speed,
          eta: eta,
        ),
      );
    }
  }

  Future<void> _updateHiveError(DownloadTask task, String error) async {
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.failed,
          errorMessage: error,
        ),
      );
    }
  }

  String _getFileExtensionFromFilename(String filename) {
    if (filename.isEmpty) return 'bin';
    final dotIndex = filename.lastIndexOf('.');
    return dotIndex > 0
        ? filename.substring(dotIndex + 1).toLowerCase()
        : 'bin';
  }
}
