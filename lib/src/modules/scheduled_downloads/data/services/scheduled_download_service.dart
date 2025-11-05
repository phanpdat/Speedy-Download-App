import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/repository/scheduled_download_repository.dart';
import '../../domain/models/scheduled_download_models.dart';

class ScheduledDownloadService {
  static ScheduledDownloadService? _instance;
  static ScheduledDownloadService get instance =>
      _instance ??= ScheduledDownloadService._();

  ScheduledDownloadService._();

  final ScheduledDownloadRepository _repository =
      ScheduledDownloadRepository.instance;
  Timer? _checkTimer;
  bool _isRunning = false;

  // Start the background service
  void start() {
    if (_isRunning) return;

    _isRunning = true;
    print('🕐 Starting scheduled download service...');

    // Check immediately
    _checkScheduledDownloads();

    // Then check every 30 seconds
    _checkTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkScheduledDownloads();
    });
  }

  // Stop the background service
  void stop() {
    if (!_isRunning) return;

    _isRunning = false;
    _checkTimer?.cancel();
    _checkTimer = null;
    print('🛑 Stopped scheduled download service');
  }

  // Check for ready downloads and start them
  Future<void> _checkScheduledDownloads() async {
    try {
      if (kDebugMode) {
        print('🔍 Checking for scheduled downloads...');
      }

      final startedTasks = await _repository.checkAndStartReadyDownloads();

      if (startedTasks.isNotEmpty) {
        print('🚀 Started ${startedTasks.length} scheduled downloads');
        for (final task in startedTasks) {
          print('  - ${task.fileName} (${task.scheduledTime})');
        }
      }
    } catch (e) {
      print('❌ Error checking scheduled downloads: $e');
    }
  }

  // Get status of the service
  bool get isRunning => _isRunning;

  // Force check now (for testing)
  Future<void> forceCheck() async {
    await _checkScheduledDownloads();
  }

  // Get next scheduled download time
  DateTime? getNextScheduledTime() {
    final pendingTasks =
        _repository.getDownloadsByStatus(ScheduledStatus.pending);
    if (pendingTasks.isEmpty) return null;

    pendingTasks.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
    return pendingTasks.first.scheduledTime;
  }

  // Get countdown to next scheduled download
  String getNextScheduledCountdown() {
    final nextTime = getNextScheduledTime();
    if (nextTime == null) return 'No scheduled downloads';

    final now = DateTime.now();
    if (nextTime.isBefore(now)) return 'Ready to start';

    final duration = nextTime.difference(now);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    if (days > 0) {
      return 'Next in ${days}d ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return 'Next in ${hours}h ${minutes}m';
    } else {
      return 'Next in ${minutes}m';
    }
  }

  void dispose() {
    stop();
  }
}
