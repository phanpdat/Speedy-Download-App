import '../../../downloads/domain/repository/download_repository.dart';
import '../models/scheduled_download_models.dart';
import '../../../../core/data/local/hive/hivebox/hive_boxes.dart';

class ScheduledDownloadRepository {
  static ScheduledDownloadRepository? _instance;
  static ScheduledDownloadRepository get instance =>
      _instance ??= ScheduledDownloadRepository._();

  ScheduledDownloadRepository._();

  final DownloadRepository _downloadRepository = DownloadRepository();

  // Map to track active download tasks by scheduled task ID
  final Map<String, String> _activeDownloads =
      {}; // scheduledTaskId -> downloadId

  // Get all scheduled downloads
  List<ScheduledDownloadTask> getAllScheduledDownloads() {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final tasks = box.values.toList();
      tasks.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
      return tasks;
    } catch (e) {
      print('❌ Error loading scheduled downloads: $e');
      return [];
    }
  }

  // Get pending downloads (ready to start)
  List<ScheduledDownloadTask> getPendingDownloads() {
    return getAllScheduledDownloads()
        .where((task) => task.isPending && task.isReadyToStart)
        .toList();
  }

  // Get downloads by status
  List<ScheduledDownloadTask> getDownloadsByStatus(ScheduledStatus status) {
    return getAllScheduledDownloads()
        .where((task) => task.status == status)
        .toList();
  }

  // Add new scheduled download
  Future<bool> addScheduledDownload(ScheduledDownloadRequest request) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final newTask = ScheduledDownloadTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        url: request.url,
        fileName: request.fileName,
        threads: request.threads,
        scheduledTime: request.scheduledTime,
        createdAt: DateTime.now(),
        description: request.description,
      );

      await box.put(newTask.id, newTask);
      return true;
    } catch (e) {
      print('❌ Error adding scheduled download: $e');
      return false;
    }
  }

  // Update scheduled download
  Future<bool> updateScheduledDownload(ScheduledDownloadTask task) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      await box.put(task.id, task);
      return true;
    } catch (e) {
      print('❌ Error updating scheduled download: $e');
      return false;
    }
  }

  // Delete scheduled download
  Future<bool> deleteScheduledDownload(String taskId) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      await box.delete(taskId);
      return true;
    } catch (e) {
      print('❌ Error deleting scheduled download: $e');
      return false;
    }
  }

  // Start a scheduled download (convert to regular download)
  Future<bool> startScheduledDownload(ScheduledDownloadTask task) async {
    try {
      print('📥 startScheduledDownload called for: ${task.fileName}');

      // Start actual download using DownloadRepository
      // Pass fileName from scheduled task
      final downloadTask = await _downloadRepository.startDownload(
        url: task.url,
        threads: task.threads,
        suggestedFilename: task.fileName,
      );

      print(
          '🎲 DownloadTask created: downloadId=${downloadTask.downloadId}, status=${downloadTask.status}');

      if (downloadTask.downloadId != null) {
        // Update scheduled task with downloadId and running status
        final updatedTask = task.copyWith(
          status: ScheduledStatus.running,
          downloadId: downloadTask.downloadId,
          progress: 0.0,
          speed: '',
          eta: '',
        );
        await updateScheduledDownload(updatedTask);

        // Track active download
        _activeDownloads[task.id] = downloadTask.downloadId!;

        // Start watching progress like in download_page.dart
        print(
            '🚀 Starting progress watch for scheduled task: ${task.id} - downloadId: ${downloadTask.downloadId}');
        downloadTask.subscription =
            _downloadRepository.watchDownloadProgress(downloadTask).listen(
          (updatedDownloadTask) {
            print(
                '📡 Received progress update: ${updatedDownloadTask.targetProgress.toStringAsFixed(1)}% (progress=${updatedDownloadTask.progress.toStringAsFixed(1)}%)');
            // Update progress, speed, eta in scheduled task
            // Use targetProgress because that's what watchDownloadProgress sets
            _updateScheduledTaskProgress(
              task.id,
              updatedDownloadTask.targetProgress,
              updatedDownloadTask.speed,
              updatedDownloadTask.eta,
            );
          },
          onError: (error) {
            print('❌ Scheduled download error: $error');
            // Remove from active downloads
            _activeDownloads.remove(task.id);
            // Update status to failed
            _updateScheduledTaskStatus(task.id, ScheduledStatus.failed,
                error: error.toString());
          },
          onDone: () {
            print('✅ Scheduled download completed: ${task.fileName}');
            // Remove from active downloads
            _activeDownloads.remove(task.id);
            // Update status to completed
            _updateScheduledTaskStatus(task.id, ScheduledStatus.completed);
          },
        );

        return true;
      } else {
        // Update status to failed
        final failedTask = task.copyWith(
          status: ScheduledStatus.failed,
          error: 'Failed to start download',
        );
        await updateScheduledDownload(failedTask);
        return false;
      }
    } catch (e) {
      print('❌ Error starting scheduled download: $e');

      // Update status to failed
      final failedTask = task.copyWith(
        status: ScheduledStatus.failed,
        error: e.toString(),
      );
      await updateScheduledDownload(failedTask);
      return false;
    }
  }

  // Helper method to update scheduled task progress
  Future<void> _updateScheduledTaskProgress(
    String taskId,
    double progress,
    String speed,
    String eta,
  ) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final task = box.get(taskId);
      if (task != null) {
        print(
            '📊 Updating scheduled task progress: $taskId - ${progress.toStringAsFixed(1)}% - $speed - $eta');
        final updatedTask = task.copyWith(
          progress: progress,
          speed: speed,
          eta: eta,
        );
        await box.put(taskId, updatedTask);
      } else {
        print('⚠️ Scheduled task not found for progress update: $taskId');
      }
    } catch (e) {
      print('❌ Error updating scheduled task progress: $e');
    }
  }

  // Helper method to update scheduled task status
  Future<void> _updateScheduledTaskStatus(String taskId, ScheduledStatus status,
      {String? error}) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final task = box.get(taskId);
      if (task != null) {
        final updatedTask = task.copyWith(
          status: status,
          completedAt:
              status == ScheduledStatus.completed ? DateTime.now() : null,
          error: error,
          progress: status == ScheduledStatus.completed ? 100.0 : task.progress,
        );
        await box.put(taskId, updatedTask);
      }
    } catch (e) {
      print('❌ Error updating scheduled task status: $e');
    }
  }

  // Cancel a scheduled download
  Future<bool> cancelScheduledDownload(String taskId) async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final task = box.get(taskId);
      if (task == null) return false;

      if (task.status == ScheduledStatus.pending) {
        // Delete from Hive instead of marking as cancelled
        await box.delete(taskId);
        print('🗑️ Deleted scheduled download from Hive: $taskId');
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Error cancelling scheduled download: $e');
      return false;
    }
  }

  // Check and start ready downloads
  Future<List<ScheduledDownloadTask>> checkAndStartReadyDownloads() async {
    final allTasks = getAllScheduledDownloads();
    print('📋 Total scheduled downloads: ${allTasks.length}');

    for (var task in allTasks) {
      print(
          '   - ${task.fileName}: status=${task.status.name}, scheduledTime=${task.scheduledTime}, now=${DateTime.now()}');
      print(
          '     isPending=${task.isPending}, isReadyToStart=${task.isReadyToStart}');
    }

    final readyTasks = getPendingDownloads();
    print('✅ Ready to start: ${readyTasks.length} downloads');

    final startedTasks = <ScheduledDownloadTask>[];

    for (final task in readyTasks) {
      print('🚀 Starting scheduled download: ${task.fileName}');
      final success = await startScheduledDownload(task);
      if (success) {
        startedTasks.add(task);
      }
    }

    return startedTasks;
  }

  // Get countdown info for a task
  String getCountdownForTask(String taskId) {
    final box = HiveBoxes.getScheduledDownloadsBox();
    final task = box.get(taskId);
    if (task == null) return 'Task not found';
    return task.timeUntilStartFormatted;
  }

  // Clear all completed/failed downloads older than 7 days
  Future<bool> cleanupOldDownloads() async {
    try {
      final box = HiveBoxes.getScheduledDownloadsBox();
      final cutoffDate = DateTime.now().subtract(const Duration(days: 7));

      final tasksToDelete = <String>[];

      for (final task in box.values) {
        if (task.status == ScheduledStatus.completed ||
            task.status == ScheduledStatus.failed) {
          if (task.completedAt?.isBefore(cutoffDate) ?? false) {
            tasksToDelete.add(task.id);
          }
        }
      }

      for (final taskId in tasksToDelete) {
        await box.delete(taskId);
      }

      return true;
    } catch (e) {
      print('❌ Error cleaning up old downloads: $e');
      return false;
    }
  }
}
