class DownloadItem {
  final int id;
  final String url;
  final String fileName;
  final String filePath;
  final int? fileSize;
  final int? threads;
  final int? durationMs;
  final double? speedMbps;
  final String status;
  final String createdAt;
  final String uuid;

  DownloadItem({
    required this.id,
    required this.url,
    required this.fileName,
    required this.filePath,
    this.fileSize,
    this.threads,
    this.durationMs,
    this.speedMbps,
    required this.status,
    required this.createdAt,
    required this.uuid,
  });

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
        id: j['id'] as int,
        url: j['url'] as String,
        fileName: j['fileName'] as String,
        filePath: j['filePath'] as String,
        fileSize: j['fileSize'] as int?,
        threads: j['threads'] as int?,
        durationMs: j['durationMs'] as int?,
        speedMbps: (j['speedMbps'] != null)
            ? (j['speedMbps'] as num).toDouble()
            : null,
        status: j['status'] as String,
        createdAt: j['createdAt'] as String,
        uuid: j['uuid'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'fileName': fileName,
        'filePath': filePath,
        'fileSize': fileSize,
        'threads': threads,
        'durationMs': durationMs,
        'speedMbps': speedMbps,
        'status': status,
        'createdAt': createdAt,
        'uuid': uuid,
      };
}
