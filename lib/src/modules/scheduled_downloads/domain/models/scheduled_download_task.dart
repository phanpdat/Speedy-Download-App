import 'package:hive/hive.dart';

part 'scheduled_download_task.g.dart';

@HiveType(typeId: 10)
class ScheduledDownloadTask extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String url;

  @HiveField(2)
  String fileName;

  @HiveField(3)
  int threads;

  @HiveField(4)
  DateTime scheduledTime;

  @HiveField(5)
  DateTime createdAt;

  @HiveField(6)
  ScheduledStatus status;

  @HiveField(7)
  String? downloadId;

  @HiveField(8)
  String? error;

  @HiveField(9)
  String? description;

  @HiveField(10)
  int? fileSize;

  @HiveField(11)
  DateTime? completedAt;

  @HiveField(12)
  double progress;

  @HiveField(13)
  String speed;

  @HiveField(14)
  String eta;

  ScheduledDownloadTask({
    required this.id,
    required this.url,
    required this.fileName,
    required this.threads,
    required this.scheduledTime,
    required this.createdAt,
    this.status = ScheduledStatus.pending,
    this.downloadId,
    this.error,
    this.description,
    this.fileSize,
    this.completedAt,
    this.progress = 0.0,
    this.speed = '',
    this.eta = '',
  });

  factory ScheduledDownloadTask.fromJson(Map<String, dynamic> json) {
    return ScheduledDownloadTask(
      id: json['id'] ?? '',
      url: json['url'] ?? '',
      fileName: json['fileName'] ?? '',
      threads: json['threads'] ?? 4,
      scheduledTime: DateTime.parse(json['scheduledTime']),
      createdAt: DateTime.parse(json['createdAt']),
      status: ScheduledStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ScheduledStatus.pending,
      ),
      downloadId: json['downloadId'],
      error: json['error'],
      description: json['description'],
      fileSize: json['fileSize'],
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      progress: (json['progress'] ?? 0.0).toDouble(),
      speed: json['speed'] ?? '',
      eta: json['eta'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'fileName': fileName,
      'threads': threads,
      'scheduledTime': scheduledTime.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
      'downloadId': downloadId,
      'error': error,
      'description': description,
      'fileSize': fileSize,
      'completedAt': completedAt?.toIso8601String(),
      'progress': progress,
      'speed': speed,
      'eta': eta,
    };
  }

  ScheduledDownloadTask copyWith({
    String? id,
    String? url,
    String? fileName,
    int? threads,
    DateTime? scheduledTime,
    DateTime? createdAt,
    ScheduledStatus? status,
    String? downloadId,
    String? error,
    String? description,
    int? fileSize,
    DateTime? completedAt,
    double? progress,
    String? speed,
    String? eta,
  }) {
    return ScheduledDownloadTask(
      id: id ?? this.id,
      url: url ?? this.url,
      fileName: fileName ?? this.fileName,
      threads: threads ?? this.threads,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      downloadId: downloadId ?? this.downloadId,
      error: error ?? this.error,
      description: description ?? this.description,
      fileSize: fileSize ?? this.fileSize,
      completedAt: completedAt ?? this.completedAt,
      progress: progress ?? this.progress,
      speed: speed ?? this.speed,
      eta: eta ?? this.eta,
    );
  }

  // Helper methods
  bool get isPending => status == ScheduledStatus.pending;
  bool get isRunning => status == ScheduledStatus.running;
  bool get isCompleted => status == ScheduledStatus.completed;
  bool get isFailed => status == ScheduledStatus.failed;
  bool get isCancelled => status == ScheduledStatus.cancelled;

  bool get isReadyToStart {
    return isPending && DateTime.now().isAfter(scheduledTime);
  }

  Duration get timeUntilStart {
    return scheduledTime.difference(DateTime.now());
  }

  String get timeUntilStartFormatted {
    final duration = timeUntilStart;
    if (duration.isNegative) return 'Đã đến giờ';

    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    if (days > 0) {
      return '${days} ngày ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  @override
  String toString() {
    return 'ScheduledDownloadTask(id: $id, fileName: $fileName, scheduledTime: $scheduledTime, status: $status)';
  }
}

@HiveType(typeId: 11)
enum ScheduledStatus {
  @HiveField(0)
  pending,

  @HiveField(1)
  running,

  @HiveField(2)
  completed,

  @HiveField(3)
  failed,

  @HiveField(4)
  cancelled,
}
