import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:auto_route/auto_route.dart';
import 'components/download_link_dialog.dart';
import 'components/history_item_widget.dart';
import '../../../core/services/download_service.dart';
import '../../../core/data/local/hive/hivebox/hive_boxes.dart';
import '../../../core/data/local/hive/models/file_model.dart';

@RoutePage()
class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final DownloadService _downloadService = DownloadService();
  final List<_DownloadTask> _tasks = [];
  final List<FileModel> _history = [];
  int _threads = 4;

  @override
  void initState() {
    super.initState();
    _loadDownloadHistory();
  }

  @override
  void dispose() {
    for (final task in _tasks) {
      task.subscription?.cancel();
      task.animTimer?.cancel();
    }
    _downloadService.dispose();
    super.dispose();
  }

  Future<void> _loadDownloadHistory() async {
    try {
      try {
        final backendHistory =
            await _downloadService.getDownloadHistory(userId: 1);
        print('📋 Loaded ${backendHistory.length} items from backend history');

        if (backendHistory.isEmpty) {
          print(
              '⚠️ Backend returned empty array, falling back to local Hive data');
          throw Exception(
              'Backend returned empty array - using local fallback');
        }

        final List<FileModel> backendFiles = backendHistory.map((item) {
          // Parse createdAt from string
          DateTime? createdAt;
          try {
            createdAt = DateTime.parse(item.createdAt);
          } catch (e) {
            createdAt = DateTime.now();
          }

          // Calculate download speed from durationMs and fileSize
          String? downloadSpeed;
          if (item.durationMs != null &&
              item.fileSize != null &&
              item.durationMs! > 0) {
            final speedBps =
                (item.fileSize! * 1000) / item.durationMs!; // bytes per second
            if (speedBps >= 1024 * 1024) {
              downloadSpeed =
                  '${(speedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
            } else if (speedBps >= 1024) {
              downloadSpeed = '${(speedBps / 1024).toStringAsFixed(1)} KB/s';
            } else {
              downloadSpeed = '${speedBps.toStringAsFixed(0)} B/s';
            }
          }

          return FileModel(
            id: item.id.toString(),
            name: item.fileName,
            extension: _getFileExtensionFromFilename(item.fileName),
            base64Data: '', // Not needed for history
            size: item.fileSize ?? 0,
            createdAt: createdAt,
            originalPath: item.filePath,
            downloadId: item.uuid,
            status: DownloadStatus.completed,
            progress: 100.0,
            downloadSpeed: downloadSpeed,
            eta: null,
            errorMessage: null,
            completedAt: createdAt, // Use createdAt as completedAt for now
            fileType: _detectFileTypeFromExtension(
                _getFileExtensionFromFilename(item.fileName)),
            duration: item.durationMs != null
                ? Duration(milliseconds: item.durationMs!)
                : null,
            resolution: null,
            metadata: {
              'threads': item.threads,
              'durationMs': item.durationMs,
              'speedMbps': item.speedMbps,
            },
            isInTrash: false,
            deletedAt: null,
          );
        }).toList();

        // Sort by completion date (newest first)
        backendFiles.sort((a, b) => (b.completedAt ?? DateTime.now())
            .compareTo(a.completedAt ?? DateTime.now()));

        if (mounted) {
          setState(() {
            _history.clear();
            _history.addAll(backendFiles);
          });
        }

        return; // Success, exit early
      } catch (apiError) {
        print('⚠️ Backend API failed, falling back to local Hive: $apiError');
      }

      // Fallback to local Hive data
      final files = HiveBoxes.getFilesBox().values.toList();
      final completedFiles = files
          .where((file) => file.status == DownloadStatus.completed)
          .toList();

      // Sort by completion date (newest first)
      completedFiles.sort((a, b) => (b.completedAt ?? DateTime.now())
          .compareTo(a.completedAt ?? DateTime.now()));

      if (mounted) {
        setState(() {
          _history.clear();
          _history.addAll(completedFiles);
        });
      }

      print('📋 Loaded ${completedFiles.length} items from local Hive');
    } catch (e) {
      print('❌ Error loading download history: $e');
      if (mounted) {
        setState(() {
          _history.clear();
        });
      }
    }
  }

  Future<void> _showAddDownloadDialog() async {
    final result = await showDialog<DownloadDialogResult>(
      context: context,
      builder: (_) => DownloadLinkDialog(initialThreads: _threads),
    );

    if (result == null) return;

    if (mounted) {
      setState(() {
        _threads = result.threads;
      });
    }

    await _startDownload(url: result.url, threads: result.threads);
  }

  Future<void> _startDownload(
      {required String url, required int threads}) async {
    final task = _DownloadTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: url,
      threads: threads,
    );

    if (mounted) {
      setState(() => _tasks.insert(0, task));
    }

    try {
      // Start download via API
      // Always send a filename so backend persists a real file name
      final suggestedName = _deriveFileNameFromUrl(url) ??
          '${task.fileName}.${task.fileExtension}';
      task.suggestedFilename = suggestedName;
      final result = await _downloadService.startDownload(
        userId: 1, // Default user ID
        url: url,
        filename: suggestedName,
        threads: threads,
      );

      task.downloadId = result['downloadId'];
      task.filePath = result['filePath'] ?? '';

      // Save initial entry to Hive
      await _saveToHive(task, status: DownloadStatus.pending);

      // Prepare local path for when download completes
      final dir = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${dir.path}/downloads');
      await downloadsDir.create(recursive: true);
      final localPath =
          '${downloadsDir.path}/${task.suggestedFilename ?? task.fileName}.${task.fileExtension}';

      // Start watching progress
      task.subscription =
          _downloadService.watchProgress(task.downloadId!).listen(
        (data) {
          if (!mounted) return;

          final overall = data['overall'] as Map<String, dynamic>;
          final threads = data['threads'] as Map<int, Map<String, dynamic>>;
          final percent = (overall['percent'] as double? ?? 0.0);
          final speed = overall['speed']?.toString() ?? '';
          final eta = overall['eta']?.toString() ?? '';

          // Calculate total speed from all threads
          String totalSpeed = '';
          if (threads.isNotEmpty) {
            double totalSpeedBps = 0.0;
            threads.forEach((key, value) {
              final speedBps = (value['speedBps'] as num?)?.toDouble() ?? 0.0;
              totalSpeedBps += speedBps;
            });

            if (totalSpeedBps > 0) {
              if (totalSpeedBps >= 1024 * 1024) {
                totalSpeed =
                    '${(totalSpeedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
              } else if (totalSpeedBps >= 1024) {
                totalSpeed =
                    '${(totalSpeedBps / 1024).toStringAsFixed(1)} KB/s';
              } else {
                totalSpeed = '${totalSpeedBps.toStringAsFixed(0)} B/s';
              }
            }
          }

          // Smoothly interpolate toward target percent while downloading
          task.targetProgress = percent.clamp(0.0, 100.0);
          task.speed = totalSpeed.isNotEmpty ? totalSpeed : speed;
          task.eta = eta;
          task.status = _DownloadStatus.downloading;

          // Start/continue animation timer (ease toward target)
          const tick = Duration(milliseconds: 80);
          task.animTimer ??= Timer.periodic(tick, (_) {
            if (!mounted) return;
            if (task.status != _DownloadStatus.downloading) return;
            final delta = task.targetProgress - task.progress;
            if (delta.abs() < 0.1) {
              if (mounted) {
                setState(() => task.progress = task.targetProgress);
              }
              return;
            }
            final step = (delta.abs() * 0.25).clamp(0.2, 3.0);
            final next = task.progress + (delta.isNegative ? -step : step);
            if (mounted) {
              setState(() => task.progress = next.clamp(0.0, 100.0));
            }
          });

          // If backend completes, download file and finalize
          if (percent >= 100.0) {
            task.subscription?.cancel();
            _downloadAndFinalize(task, localPath);
            return;
          }

          // Update Hive with progress
          _updateHiveProgress(
              task, percent, totalSpeed.isNotEmpty ? totalSpeed : speed, eta);
        },
        onError: (error) {
          if (!mounted) return;
          if (mounted) {
            setState(() {
              task.status = _DownloadStatus.failed;
              task.error = error.toString();
            });
          }
          _updateHiveError(task, error.toString());
        },
        onDone: () {
          if (!mounted) return;
          _downloadAndFinalize(task, localPath);
        },
      );
    } catch (e) {
      if (!mounted) return;
      if (mounted) {
        setState(() {
          task.status = _DownloadStatus.failed;
          task.error = e.toString();
        });
      }
      _updateHiveError(task, e.toString());

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi bắt đầu tải: $e')),
      );
    }
  }

  Future<void> _saveToHive(_DownloadTask task,
      {required DownloadStatus status}) async {
    final fileModel = FileModel(
      id: task.id,
      name: task.fileName,
      extension: task.fileExtension,
      base64Data: '',
      size: 0,
      createdAt: DateTime.now(),
      originalPath: task.url,
      downloadId: task.downloadId,
      status: status,
      progress: 0.0,
      downloadSpeed: null,
      eta: null,
      errorMessage: null,
      completedAt: null,
      fileType: _detectFileType(task.fileExtension),
      duration: null,
      resolution: null,
      metadata: null,
      isInTrash: false,
      deletedAt: null,
    );

    await HiveBoxes.getFilesBox().put(fileModel.id, fileModel);
  }

  Future<void> _updateHiveProgress(
      _DownloadTask task, double progress, String speed, String eta) async {
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.downloading,
          progress: progress,
          downloadSpeed: speed,
          eta: eta,
        ),
      );
    }
  }

  Future<void> _updateHiveCompleted(_DownloadTask task) async {
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.completed,
          progress: 100.0,
          completedAt: DateTime.now(),
        ),
      );
    }
  }

  // Fetch filename from /download-info then GET /download/{id}/file, save to local path

  String? _deriveFileNameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.pathSegments.isEmpty) return null;
    return uri.pathSegments.last;
  }

  Future<void> _updateHiveError(_DownloadTask task, String error) async {
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.failed,
          errorMessage: error,
        ),
      );
    }
  }

  Future<void> _cancelDownload(_DownloadTask task) async {
    if (task.downloadId != null) {
      await _downloadService.cancelDownload(task.downloadId!);
    }

    task.subscription?.cancel();
    if (mounted) {
      setState(() {
        task.status = _DownloadStatus.cancelled;
      });
    }

    // Update Hive
    final current = HiveBoxes.getFilesBox().get(task.id);
    if (current != null) {
      await HiveBoxes.getFilesBox().put(
        task.id,
        current.copyWith(
          status: DownloadStatus.cancelled,
          errorMessage: 'Cancelled by user',
        ),
      );
    }
  }

  Future<void> _downloadAndFinalize(
      _DownloadTask task, String localPath) async {
    try {
      final startTime = DateTime.now();
      print('🚀 Starting file download from backend...');

      // Get download info to get filename
      final info = await _downloadService.getDownloadInfo(task.downloadId!);
      final filename = info['filename']?.toString() ?? task.suggestedFilename;
      final size = (info['fileSize'] as num?)?.toInt();

      if (filename == null) {
        throw Exception('No filename available from backend');
      }

      print('📁 File info: $filename, size: ${size ?? 'unknown'} bytes');

      // Download file from backend to local path using new API with progress
      await _downloadService.downloadFileToLocalWithProgress(
        task.downloadId!,
        localPath,
        onProgress: (received, total) {
          if (total != -1) {
            final progress = (received / total * 100);
            print(
                '📥 Downloading file: ${progress.toStringAsFixed(1)}% (${received}/${total} bytes)');
            // Có thể update UI progress ở đây
          }
        },
      );

      final endTime = DateTime.now();
      final duration = endTime.difference(startTime);
      print('✅ File download completed in ${duration.inMilliseconds}ms');

      // Update Hive with local path and size
      final current = HiveBoxes.getFilesBox().get(task.id);
      if (current != null) {
        await HiveBoxes.getFilesBox().put(
          task.id,
          current.copyWith(
            originalPath: localPath,
            size: size ?? current.size,
          ),
        );
      }

      task.animTimer?.cancel();
      if (!mounted) return;
      if (mounted) {
        setState(() {
          task.progress = 100.0;
          task.targetProgress = 100.0;
          task.status = _DownloadStatus.completed;
        });
      }
      await _updateHiveCompleted(task);
      if (!mounted) return;

      // Reload history to show the newly completed download
      await _loadDownloadHistory();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Hoàn thành: ${task.fileName} (${duration.inMilliseconds}ms)')),
      );
    } catch (e) {
      _updateHiveError(task, 'Download failed: $e');
      if (!mounted) return;
      if (mounted) {
        setState(() {
          task.status = _DownloadStatus.failed;
          task.error = e.toString();
        });
      }
    }
  }

  FileType _detectFileType(String extension) {
    switch (extension.toLowerCase()) {
      case 'mp4':
      case 'avi':
      case 'mov':
      case 'mkv':
      case 'webm':
        return FileType.video;
      case 'mp3':
      case 'wav':
      case 'aac':
      case 'm4a':
        return FileType.audio;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return FileType.image;
      case 'pdf':
      case 'doc':
      case 'docx':
      case 'txt':
        return FileType.document;
      case 'zip':
      case 'rar':
      case '7z':
        return FileType.archive;
      default:
        return FileType.other;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Downloads',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        toolbarHeight: 65,
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: GestureDetector(
              onTap: _loadDownloadHistory,
              child: Container(
                width: 35,
                height: 35,
                decoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.refresh, color: Colors.white),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: GestureDetector(
              onTap: _showAddDownloadDialog,
              child: Container(
                width: 35,
                height: 35,
                decoration: const BoxDecoration(
                  color: Colors.deepPurpleAccent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.download, color: Colors.white),
              ),
            ),
          )
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              labelColor: Colors.deepPurpleAccent,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.deepPurpleAccent,
              tabs: [
                Tab(text: 'Đang tải'),
                Tab(text: 'Lịch sử'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Active Downloads Tab
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: _tasks.isEmpty
                        ? const Center(
                            child: Text(
                              'Chưa có tác vụ tải xuống',
                              style:
                                  TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _tasks.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final task = _tasks[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _getStatusColor(task.status),
                                  child: Icon(
                                    _getStatusIcon(task.status),
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  task.fileName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value:
                                          (task.progress / 100).clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        _getStatusColor(task.status),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${task.progress.toStringAsFixed(0)}% ${task.speed} ${task.eta}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    if (task.status == _DownloadStatus.failed)
                                      Text(
                                        'Lỗi: ${task.error}',
                                        style: const TextStyle(
                                            color: Colors.red, fontSize: 12),
                                      ),
                                  ],
                                ),
                                trailing: task.downloadId != null
                                    ? IconButton(
                                        icon: const Icon(Icons.close),
                                        onPressed: () => _cancelDownload(task),
                                      )
                                    : null,
                              );
                            },
                          ),
                  ),
                  // History Tab
                  _history.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.history,
                                size: 64,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Chưa có lịch sử tải xuống',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Các file đã tải sẽ hiển thị ở đây',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadDownloadHistory,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _history.length,
                            itemBuilder: (context, index) {
                              final file = _history[index];
                              return HistoryItemWidget(
                                file: file,
                                onTap: () => _openFile(file),
                              );
                            },
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(_DownloadStatus status) {
    switch (status) {
      case _DownloadStatus.pending:
        return Colors.orange;
      case _DownloadStatus.downloading:
        return Colors.blue;
      case _DownloadStatus.completed:
        return Colors.green;
      case _DownloadStatus.failed:
        return Colors.red;
      case _DownloadStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(_DownloadStatus status) {
    switch (status) {
      case _DownloadStatus.pending:
        return Icons.schedule;
      case _DownloadStatus.downloading:
        return Icons.download;
      case _DownloadStatus.completed:
        return Icons.check;
      case _DownloadStatus.failed:
        return Icons.error;
      case _DownloadStatus.cancelled:
        return Icons.cancel;
    }
  }

  String _getFileExtensionFromFilename(String filename) {
    if (filename.isEmpty) return 'bin';
    final dotIndex = filename.lastIndexOf('.');
    return dotIndex > 0
        ? filename.substring(dotIndex + 1).toLowerCase()
        : 'bin';
  }

  FileType _detectFileTypeFromExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'mp4':
      case 'avi':
      case 'mov':
      case 'mkv':
      case 'webm':
        return FileType.video;
      case 'mp3':
      case 'wav':
      case 'aac':
      case 'm4a':
        return FileType.audio;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return FileType.image;
      case 'pdf':
      case 'doc':
      case 'docx':
      case 'txt':
        return FileType.document;
      case 'zip':
      case 'rar':
      case '7z':
        return FileType.archive;
      default:
        return FileType.other;
    }
  }

  Future<void> _openFile(FileModel file) async {
    try {
      if (file.originalPath != null && file.originalPath!.isNotEmpty) {
        // File is stored locally
        final filePath = file.originalPath!;
        final fileExists = await File(filePath).exists();

        if (fileExists) {
          // Use open_filex package to open the file
          // You might need to add this package to pubspec.yaml
          // import 'package:open_filex/open_filex.dart';
          // await OpenFilex.open(filePath);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Mở file: $filePath')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File không tồn tại')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở file này')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi mở file: $e')),
      );
    }
  }
}

enum _DownloadStatus { pending, downloading, completed, failed, cancelled }

class _DownloadTask {
  _DownloadTask({
    required this.id,
    required this.url,
    required this.threads,
  });

  final String id;
  final String url;
  final int threads;
  String? downloadId;
  String? filePath;
  String? suggestedFilename;
  double progress = 0.0;
  String speed = '';
  String eta = '';
  _DownloadStatus status = _DownloadStatus.pending;
  String? error;
  StreamSubscription<Map<String, dynamic>>? subscription;
  // UI animation helpers
  double targetProgress = 0.0;
  Timer? animTimer;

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
}
