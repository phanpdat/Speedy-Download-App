import 'dart:async';
import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../common/dialogs/custom_alert_dialog.dart';
import 'components/download_link_dialog.dart';
import 'components/history_item_widget.dart';
import 'components/down_task_item.dart';
import '../../../core/data/local/hive/models/file_model.dart';
import '../../../core/models/models.dart';
import '../domain/repository/download_repository.dart';
import '../../../common/widgets/simple_snackbar.dart';

@RoutePage()
class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final DownloadRepository _downloadRepository = DownloadRepository();
  final List<DownloadTask> _tasks = [];
  final List<FileModel> _history = [];
  int _threads = 16;

  @override
  void initState() {
    super.initState();
    _loadDownloadHistory();
  }

  @override
  void dispose() {
    for (final task in _tasks) {
      task.subscription?.cancel();
      //task.animTimer?.cancel();
    }
    //_downloadRepository.dispose();
    super.dispose();
  }

  Future<void> _loadDownloadHistory() async {
    try {
      final history = await _downloadRepository.loadDownloadHistory();
      if (mounted) {
        setState(() {
          _history.clear();
          _history.addAll(history);
        });
      }
    } catch (e) {
      //print('❌ Error loading download history: $e');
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

    await _startDownload(
      url: result.url,
      threads: result.threads,
      fileName: result.fileName,
    );
  }

  Future<void> _startDownload({
    required String url,
    required int threads,
    String? fileName,
  }) async {
    try {
      // Start download via repository
      final task = await _downloadRepository.startDownload(
        url: url,
        threads: threads,
        suggestedFilename: fileName,
      );

      if (mounted) {
        setState(() => _tasks.insert(0, task));
      }

      // Start watching progress
      task.subscription =
          _downloadRepository.watchDownloadProgress(task).listen(
        (updatedTask) {
          if (!mounted) return;

          // Start/continue animation timer (ease toward target)
          const tick = Duration(milliseconds: 80);
          task.animTimer ??= Timer.periodic(tick, (_) {
            if (!mounted) return;
            if (task.status != DownloadStatus.downloading) return;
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

          //If backend completes, just update status and reload history
          if (updatedTask.progress >= 100.0) {
            task.subscription?.cancel();
            task.updateStatus(DownloadStatus.completed);
            task.progress = 100.0;
            task.targetProgress = 100.0;

            if (mounted) {
              setState(() {});
              _loadDownloadHistory();
              context.showSuccessSnackBar(
                  message: 'Hoàn thành: ${task.fileName}');
            }
            return;
          }

          if (mounted) {
            setState(() {});
          }
        },
        onError: (error) {
          if (!mounted) return;
          if (mounted) {
            setState(() {
              task.updateStatus(DownloadStatus.failed);
              task.error = error.toString();
            });
          }
          context.showErrorSnackBar(message: 'Lỗi download: $error');
        },
        onDone: () {
          if (!mounted) return;
          // Stream ended, just reload history
          if (mounted) {
            _loadDownloadHistory();
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar(message: 'Lỗi bắt đầu tải: $e');
    }
  }

  Future<void> _pauseDownload(DownloadTask task) async {
    try {
      final success = await _downloadRepository.pauseDownload(task);

      if (success) {
        // Cancel progress monitoring when paused
        task.subscription?.cancel();
        task.subscription = null;

        if (mounted) {
          setState(() {});
        }
        context.showSuccessSnackBar(message: 'Tạm dừng tải xuống');
      } else {
        context.showErrorSnackBar(
            message: 'Không thể tạm dừng - kiểm tra kết nối backend');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi tạm dừng: $e');
    }
  }

  Future<void> _resumeDownload(DownloadTask task) async {
    try {
      final success = await _downloadRepository.resumeDownload(task);

      if (success) {
        // Cancel any existing subscription before starting new one
        task.subscription?.cancel();

        // Restart progress monitoring
        task.subscription =
            _downloadRepository.watchDownloadProgress(task).listen(
          (updatedTask) {
            if (!mounted) return;

            // Start/continue animation timer
            const tick = Duration(milliseconds: 80);
            task.animTimer ??= Timer.periodic(tick, (_) {
              if (!mounted) return;
              if (task.status != DownloadStatus.downloading) return;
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

            if (updatedTask.progress >= 100.0) {
              task.subscription?.cancel();
              _downloadRepository.downloadAndFinalize(task).then((_) {
                if (mounted) {
                  _loadDownloadHistory();
                }
              });
              return;
            }

            if (mounted) {
              setState(() {});
            }
          },
          onError: (error) {
            if (!mounted) return;
            if (mounted) {
              setState(() {
                task.updateStatus(DownloadStatus.failed);
                task.error = error.toString();
              });
            }
          },
          onDone: () {
            if (!mounted) return;
            _downloadRepository.downloadAndFinalize(task).then((_) {
              if (mounted) {
                _loadDownloadHistory();
              }
            });
          },
        );

        if (mounted) {
          setState(() {});
        }

        context.showSuccessSnackBar(message: 'Tiếp tục tải xuống');
      } else {
        context.showErrorSnackBar(
            message: 'Không thể tiếp tục - kiểm tra kết nối backend');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi tiếp tục: $e');
    }
  }

  Future<void> _cancelDownload(DownloadTask task) async {
    try {
      await _downloadRepository.cancelDownload(task);

      task.subscription?.cancel();
      if (mounted) {
        setState(() {});
      }
      context.showInfoSnackBar(message: 'Đã hủy tải xuống');
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi hủy download: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              // Custom App Bar với gradient đẹp
              SliverAppBar(
                expandedHeight: 100.0,
                floating: false,
                pinned: true,
                backgroundColor: Colors.white,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF667eea),
                          Color(0xFF764ba2),
                          Color(0xFF6B73FF),
                          Color(0xFF9B59B6),
                        ],
                        stops: [0.0, 0.3, 0.7, 1.0],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Downloads',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.1),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Quản lý tải xuống của bạn',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    _buildActionButton(
                                      icon: Icons.refresh_rounded,
                                      onTap: _loadDownloadHistory,
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                    ),
                                    const SizedBox(width: 12),
                                    _buildActionButton(
                                      icon: Icons.add_rounded,
                                      onTap: _showAddDownloadDialog,
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Custom Tab Bar
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    labelColor: const Color(0xFF667eea),
                    unselectedLabelColor: Colors.grey[600],
                    indicatorColor: const Color(0xFF667eea),
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: const [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.download_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Đang tải'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Lịch sử'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              // Active Downloads Tab
              _tasks.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.download_rounded,
                      title: 'Chưa có tác vụ tải xuống',
                      subtitle: 'Thêm link tải xuống để bắt đầu',
                      buttonText: 'Thêm tải xuống',
                      onButtonTap: _showAddDownloadDialog,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return DownTaskItem(
                          task: task,
                          onPause: () => _pauseDownload(task),
                          onResume: () => _resumeDownload(task),
                          onCancel: () => _cancelDownload(task),
                        );
                      },
                    ),
              // History Tab
              _history.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.history_rounded,
                      title: 'Chưa có lịch sử tải xuống',
                      subtitle: 'Các file đã tải sẽ hiển thị ở đây',
                      buttonText: 'Làm mới',
                      onButtonTap: _loadDownloadHistory,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadDownloadHistory,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          final file = _history[index];
                          return Slidable(
                            key: Key(file.id),
                            endActionPane: ActionPane(
                              motion:
                                  const DrawerMotion(), // hiệu ứng “kéo ngăn kéo”
                              children: [
                                SlidableAction(
                                  onPressed: (actionContext) {
                                    showDialog(
                                      context: this.context,
                                      useRootNavigator: true,
                                      builder: (dialogContext) =>
                                          CustomAlertDialog(
                                        titleWidget: Center(
                                          child: const Text(
                                            'Delete file',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 18),
                                          ),
                                        ),
                                        contentWidget: const Text(
                                          'Are you sure you want to delete this file?',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                        hasCloseButton: true,
                                        hasOKButton: true,
                                        onOKButtonPressed: () async {
                                          if (!mounted) return;
                                          Navigator.of(dialogContext,
                                                  rootNavigator: true)
                                              .pop();
                                          // Call backend to delete by uuid (downloadId)
                                          final uuid = file.downloadId ?? '';
                                          bool removed = false;
                                          if (uuid.isNotEmpty) {
                                            final ok = await _downloadRepository
                                                .deleteHistoryByUuid(uuid);
                                            removed = ok;
                                          }

                                          setState(() {
                                            _history.removeWhere(
                                                (f) => f.id == file.id);
                                          });

                                          if (removed) {
                                            this.context.showSuccessSnackBar(
                                                message:
                                                    'Đã xóa: ${file.name}');
                                          } else {
                                            this.context.showInfoSnackBar(
                                                message:
                                                    'Đã xóa cục bộ: ${file.name}');
                                          }
                                        },
                                      ),
                                    );
                                  },
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  icon: Icons.delete,
                                  label: 'Xóa',
                                ),
                              ],
                            ),
                            child: HistoryItemWidget(
                              file: file,
                              onTap: () => _openFile(file),
                            ),
                          );
                        },
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFile(FileModel file) async {
    try {
      await _downloadRepository.openFile(file);
      context.showSuccessSnackBar(message: 'Mở file: ${file.name}');
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi mở file: $e');
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onButtonTap,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF667eea),
                    Color(0xFF764ba2),
                  ],
                ),
                borderRadius: BorderRadius.circular(60),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF667eea),
                    Color(0xFF764ba2),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onButtonTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      buttonText,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
