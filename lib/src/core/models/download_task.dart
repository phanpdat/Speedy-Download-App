import 'dart:async';
import '../data/local/hive/models/file_model.dart';

class DownloadTask {
  final String id;
  final String url;
  final int threads;
  String? downloadId;
  String? filePath;
  String? suggestedFilename;
  double progress = 0.0;
  String speed = '';
  String eta = '';
  DownloadStatus status = DownloadStatus.pending;
  String? error;
  StreamSubscription<DownloadTask>? subscription;
  // UI animation helpers
  double targetProgress = 0.0;
  Timer? animTimer;

  DownloadTask({
    required this.id,
    required this.url,
    required this.threads,
  });

  // Getters for file information
  String get fileName => _getFileName(url);
  String get fileExtension => _getFileExtension(url);

  String _getFileName(String url) {
    final uri = Uri.tryParse(url);
    final last =
        uri?.pathSegments.isNotEmpty == true ? uri!.pathSegments.last : url;
    final dotIndex = last.lastIndexOf('.');
    return dotIndex > 0 ? last.substring(0, dotIndex) : last;
  }

  String _getFileExtension(String url) {
    final uri = Uri.tryParse(url);
    final last =
        uri?.pathSegments.isNotEmpty == true ? uri!.pathSegments.last : url;
    final dotIndex = last.lastIndexOf('.');
    return dotIndex > 0 ? last.substring(dotIndex + 1).toLowerCase() : 'bin';
  }

  // Helper methods
  void updateProgress(double newProgress, String newSpeed, String newEta) {
    progress = newProgress;
    speed = newSpeed;
    eta = newEta;
  }

  void updateStatus(DownloadStatus newStatus, {String? errorMessage}) {
    status = newStatus;
    if (errorMessage != null) {
      error = errorMessage;
    }
  }

  void cancel() {
    subscription?.cancel();
    animTimer?.cancel();
    status = DownloadStatus.cancelled;
  }

  void dispose() {
    subscription?.cancel();
    animTimer?.cancel();
  }

  // Factory methods
  factory DownloadTask.fromUrl({
    required String url,
    required int threads,
    String? id,
  }) {
    return DownloadTask(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      url: url,
      threads: threads,
    );
  }

  // JSON serialization
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'threads': threads,
      'downloadId': downloadId,
      'filePath': filePath,
      'suggestedFilename': suggestedFilename,
      'progress': progress,
      'speed': speed,
      'eta': eta,
      'status': status.name,
      'error': error,
    };
  }

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    final task = DownloadTask(
      id: json['id'] as String,
      url: json['url'] as String,
      threads: json['threads'] as int,
    );

    task.downloadId = json['downloadId'] as String?;
    task.filePath = json['filePath'] as String?;
    task.suggestedFilename = json['suggestedFilename'] as String?;
    task.progress = (json['progress'] as num?)?.toDouble() ?? 0.0;
    task.speed = json['speed'] as String? ?? '';
    task.eta = json['eta'] as String? ?? '';
    task.status = DownloadStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => DownloadStatus.pending,
    );
    task.error = json['error'] as String?;

    return task;
  }

  @override
  String toString() {
    return 'DownloadTask(id: $id, url: $url, fileName: $fileName, status: $status, progress: ${progress.toStringAsFixed(1)}%)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DownloadTask &&
        other.id == id &&
        other.url == url &&
        other.threads == threads;
  }

  @override
  int get hashCode => id.hashCode ^ url.hashCode ^ threads.hashCode;
}
