import 'dart:async';
import 'package:dio/dio.dart';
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
  // Local save cancellation - to cancel when paused
  CancelToken? localSaveCancelToken;

  DownloadTask({
    required this.id,
    required this.url,
    required this.threads,
  });

  // Getters for file information
  String get fileName {
    // Use suggestedFilename if available, otherwise extract from URL
    if (suggestedFilename != null && suggestedFilename!.isNotEmpty) {
      return suggestedFilename!;
    }
    return _getFileName(url);
  }

  String get fileExtension {
    // If suggestedFilename has extension, extract from it
    if (suggestedFilename != null && suggestedFilename!.isNotEmpty) {
      final dotIndex = suggestedFilename!.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < suggestedFilename!.length - 1) {
        return suggestedFilename!.substring(dotIndex + 1).toLowerCase();
      }
    }
    return _getFileExtension(url);
  }

  String _getFileName(String url) {
    final uri = Uri.tryParse(url);
    final last =
        uri?.pathSegments.isNotEmpty == true ? uri!.pathSegments.last : url;
    final dotIndex = last.lastIndexOf('.');
    return dotIndex > 0 ? last.substring(0, dotIndex) : last;
  }

  String _getFileExtension(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return 'bin';

    // Try to get extension from path
    final pathSegments = uri.pathSegments;
    if (pathSegments.isNotEmpty) {
      final lastSegment = pathSegments.last;
      final dotIndex = lastSegment.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < lastSegment.length - 1) {
        return lastSegment.substring(dotIndex + 1).toLowerCase();
      }
    }

    // Try to get extension from query parameters (common for video URLs)
    final queryParams = uri.queryParameters;
    if (queryParams.containsKey('format')) {
      return queryParams['format']!.toLowerCase();
    }

    // Try to detect from URL patterns
    final urlLower = url.toLowerCase();
    if (urlLower.contains('.mp4')) return 'mp4';
    if (urlLower.contains('.avi')) return 'avi';
    if (urlLower.contains('.mkv')) return 'mkv';
    if (urlLower.contains('.mov')) return 'mov';
    if (urlLower.contains('.wmv')) return 'wmv';
    if (urlLower.contains('.flv')) return 'flv';
    if (urlLower.contains('.webm')) return 'webm';
    if (urlLower.contains('.m4v')) return 'm4v';

    // Audio formats
    if (urlLower.contains('.mp3')) return 'mp3';
    if (urlLower.contains('.wav')) return 'wav';
    if (urlLower.contains('.flac')) return 'flac';
    if (urlLower.contains('.aac')) return 'aac';
    if (urlLower.contains('.ogg')) return 'ogg';

    // Document formats
    if (urlLower.contains('.pdf')) return 'pdf';
    if (urlLower.contains('.doc')) return 'doc';
    if (urlLower.contains('.docx')) return 'docx';
    if (urlLower.contains('.xls')) return 'xls';
    if (urlLower.contains('.xlsx')) return 'xlsx';
    if (urlLower.contains('.ppt')) return 'ppt';
    if (urlLower.contains('.pptx')) return 'pptx';

    // Image formats
    if (urlLower.contains('.jpg') || urlLower.contains('.jpeg')) return 'jpg';
    if (urlLower.contains('.png')) return 'png';
    if (urlLower.contains('.gif')) return 'gif';
    if (urlLower.contains('.bmp')) return 'bmp';
    if (urlLower.contains('.webp')) return 'webp';

    // Archive formats
    if (urlLower.contains('.zip')) return 'zip';
    if (urlLower.contains('.rar')) return 'rar';
    if (urlLower.contains('.7z')) return '7z';
    if (urlLower.contains('.tar')) return 'tar';
    if (urlLower.contains('.gz')) return 'gz';

    // Default fallback
    return 'bin';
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
