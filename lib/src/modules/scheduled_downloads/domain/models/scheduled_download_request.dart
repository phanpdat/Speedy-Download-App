class ScheduledDownloadRequest {
  final String url;
  final String fileName;
  final int threads;
  final DateTime scheduledTime;
  final String? description;

  ScheduledDownloadRequest({
    required this.url,
    required this.fileName,
    required this.threads,
    required this.scheduledTime,
    this.description,
  });

  factory ScheduledDownloadRequest.fromJson(Map<String, dynamic> json) {
    return ScheduledDownloadRequest(
      url: json['url'] ?? '',
      fileName: json['fileName'] ?? '',
      threads: json['threads'] ?? 4,
      scheduledTime: DateTime.parse(json['scheduledTime']),
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'fileName': fileName,
      'threads': threads,
      'scheduledTime': scheduledTime.toIso8601String(),
      'description': description,
    };
  }

  @override
  String toString() {
    return 'ScheduledDownloadRequest(url: $url, fileName: $fileName, threads: $threads, scheduledTime: $scheduledTime)';
  }
}
