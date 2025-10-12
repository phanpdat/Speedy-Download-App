class ThreadProgress {
  final int threadIndex;
  final int downloaded;
  final int total;
  final double percent;
  final double speedBps;
  final String speedText;
  final int lastDownloaded;
  final int lastUpdateTime;

  ThreadProgress({
    required this.threadIndex,
    required this.downloaded,
    required this.total,
    required this.percent,
    required this.speedBps,
    required this.speedText,
    required this.lastDownloaded,
    required this.lastUpdateTime,
  });

  factory ThreadProgress.fromJson(Map<String, dynamic> json) {
    return ThreadProgress(
      threadIndex: json['threadIndex'] as int? ?? 0,
      downloaded: json['downloaded'] as int? ?? 0,
      total: json['total'] as int? ?? 0,
      percent: (json['percent'] as num?)?.toDouble() ?? 0.0,
      speedBps: (json['speedBps'] as num?)?.toDouble() ?? 0.0,
      speedText: json['speedText'] as String? ?? '',
      lastDownloaded: json['lastDownloaded'] as int? ?? 0,
      lastUpdateTime: json['lastUpdateTime'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'threadIndex': threadIndex,
      'downloaded': downloaded,
      'total': total,
      'percent': percent,
      'speedBps': speedBps,
      'speedText': speedText,
      'lastDownloaded': lastDownloaded,
      'lastUpdateTime': lastUpdateTime,
    };
  }

  @override
  String toString() {
    return 'ThreadProgress(threadIndex: $threadIndex, downloaded: $downloaded/$total, percent: ${percent.toStringAsFixed(1)}%, speed: $speedText)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ThreadProgress &&
        other.threadIndex == threadIndex &&
        other.downloaded == downloaded &&
        other.total == total &&
        other.percent == percent &&
        other.speedBps == speedBps &&
        other.speedText == speedText &&
        other.lastDownloaded == lastDownloaded &&
        other.lastUpdateTime == lastUpdateTime;
  }

  @override
  int get hashCode {
    return threadIndex.hashCode ^
        downloaded.hashCode ^
        total.hashCode ^
        percent.hashCode ^
        speedBps.hashCode ^
        speedText.hashCode ^
        lastDownloaded.hashCode ^
        lastUpdateTime.hashCode;
  }
}
