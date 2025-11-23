class DownloadInfoResponse {
  final String? filename;
  final int? fileSize;
  final String? status;
  final String? filePath;

  DownloadInfoResponse({
    this.filename,
    this.fileSize,
    this.status,
    this.filePath,
  });

  factory DownloadInfoResponse.fromJson(Map<String, dynamic> json) {
    return DownloadInfoResponse(
      filename: json['filename'] as String?,
      fileSize: json['fileSize'] as int?,
      status: json['status'] as String?,
      filePath: json['filePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'filename': filename,
      'fileSize': fileSize,
      'status': status,
      'filePath': filePath,
    };
  }

  @override
  String toString() {
    return 'DownloadInfoResponse(filename: $filename, fileSize: $fileSize, status: $status, filePath: $filePath)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DownloadInfoResponse &&
        other.filename == filename &&
        other.fileSize == fileSize &&
        other.status == status &&
        other.filePath == filePath;
  }

  @override
  int get hashCode {
    return filename.hashCode ^
        fileSize.hashCode ^
        status.hashCode ^
        filePath.hashCode;
  }
}
