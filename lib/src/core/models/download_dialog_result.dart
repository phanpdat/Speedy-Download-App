class DownloadDialogResult {
  final String url;
  final int threads;
  final String fileName;

  DownloadDialogResult({
    required this.url,
    required this.threads,
    required this.fileName,
  });

  factory DownloadDialogResult.fromJson(Map<String, dynamic> json) {
    return DownloadDialogResult(
      url: json['url'] as String,
      threads: json['threads'] as int,
      fileName: json['fileName'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'threads': threads,
      'fileName': fileName,
    };
  }

  @override
  String toString() {
    return 'DownloadDialogResult(url: $url, threads: $threads, fileName: $fileName)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DownloadDialogResult &&
        other.url == url &&
        other.threads == threads &&
        other.fileName == fileName;
  }

  @override
  int get hashCode => url.hashCode ^ threads.hashCode ^ fileName.hashCode;
}
