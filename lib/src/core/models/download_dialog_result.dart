class DownloadDialogResult {
  final String url;
  final int threads;

  DownloadDialogResult({
    required this.url,
    required this.threads,
  });

  factory DownloadDialogResult.fromJson(Map<String, dynamic> json) {
    return DownloadDialogResult(
      url: json['url'] as String,
      threads: json['threads'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'threads': threads,
    };
  }

  @override
  String toString() {
    return 'DownloadDialogResult(url: $url, threads: $threads)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DownloadDialogResult &&
        other.url == url &&
        other.threads == threads;
  }

  @override
  int get hashCode => url.hashCode ^ threads.hashCode;
}
