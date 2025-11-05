import '../../../downloads/domain/repository/download_repository.dart';
import '../models/scheduled_download_models.dart';
import '../../../../core/data/local/hive/hivebox/hive_boxes.dart';

class ScheduledDownloadRepository {
  static ScheduledDownloadRepository? _instance;
  static ScheduledDownloadRepository get instance =>
      _instance ??= ScheduledDownloadRepository._();

  ScheduledDownloadRepository._();

  final DownloadRepository _downloadRepository = DownloadRepository();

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
      // Update status to running
      final updatedTask = task.copyWith(
        status: ScheduledStatus.running,
        downloadId: DateTime.now().millisecondsSinceEpoch.toString(),
      );

      await updateScheduledDownload(updatedTask);

      // Start actual download using DownloadRepository
      // Don't pass suggestedFilename to let repository auto-detect from URL
      final downloadTask = await _downloadRepository.startDownload(
        url: task.url,
        threads: task.threads,
      );

      if (downloadTask.downloadId != null) {
        // Start watching progress like in download_page.dart
        downloadTask.subscription =
            _downloadRepository.watchDownloadProgress(downloadTask).listen(
          (updatedDownloadTask) {
            // Update progress in the download task
            // The progress will be handled by the download task itself
          },
          onError: (error) {
            print('❌ Scheduled download error: $error');
            // Update status to failed
            _updateScheduledTaskStatus(task.id, ScheduledStatus.failed,
                error: error.toString());
          },
          onDone: () {
            print('✅ Scheduled download completed: ${task.fileName}');
            // Update status to completed
            _updateScheduledTaskStatus(task.id, ScheduledStatus.completed);
          },
        );

        return true;
      } else {
        // Update status to failed
        final failedTask = updatedTask.copyWith(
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
        final cancelledTask = task.copyWith(status: ScheduledStatus.cancelled);
        await box.put(taskId, cancelledTask);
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
    final readyTasks = getPendingDownloads();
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
