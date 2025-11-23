class StartDownloadResponse {
  final String downloadId;
  final String? filePath;

  StartDownloadResponse({
    required this.downloadId,
    this.filePath,
  });

  factory StartDownloadResponse.fromJson(Map<String, dynamic> json) {
    return StartDownloadResponse(
      downloadId: json['downloadId'] as String,
      filePath: json['filePath'] as String?,
    );
  }

  factory StartDownloadResponse.fromMap(Map<String, String> map) {
    return StartDownloadResponse(
      downloadId: map['downloadId'] ?? '',
      filePath: map['filePath'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'downloadId': downloadId,
      'filePath': filePath,
    };
  }

  Map<String, String> toMap() {
    return {
      'downloadId': downloadId,
      if (filePath != null) 'filePath': filePath!,
    };
  }

  @override
  String toString() {
    return 'StartDownloadResponse(downloadId: $downloadId, filePath: $filePath)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StartDownloadResponse &&
        other.downloadId == downloadId &&
        other.filePath == filePath;
  }

  @override
  int get hashCode => downloadId.hashCode ^ filePath.hashCode;
}
